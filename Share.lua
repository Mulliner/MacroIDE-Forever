local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

local S = {}
ns.Share = S

local HEADER = "MacroIDE1:"

----------------------------------------------------------------------
-- Base64 (so a macro pack survives chat, Discord and forum posts)
----------------------------------------------------------------------

local ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local ENC, DEC = {}, {}
for i = 1, 64 do
    local ch = ALPHA:sub(i, i)
    ENC[i - 1] = ch
    DEC[ch:byte()] = i - 1
end

function S.encode(s)
    local out, n = {}, #s
    for i = 1, n, 3 do
        local a, b, c = s:byte(i, i + 2)
        local v = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1 = math.floor(v / 262144)
        local c2 = math.floor(v / 4096) % 64
        local c3 = math.floor(v / 64) % 64
        local c4 = v % 64
        out[#out + 1] = ENC[c1] .. ENC[c2] .. (b and ENC[c3] or "=") .. (c and ENC[c4] or "=")
    end
    return table.concat(out)
end

function S.decode(s)
    s = s:gsub("[%s]", "")
    if s == "" or #s % 4 ~= 0 then return nil end
    local out = {}
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        local va, vb = DEC[a], DEC[b]
        local vc = c == 61 and 0 or DEC[c]
        local vd = d == 61 and 0 or DEC[d]
        if not (va and vb and vc and vd) then return nil end
        local v = va * 262144 + vb * 4096 + vc * 64 + vd
        local chunk = string.char(math.floor(v / 65536), math.floor(v / 256) % 256, v % 256)
        if d == 61 then chunk = chunk:sub(1, c == 61 and 1 or 2) end
        out[#out + 1] = chunk
    end
    return table.concat(out)
end

----------------------------------------------------------------------
-- Pack / unpack
----------------------------------------------------------------------

local function Sum(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + s:byte(i)) % 65521
        b = (b + a) % 65521
    end
    return b * 65536 + a
end

local function Clean(s) return (tostring(s or ""):gsub("[\1\2]", "")) end

-- list = { { scope = "a" or "c", name =, icon =, body = }, ... }
function S.pack(list)
    local parts = {}
    for i, m in ipairs(list) do
        parts[i] = table.concat({ m.scope, Clean(m.name), Clean(m.icon), Clean(m.body) }, "\1")
    end
    local payload = table.concat(parts, "\2")
    return HEADER .. S.encode(payload .. "\3" .. Sum(payload))
end

function S.unpack(text)
    text = (text or ""):gsub("%s", "")
    if text:sub(1, #HEADER) ~= HEADER then return nil, "That doesn't look like a MacroIDE export." end
    local raw = S.decode(text:sub(#HEADER + 1))
    local payload, sum
    if raw then payload, sum = raw:match("^(.*)\3(%d+)$") end
    if not payload or tonumber(sum) ~= Sum(payload) then
        return nil, "The export is damaged or incomplete (was it cut off when pasted?)."
    end
    raw = payload
    local list = {}
    for rec in (raw .. "\2"):gmatch("(.-)\2") do
        local scope, name, icon, body = rec:match("^(.)\1(.-)\1(.-)\1(.*)$")
        if scope then
            list[#list + 1] = {
                scope = scope == "c" and "c" or "a",
                name = name:sub(1, ns.MAX_NAME),
                icon = tonumber(icon) or (icon ~= "" and icon or ns.DEFAULT_ICON),
                body = body:sub(1, ns.MAX_BODY),
            }
        end
    end
    if #list == 0 then return nil, "No macros were found in that text." end
    return list
end

----------------------------------------------------------------------
-- Creating macros (shared with the template / other-character browser)
----------------------------------------------------------------------

-- Is this name already used inside one list (account or character)?
local function NameInList(name, perCharacter)
    local numAccount, numCharacter = GetNumMacros()
    local first, last = 1, numAccount
    if perCharacter then first, last = ns.MAX_ACCOUNT + 1, ns.MAX_ACCOUNT + numCharacter end
    for i = first, last do
        if (GetMacroInfo(i)) == name then return true end
    end
    return false
end

local function UniqueName(name, taken)
    name = name:sub(1, ns.MAX_NAME)
    if strtrim(name) == "" or not taken(name) then return name end
    for n = 2, 99 do
        local suffix = " " .. n
        local cand = name:sub(1, ns.MAX_NAME - #suffix) .. suffix
        if not taken(cand) then return cand end
    end
    return name
end

-- Returns the new index, or nil and a reason. The name is kept unless it is already
-- used in the list the macro is going into.
function S.addMacro(name, icon, body, perCharacter)
    if InCombatLockdown() then return nil, "combat" end
    local numAccount, numCharacter = GetNumMacros()
    if perCharacter and numCharacter >= ns.MAX_CHARACTER then return nil, "full" end
    if not perCharacter and numAccount >= ns.MAX_ACCOUNT then return nil, "full" end
    local text = (body or ""):sub(1, ns.MAX_BODY)
    local function make(final)
        local ok, index = pcall(CreateMacro, final, icon or ns.DEFAULT_ICON, text, perCharacter and true or false)
        if ok and index then return index end
    end
    local index = make(UniqueName(name or "", function(n) return NameInList(n, perCharacter) end))
    if not index and (GetMacroIndexByName(name or "") or 0) ~= 0 then
        -- the game may insist on names that are unique across both lists
        index = make(UniqueName(name or "", function(n) return GetMacroIndexByName(n) ~= 0 end))
    end
    if not index then return nil, "error" end
    return index
end
ns.AddMacro = S.addMacro

----------------------------------------------------------------------
-- Collecting macros to export
----------------------------------------------------------------------

local function Gather(what)
    local list = {}
    local function add(i)
        local name, icon, body = GetMacroInfo(i)
        if name then
            list[#list + 1] = { scope = i > ns.MAX_ACCOUNT and "c" or "a", name = name, icon = icon, body = body or "" }
        end
    end
    local numAccount, numCharacter = GetNumMacros()
    if what == "one" then
        if state.selected then add(state.selected) end
    else
        if what == "account" or what == "all" then
            for i = 1, numAccount do add(i) end
        end
        if what == "character" or what == "all" then
            for i = ns.MAX_ACCOUNT + 1, ns.MAX_ACCOUNT + numCharacter do add(i) end
        end
    end
    return list
end
S.gather = Gather

----------------------------------------------------------------------
-- Dialog
----------------------------------------------------------------------

local dlg

local function SetStatus(text, bad)
    if not dlg then return end
    dlg.status:SetText(text or "")
    if bad then dlg.status:SetTextColor(1, 0.4, 0.4) else dlg.status:SetTextColor(0.7, 0.7, 0.7) end
end

local function ShowExport(what)
    dlg.what = what
    local list = Gather(what)
    if #list == 0 then
        dlg.text = ""
        dlg.edit:SetText("")
        SetStatus(what == "one" and "Select a macro first." or "There are no macros to export.", true)
        return
    end
    dlg.text = S.pack(list)
    dlg.edit:SetText(dlg.text)
    dlg.edit:SetFocus()
    dlg.edit:HighlightText()
    SetStatus(#list .. (#list == 1 and " macro" or " macros") .. " ready. Press Ctrl+C to copy, then paste it anywhere.")
    for key, b in pairs(dlg.scopeButtons) do b:SetEnabled(key ~= what) end
end

local function ParseImport()
    local text = dlg.edit:GetText()
    if strtrim(text) == "" then
        dlg.parsed = nil
        dlg.importBtn:SetEnabled(false)
        SetStatus("Paste a MacroIDE export here.")
        return
    end
    local list, err = S.unpack(text)
    dlg.parsed = list
    dlg.importBtn:SetEnabled(list ~= nil)
    if list then
        local a, c = 0, 0
        for _, m in ipairs(list) do if m.scope == "c" then c = c + 1 else a = a + 1 end end
        SetStatus(#list .. " macros found (" .. a .. " account, " .. c .. " character).")
    else
        SetStatus(err, true)
    end
end

local function DoImport()
    local list = dlg.parsed
    if not list then return end
    if InCombatLockdown() then
        SetStatus("You can't change macros in combat.", true)
        return
    end
    local made, moved, skipped = 0, 0, 0
    local lastIndex
    for _, m in ipairs(list) do
        local perChar = m.scope == "c"
        local index, why = S.addMacro(m.name, m.icon, m.body, perChar)
        if not index and why == "full" then
            index = S.addMacro(m.name, m.icon, m.body, not perChar)
            if index then moved = moved + 1 end
        end
        if index then
            made = made + 1
            lastIndex = index
        else
            skipped = skipped + 1
        end
    end
    ns.RefreshTree()
    local msg = "Imported " .. made .. " of " .. #list .. " macros."
    if moved > 0 then msg = msg .. " " .. moved .. " went to the other list because their own list was full." end
    if skipped > 0 then msg = msg .. " " .. skipped .. " skipped: no free slots." end
    ns.Print(msg)
    SetStatus(msg, skipped > 0)
    if skipped == 0 then
        dlg:Hide()
        if lastIndex then ns.TrySelect(lastIndex) end
    end
end

local function BuildDialog()
    if dlg then return end
    dlg = CreateFrame("Frame", "MacroIDEShareDialog", ui.frame, "BackdropTemplate")
    dlg:SetFrameStrata("DIALOG")
    dlg:SetFrameLevel(90)
    dlg:SetSize(480, 320)
    dlg:SetPoint("CENTER", ui.frame, "CENTER", 0, 0)
    dlg:EnableMouse(true)
    T.frame(dlg, "popup")
    dlg:Hide()

    dlg.bg = dlg:CreateTexture(nil, "BACKGROUND")
    dlg.bg:SetAllPoints()
    dlg.bg:SetColorTexture(0.05, 0.05, 0.07, 0.97)

    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    dlg.title:SetPoint("TOPLEFT", 14, -12)

    local close = CreateFrame("Button", nil, dlg, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    dlg.scopeButtons = {}
    local labels = { one = "This macro", account = "Account", character = "Character", all = "Everything" }
    local order = { "one", "account", "character", "all" }
    for i, key in ipairs(order) do
        local b = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
        b:SetSize(100, 22)
        b:SetText(labels[key])
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 106, -40)
        T.button(b)
        b:SetScript("OnClick", function() ShowExport(key) end)
        dlg.scopeButtons[key] = b
    end

    dlg.hint = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.hint:SetPoint("TOPLEFT", 14, -44)
    dlg.hint:SetJustifyH("LEFT")

    local box = CreateFrame("Frame", nil, dlg, "BackdropTemplate")
    box:SetPoint("TOPLEFT", 12, -70)
    box:SetPoint("BOTTOMRIGHT", -12, 54)
    T.frame(box, "editor")

    local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetMaxLetters(0)
    edit:SetWidth(420)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnSizeChanged", function(_, w) edit:SetWidth(w) end)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function(self)
        if dlg.mode == "export" then self:HighlightText() end
    end)
    edit:SetScript("OnTextChanged", function(self, user)
        if dlg.mode == "export" then
            if self:GetText() ~= dlg.text then self:SetText(dlg.text or "") end
        elseif user then
            ParseImport()
        end
    end)
    dlg.edit = edit

    dlg.status = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.status:SetPoint("BOTTOMLEFT", 14, 34)
    dlg.status:SetPoint("BOTTOMRIGHT", -14, 34)
    dlg.status:SetJustifyH("LEFT")

    dlg.importBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
    dlg.importBtn:SetSize(100, 22)
    dlg.importBtn:SetText("Import")
    dlg.importBtn:SetPoint("BOTTOMRIGHT", -14, 10)
    T.button(dlg.importBtn)
    dlg.importBtn:SetScript("OnClick", DoImport)

    dlg.pasteBtn = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
    dlg.pasteBtn:SetSize(100, 22)
    dlg.pasteBtn:SetText("Clear")
    dlg.pasteBtn:SetPoint("RIGHT", dlg.importBtn, "LEFT", -6, 0)
    T.button(dlg.pasteBtn)
    dlg.pasteBtn:SetScript("OnClick", function()
        dlg.edit:SetText("")
        dlg.parsed = nil
        ParseImport()
        dlg.edit:SetFocus()
    end)
end

function S.openExport()
    BuildDialog()
    dlg.mode = "export"
    dlg.title:SetText("Export macros")
    dlg.hint:SetText("")
    for _, b in pairs(dlg.scopeButtons) do b:Show() end
    dlg.importBtn:Hide()
    dlg.pasteBtn:Hide()
    dlg:Show()
    ShowExport(state.selected and "one" or "all")
end

function S.openImport()
    BuildDialog()
    dlg.mode = "import"
    dlg.title:SetText("Import macros")
    for _, b in pairs(dlg.scopeButtons) do b:Hide() end
    dlg.hint:SetText("Paste a MacroIDE export below. Account and character macros go back to where they came from.")
    dlg.importBtn:Show()
    dlg.pasteBtn:Show()
    dlg.text = ""
    dlg.edit:SetText("")
    dlg.parsed = nil
    dlg:Show()
    ParseImport()
    dlg.edit:SetFocus()
end

table.insert(ns.onBuild, function()
    local left = ui.tree.scroll:GetParent()
    ui.tree.scroll:ClearAllPoints()
    ui.tree.scroll:SetPoint("TOPLEFT", 6, -6)
    ui.tree.scroll:SetPoint("BOTTOMRIGHT", -26, 34)

    local imp = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    imp:SetSize(104, 22)
    imp:SetText("Import")
    imp:SetPoint("BOTTOMLEFT", 6, 6)
    T.button(imp)
    imp:SetScript("OnClick", S.openImport)

    local exp = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    exp:SetSize(104, 22)
    exp:SetText("Export")
    exp:SetPoint("BOTTOMRIGHT", -6, 6)
    T.button(exp)
    exp:SetScript("OnClick", S.openExport)
    ui.importBtn, ui.exportBtn = imp, exp
end)

table.insert(ns.onSelect, function()
    -- the dialog stays up; nothing to do
end)

ns.commands["export"] = function() if ui.frame then ui.frame:Show(); S.openExport() end end
ns.commands["import"] = function() if ui.frame then ui.frame:Show(); S.openImport() end end
