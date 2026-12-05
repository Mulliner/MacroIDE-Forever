local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

local L = {}
ns.Lint = L

----------------------------------------------------------------------
-- The checker (pure logic: text in, list of problems out)
----------------------------------------------------------------------

local EXTRA_CONDS = { "canexitvehicle", "advflyable", "pvptalent" }
local MODIFIERS = { alt = true, ctrl = true, shift = true, any = true,
    lalt = true, ralt = true, lctrl = true, rctrl = true, lshift = true, rshift = true }
local NEEDS_ARG = {
    ["/cast"] = "a spell or item", ["/use"] = "an item or spell", ["/castsequence"] = "a list of spells",
    ["/castrandom"] = "a list of spells", ["/userandom"] = "a list of items", ["/equip"] = "an item",
    ["/equipslot"] = "a slot number and an item", ["/cancelaura"] = "a buff name",
    ["/run"] = "Lua code", ["/script"] = "Lua code", ["/dump"] = "a value", ["/click"] = "a button name",
}
local SPELL_CMDS = { ["/cast"] = true, ["/castsequence"] = true, ["/castrandom"] = true }

local function Dist(a, b, max)
    if math.abs(#a - #b) > max then return max + 1 end
    local prev = {}
    for j = 0, #b do prev[j] = j end
    for i = 1, #a do
        local cur = { [0] = i }
        local best = i
        for j = 1, #b do
            local cost = a:byte(i) == b:byte(j) and 0 or 1
            local v = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            cur[j] = v
            if v < best then best = v end
        end
        if best > max then return max + 1 end
        prev = cur
    end
    return prev[#b]
end

local function Closest(word, list, max)
    local best, bestD
    word = word:lower()
    for _, c in ipairs(list) do
        local d = Dist(word, c:lower(), max)
        if d <= max and (not bestD or d < bestD) then best, bestD = c, d end
    end
    return best
end

local function Trim(s, off)
    local a = s:find("%S")
    if not a then return "", off end
    local b = #s - (s:reverse():find("%S") - 1)
    return s:sub(a, b), off + a - 1
end

function L.check(plain, lang)
    local diags = {}
    local lines = {}
    for l in (plain .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end

    local function add(line, c1, c2, sev, msg)
        diags[#diags + 1] = { line = line, c1 = c1, c2 = math.max(c1, c2), sev = sev, msg = msg }
    end

    local condNames = {}
    for c in pairs(lang.conditionals) do
        if c:sub(1, 2) ~= "no" then condNames[#condNames + 1] = c end
    end
    for _, c in ipairs(EXTRA_CONDS) do condNames[#condNames + 1] = c end
    table.sort(condNames)
    local condSet = {}
    for _, c in ipairs(condNames) do condSet[c] = true end
    for c in pairs(lang.conditionals) do condSet[c:gsub("^no", "")] = true end

    local spellList = lang.spells() or {}
    local spellSet = {}
    for _, s in ipairs(spellList) do spellSet[s:lower()] = true end
    local ranks = lang.ranks() or {}

    ------------------------------------------------------------------
    local function CheckCond(line, inner, col)
        if inner:find("^%s*$") then return end   -- [] is "otherwise"
        local pos = 1
        while pos <= #inner + 1 do
            local e = inner:find(",", pos, true)
            local tok = inner:sub(pos, (e or #inner + 1) - 1)
            local text, tcol = Trim(tok, col + pos - 1)
            if text == "" then
                add(line, tcol, tcol, "warning", "Empty condition between commas.")
            elseif text:sub(1, 1) == "@" then
                if #text == 1 then add(line, tcol, tcol, "error", "Missing a unit after @ (for example @mouseover).") end
            else
                local key, val = text:match("^([%w_]+)%s*=%s*(.*)$")
                if key then
                    if key:lower() ~= "target" then
                        add(line, tcol, tcol + #text - 1, "error",
                            "Use ':' rather than '=' (for example " .. key:lower() .. ":" .. val .. ").")
                    end
                else
                    local name, arg = text:match("^([%w_]+)%s*:?%s*(.-)%s*$")
                    if not name then
                        add(line, tcol, tcol + #text - 1, "error", "'" .. text .. "' isn't a valid condition.")
                    else
                        local ln = name:lower()
                        if not text:find(":") and arg ~= "" and (condSet[ln] or condSet[ln:gsub("^no", "")]) then
                            local nextWord = arg:match("^(%S+)"):lower()
                            add(line, tcol, tcol + #text - 1, "error", nextWord == "and"
                                and "Separate conditions with a comma (they all have to be true)."
                                or "Conditions need a comma between them: '" .. text .. "' looks like two.")
                            name = nil
                        end
                    end
                    if name then
                        local ln = name:lower()
                        local base = condSet[ln] and ln or (ln:sub(1, 2) == "no" and condSet[ln:sub(3)] and ln:sub(3))
                        if not base then
                            if ln == "and" then
                                add(line, tcol, tcol + #name - 1, "error", "Separate conditions with a comma (they all have to be true).")
                            elseif ln == "or" then
                                add(line, tcol, tcol + #name - 1, "error", "For OR, close the bracket and open another: [a][b].")
                            else
                                local guess = Closest(ln, condNames, 2)
                                if guess then
                                    add(line, tcol, tcol + #name - 1, "error",
                                        "Unknown condition '" .. name .. "'. Did you mean '" .. guess .. "'?")
                                else
                                    add(line, tcol, tcol + #name - 1, "warning",
                                        "'" .. name .. "' isn't a macro condition I recognise.")
                                end
                            end
                        elseif (base == "mod" or base == "modifier") and arg ~= "" then
                            for part in (arg .. "/"):gmatch("(.-)/") do
                                if not MODIFIERS[part:lower()] then
                                    add(line, tcol, tcol + #text - 1, "error",
                                        "Modifier must be alt, ctrl or shift (got '" .. part .. "').")
                                    break
                                end
                            end
                        end
                    end
                end
            end
            if not e then break end
            pos = e + 1
        end
    end

    ------------------------------------------------------------------
    local function CheckSpell(line, piece, col, cmd)
        local text, tcol = Trim(piece, col)
        if text == "" then return end
        text = text:gsub("^!", "")
        if text:lower():find("^reset%s*=") then
            local rest = text:match("^[Rr][Ee][Ss][Ee][Tt]%s*=%s*%S+%s*(.*)$")
            if not rest then return end
            tcol = tcol + (#text - #rest)
            text = rest
        end
        if text == "" then return end
        local open = text:lower():find("%(%s*rank")
        local name, num = text, nil
        if open then
            local n, r = text:match("^(.-)%s*%(%s*[Rr][Aa][Nn][Kk]%s*(%d+)%s*%)%s*$")
            if not n then
                add(line, tcol + open - 1, tcol + #text - 1, "error", "Rank is missing its closing ) or number. Use (Rank 1).")
                name = text:sub(1, open - 1)
            else
                name, num = n, tonumber(r)
            end
        end
        name = name:gsub("%s+$", "")
        if name == "" or name:match("^%d+$") or name:find(":") then return end
        local key = name:lower()
        if num then
            local data = ranks[key]
            if data then
                if not data.has[num] then
                    add(line, tcol + open - 1, tcol + #text - 1, "warning",
                        "You don't know Rank " .. num .. " of " .. data.name .. " (known: " .. table.concat(data.list, ", ") .. ").")
                end
            elseif spellSet[key] then
                add(line, tcol + open - 1, tcol + #text - 1, "warning", name .. " doesn't have ranks.")
            end
        end
        if SPELL_CMDS[cmd] and #name > 3 and not spellSet[key] then
            local guess = Closest(name, spellList, 2)
            if guess then
                add(line, tcol, tcol + #name - 1, "warning", "Unknown spell '" .. name .. "'. Did you mean " .. guess .. "?")
            end
        end
    end

    local function SplitSpells(line, text, col, cmd)
        local parts = {}
        local pos = 1
        local sep = (cmd == "/castsequence" or cmd == "/castrandom") and "[,;]" or ";"
        while pos <= #text + 1 do
            local e = text:find(sep, pos)
            parts[#parts + 1] = { text:sub(pos, (e or #text + 1) - 1), col + pos - 1 }
            if not e then break end
            pos = e + 1
        end
        for _, p in ipairs(parts) do CheckSpell(line, p[1], p[2], cmd) end
    end

    -- Walks "[cond] Spell; [cond] Spell" and returns how much real text it found.
    local function CheckArgs(line, text, off, cmd)
        local i, n, segStart, found = 1, #text, 1, false
        local function flush(upto)
            if upto >= segStart then
                local seg = text:sub(segStart, upto)
                if seg:find("%S") then found = true end
                SplitSpells(line, seg, off + segStart - 1, cmd)
            end
        end
        while i <= n do
            local c = text:sub(i, i)
            if c == "[" then
                flush(i - 1)
                local j = text:find("]", i, true)
                if not j then
                    add(line, off + i - 1, off + n - 1, "error", "Missing closing ] for this condition.")
                    return found
                end
                CheckCond(line, text:sub(i + 1, j - 1), off + i)
                i = j + 1
                segStart = i
            elseif c == "]" then
                add(line, off + i - 1, off + i - 1, "error", "Unmatched ] with no opening [.")
                i = i + 1
            else
                i = i + 1
            end
        end
        flush(n)
        return found
    end

    ------------------------------------------------------------------
    local i = 1
    local cmd, cmdLine, cmdCol, cmdFound  -- the command we are inside (continuation lines extend it)
    local function closeCmd()
        if cmd and NEEDS_ARG[cmd] and not cmdFound then
            add(cmdLine, cmdCol, cmdCol + #cmd - 1, "warning", cmd .. " needs " .. NEEDS_ARG[cmd] .. " after it.")
        end
        cmd = nil
    end

    while i <= #lines do
        local line = lines[i]
        local lead, rest = line:match("^(%s*)(.*)$")
        local first = rest:sub(1, 1)
        local col0 = #lead + 1
        if first == "#" then
            closeCmd()
            local word, tail = rest:match("^(#%S*)(.*)$")
            local lw = word:lower()
            if lw == "#showtooltip" or lw == "#show" then
                if i > 1 then
                    add(i, col0, col0 + #word - 1, "warning", word .. " only works on the first line of a macro.")
                end
                CheckArgs(i, tail, col0 + #word, "/cast")
            else
                local guess = Closest(lw, { "#showtooltip", "#show" }, 3)
                add(i, col0, col0 + #word - 1, "error",
                    "Unknown directive " .. word .. ". Use #showtooltip or #show" .. (guess and (" (did you mean " .. guess .. "?)") or "") .. ".")
            end
        elseif first == "/" then
            closeCmd()
            local word, tail = rest:match("^(/[^%s%[]*)(.*)$")
            local lw = word:lower()
            if rest:match("^/%S*%[") and not lang.known(lw) then
                add(i, col0, col0 + #word - 1, "error", "Put a space between " .. word .. " and the [condition].")
            elseif not lang.known(lw) then
                local list = lang.slash() or {}
                local pick
                if #lw > 1 then
                    for _, c in ipairs(list) do
                        if c:sub(1, #lw) == lw and #c > #lw then
                            if not pick or (lang.common[c] and not lang.common[pick]) or
                                (lang.common[c] == lang.common[pick] and #c < #pick) then pick = c end
                        end
                    end
                end
                pick = pick or Closest(lw, list, 2)
                add(i, col0, col0 + #word - 1, "error",
                    "Unknown command " .. word .. "." .. (pick and (" Did you mean " .. pick .. "?") or ""))
            else
                cmd, cmdLine, cmdCol, cmdFound = lw, i, col0, false
                if lang.luaCommands[lw] then
                    -- everything up to the next / or # line is one chunk of Lua
                    local chunk, map = { tail }, { { i, col0 + #word } }
                    local k = i + 1
                    while k <= #lines and not lines[k]:match("^%s*[/#]") do
                        chunk[#chunk + 1] = lines[k]
                        map[#map + 1] = { k, 1 }
                        k = k + 1
                    end
                    local code = table.concat(chunk, "\n")
                    if code:find("%S") then
                        cmdFound = true
                        local src = (lw == "/dump" or lw == "/print") and ("return " .. code) or code
                        local fn, err = loadstring(src, "=m")
                        if not fn and err then
                            local ln, msg = err:match("^m:(%d+): (.*)$")
                            ln = tonumber(ln) or 1
                            local m = map[math.min(ln, #map)]
                            local text = lines[m[1]]
                            add(m[1], m[2], #text, "error", "Lua error: " .. (msg or err))
                        end
                    end
                    i = k - 1
                    cmd = nil
                    if not cmdFound then
                        add(cmdLine, cmdCol, cmdCol + #lw - 1, "warning", lw .. " needs " .. NEEDS_ARG[lw] .. " after it.")
                    end
                else
                    if CheckArgs(i, tail, col0 + #word, lw) then cmdFound = true end
                end
            end
        elseif rest == "" then
            -- blank line
        elseif cmd then
            -- continuation of the previous command
            if CheckArgs(i, rest, col0, cmd) then cmdFound = true end
        else
            add(i, col0, #line, "warning", "This line has no command, so it would be sent as chat. Start it with / (for example /cast).")
        end
        i = i + 1
    end
    closeCmd()
    table.sort(diags, function(a, b)
        if a.line ~= b.line then return a.line < b.line end
        return a.c1 < b.c1
    end)
    return diags
end

----------------------------------------------------------------------
-- Showing it: red underlines, a message for the cursor's line, a Problems list
----------------------------------------------------------------------

local SEV = { error = { 1, 0.27, 0.27 }, warning = { 1, 0.7, 0.2 } }
local HEX = { error = "ff5555", warning = "ffb333" }

L.diags = {}
local measure, lines = nil, {}
local ROWS = 8
local panel, offset = nil, 0
local token = 0

local function Enabled()
    return not (MacroIDEDB and MacroIDEDB.lint == false)
end

local function Measurer()
    if measure then return measure end
    measure = ui.editBox:CreateFontString(nil, "ARTWORK")
    measure:SetFontObject(ChatFontNormal)
    measure:SetAlpha(0)
    measure:Hide()
    return measure
end

local function Width(text)
    local m = Measurer()
    m:SetText(text .. "x")
    local a = m:GetStringWidth() or 0
    m:SetText("x")
    return a - (m:GetStringWidth() or 0)
end

local function Line(i)
    local t = lines[i]
    if not t then
        t = ui.editBox:CreateTexture(nil, "OVERLAY")
        lines[i] = t
    end
    return t
end

local function LineHeight()
    local m = Measurer()
    m:SetText("Ag")
    return m:GetStringHeight()
end

-- How many lines have a screen position we can trust: those above the first
-- line that wraps. Below it, positions would be guesses.
local function WrapLimit(text)
    local avail = (ui.editBox:GetWidth() or 0) - 8
    for idx, l in ipairs(text) do
        if Width(l) > avail then return idx - 1 end
    end
    return #text
end

-- Shared with Hover.lua.
ns.TextWidth, ns.LineHeight, ns.WrapLimit = Width, LineHeight, WrapLimit

local function DrawUnderlines()
    for _, t in ipairs(lines) do t:Hide() end
    if not Enabled() or #L.diags == 0 or not state.selected then return end
    local ok = pcall(function()
        local edit = ui.editBox
        local lh = LineHeight()
        if not lh or lh < 4 then return end
        local plain = ns.Strip(edit:GetText())
        local text = {}
        for l in (plain .. "\n"):gmatch("(.-)\n") do text[#text + 1] = l end
        local limit = WrapLimit(text)
        local n = 0
        for _, d in ipairs(L.diags) do
            if d.line <= limit then
                local l = text[d.line] or ""
                local x1 = Width(l:sub(1, d.c1 - 1))
                local x2 = Width(l:sub(1, d.c2))
                if x2 <= x1 then x2 = x1 + 6 end
                n = n + 1
                local t = Line(n)
                local c = SEV[d.sev]
                t:SetColorTexture(c[1], c[2], c[3], 1)
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", edit, "TOPLEFT", 2 + x1, -(2 + (d.line - 1) * lh + lh - 1))
                t:SetSize(x2 - x1, 1)
                t:Show()
            end
        end
    end)
    if not ok then for _, t in ipairs(lines) do t:Hide() end end
end

local function CursorLine()
    local edit = ui.editBox
    if not edit or not state.selected then return nil end
    local plain = ns.Strip(edit:GetText())
    local cur = ns.RawToPlain(edit:GetText(), edit:GetCursorPosition())
    local before = plain:sub(1, cur)
    local _, newlines = before:gsub("\n", "")
    local col = #before - (before:match(".*\n()") or 1) + 2
    return newlines + 1, col
end

local function UpdateMessage()
    if not ui.lintMsg then return end
    local line, col = CursorLine()
    local shown
    if line then
        for _, d in ipairs(L.diags) do
            if d.line == line then
                if not shown or (col >= d.c1 and col <= d.c2 + 1) then shown = d end
            end
        end
    end
    if shown then
        ui.lintMsg:SetText("|cff" .. HEX[shown.sev] .. shown.msg .. "|r")
    else
        ui.lintMsg:SetText("")
    end
end

local function UpdateButton()
    local b = ui.problems
    if not b then return end
    local e, w = 0, 0
    for _, d in ipairs(L.diags) do
        if d.sev == "error" then e = e + 1 else w = w + 1 end
    end
    if not Enabled() or not state.selected then
        b:SetText("Checks off")
    elseif e + w == 0 then
        b:SetText("|cff55ff55No problems|r")
    else
        local parts = {}
        if e > 0 then parts[#parts + 1] = "|cff" .. HEX.error .. e .. (e == 1 and " error" or " errors") .. "|r" end
        if w > 0 then parts[#parts + 1] = "|cff" .. HEX.warning .. w .. (w == 1 and " warning" or " warnings") .. "|r" end
        b:SetText(table.concat(parts, ", "))
    end
    b:SetWidth(math.max(90, (b:GetFontString() and b:GetFontString():GetStringWidth() or 80) + 20))
end

local function RenderPanel()
    if not panel or not panel:IsShown() then return end
    local total = #L.diags
    offset = math.max(0, math.min(offset, total - ROWS))
    panel.empty:SetShown(total == 0)
    for r = 1, ROWS do
        local row, d = panel.rows[r], L.diags[offset + r]
        if d then
            row.d = d
            row.text:SetText("|cff" .. HEX[d.sev] .. "Line " .. d.line .. "|r  " .. d.msg)
            row:Show()
        else
            row.d = nil
            row:Hide()
        end
    end
end

local function GoTo(d)
    local edit = ui.editBox
    if not edit or not d then return end
    local plain = ns.Strip(edit:GetText())
    local pos, n = 0, 1
    while n < d.line do
        local nl = plain:find("\n", pos + 1, true)
        if not nl then break end
        pos, n = nl, n + 1
    end
    local target = pos + d.c1 - 1
    edit:SetFocus()
    edit:SetCursorPosition(ns.PlainToRaw(edit:GetText(), target))
end

local function BuildPanel()
    if panel then return end
    panel = CreateFrame("Frame", "MacroIDEProblemsPanel", ui.frame, "BackdropTemplate")
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(60)
    panel:SetSize(460, ROWS * 20 + 34)
    panel:SetPoint("BOTTOMRIGHT", ui.problems, "TOPRIGHT", 0, 4)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    T.frame(panel, "popup")
    panel:Hide()
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 10, -10)
    panel.title:SetText("Problems")
    panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.empty:SetPoint("TOPLEFT", 12, -34)
    panel.empty:SetText("Nothing to report.")
    panel.rows = {}
    for r = 1, ROWS do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(440, 20)
        row:SetPoint("TOPLEFT", 10, -28 - (r - 1) * 20)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 4, 0)
        row.text:SetPoint("RIGHT", -4, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            GoTo(self.d)
            panel:Hide()
        end)
        panel.rows[r] = row
    end
    panel:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        RenderPanel()
    end)
    panel:SetScript("OnShow", RenderPanel)
    panel:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not ui.problems:IsMouseOver() then
            self:Hide()
        end
    end)
end

local function Run()
    local edit = ui.editBox
    if not edit then return end
    if Enabled() and state.selected then
        local plain = ns.Strip(edit:GetText())
        local ok, res = pcall(L.check, plain, ns.Lang)
        L.diags = ok and res or {}
        if not ok and not L.warned then
            L.warned = true
            ns.Print("Syntax check error: " .. tostring(res))
        end
    else
        L.diags = {}
    end
    DrawUnderlines()
    UpdateButton()
    UpdateMessage()
    RenderPanel()
end
L.run = Run

local function Queue()
    token = token + 1
    local mine = token
    C_Timer.After(0.35, function()
        if mine == token then Run() end
    end)
end

ns.onTextEdited = Queue
ns.onCursor = UpdateMessage

table.insert(ns.onBuild, function()
    local btn = CreateFrame("Button", nil, ui.right, "UIPanelButtonTemplate")
    btn:SetSize(100, 18)
    btn:SetText("No problems")
    btn:SetPoint("RIGHT", ui.counter, "LEFT", -12, 0)
    T.button(btn)
    btn:SetScript("OnClick", function()
        if not Enabled() then
            ns.Print("Syntax checks are off. Turn them on with /mide lint.")
            return
        end
        BuildPanel()
        offset = 0
        panel:SetShown(not panel:IsShown())
    end)
    ui.problems = btn

    local msg = ui.right:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    msg:SetPoint("LEFT", ui.status, "RIGHT", 16, 0)
    msg:SetPoint("RIGHT", btn, "LEFT", -8, 0)
    msg:SetJustifyH("LEFT")
    msg:SetWordWrap(false)
    ui.lintMsg = msg

    ui.scroll:HookScript("OnSizeChanged", Queue)
    UpdateButton()
end)

table.insert(ns.onSelect, function()
    L.diags = {}
    if panel then panel:Hide() end
    Queue()
end)

table.insert(ns.onSave, function() Queue() end)

ns.commands["lint"] = function()
    MacroIDEDB.lint = (MacroIDEDB.lint == false)
    ns.Print("Syntax checks " .. (MacroIDEDB.lint == false and "off" or "on") .. ".")
    Run()
end
