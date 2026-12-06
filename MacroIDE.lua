local ADDON_NAME, ns = ...

local MAX_ACCOUNT = MAX_ACCOUNT_MACROS or 120
local MAX_CHARACTER = MAX_CHARACTER_MACROS or 30
local MAX_BODY = 255
local MAX_NAME = 16
local DEFAULT_ICON = 134400
local ROW_H = 20
local TREE_W = 200

local state = { selected = nil, dirty = false, loading = false, baseName = "", baseBody = "" }
local rows = {}
local ui = {}
local Select, TrySelect, RefreshTree, UpdateUI, Schedule, HidePopup
local cache = {}

local function Print(msg)
    print("|cff33ccffMacroIDE:|r " .. msg)
end

-- Other files (Theme, Window, Minimap, Versions) plug in through ns.
ns.ui, ns.state, ns.rows, ns.Print, ns.MAX_ACCOUNT = ui, state, rows, Print, MAX_ACCOUNT
ns.onBuild, ns.onSelect, ns.onSave, ns.commands = {}, {}, {}, {}
ns.Theme = {
    frame = function() end, button = function() end, edit = function() end, apply = function() end,
    selColor = function() return 1, 1, 1, 0.12 end,
    popupSel = function() return 0.2, 0.4, 0.8, 0.35 end,
}

local function Fire(list, ...)
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then Print("Add-on module error: " .. tostring(err)) end
    end
end

local function InitDB()
    MacroIDEDB = MacroIDEDB or {}
    local d = MacroIDEDB
    d.collapsed = d.collapsed or {}
    d.theme = d.theme or "default"
    d.scale = d.scale or 1
    d.minimap = d.minimap or { angle = 3.8 }
    d.versions = d.versions or {}
end

local function Collapsed()
    MacroIDEDB = MacroIDEDB or {}
    MacroIDEDB.collapsed = MacroIDEDB.collapsed or {}
    return MacroIDEDB.collapsed
end

----------------------------------------------------------------------
-- Syntax highlighting (inline color codes, stripped again on save)
----------------------------------------------------------------------

local COL = {
    directive = "C586C0", slash = "569CD6", unknown = "F44747",
    cond = "4EC9B0", target = "9CDCFE", spell = "CE9178", punct = "808080",
    number = "B5CEA8", comment = "6A9955", keyword = "C586C0", str = "CE9178",
    func = "DCDCAA",
}

local function Esc(s)
    return (s:gsub("|", "||"))
end

local function C(hex, s)
    if s == "" then return "" end
    return "|cff" .. hex .. Esc(s) .. "|r"
end

local FALLBACK_SLASH = {}
for w in ([[/cast /use /castsequence /castrandom /userandom /equip /equipslot /startattack
/stopattack /petattack /target /targetenemy /targetfriend /targetlasttarget /focus
/clearfocus /assist /stopmacro /cancelaura /cancelform /dismount /click /run /script
/dump /print /console /follow /startattack /cleartarget /clearfocus /petautocaston
/petautocastoff /petfollow /petstay /petpassive /petdefensive /changeactionbar /swapactionbar]]):gmatch("%S+") do
    FALLBACK_SLASH[w] = true
end

local LUA_COMMANDS = { ["/run"] = true, ["/script"] = true, ["/dump"] = true, ["/print"] = true }

local function KnownSlash(w)
    if FALLBACK_SLASH[w] then return true end
    local u = w:upper()
    if hash_SlashCmdList and hash_SlashCmdList[u] then return true end
    if hash_EmoteTokenList and hash_EmoteTokenList[u] then return true end
    return false
end

local LUA_KW = {}
for w in ("and break do else elseif end false for function if in local nil not or repeat return then true until while"):gmatch("%a+") do
    LUA_KW[w] = true
end

local function HighlightLua(s)
    local out, i, n = {}, 1, #s
    while i <= n do
        local c = s:sub(i, i)
        if s:sub(i, i + 1) == "--" then
            out[#out + 1] = C(COL.comment, s:sub(i))
            break
        elseif c == '"' or c == "'" then
            local j = i + 1
            while j <= n do
                local d = s:sub(j, j)
                if d == "\\" then j = j + 2
                elseif d == c then break
                else j = j + 1 end
            end
            out[#out + 1] = C(COL.str, s:sub(i, math.min(j, n)))
            i = j + 1
        elseif c:match("%d") then
            local num = s:match("^%d+%.?%d*", i)
            out[#out + 1] = C(COL.number, num)
            i = i + #num
        elseif c:match("[%a_]") then
            local word = s:match("^[%a_][%w_]*", i)
            local after = s:match("^%s*(.)", i + #word)
            if LUA_KW[word] then out[#out + 1] = C(COL.keyword, word)
            elseif after == "(" then out[#out + 1] = C(COL.func, word)
            else out[#out + 1] = Esc(word) end
            i = i + #word
        else
            out[#out + 1] = Esc(c)
            i = i + 1
        end
    end
    return table.concat(out)
end

local RankLookup  -- assigned once the spell data code below exists

local function HighlightSpell(s)
    local name, open, mid, num, close, rest = s:match("^(.-)(%s*%()(%s*[Rr][Aa][Nn][Kk]%s*)(%d+)(%s*%))(.*)$")
    if not name then return C(COL.spell, s) end
    local color = COL.number
    local data = RankLookup and RankLookup((name:gsub("^%s+", ""):gsub("%s+$", "")):lower())
    if data and not data.has[tonumber(num)] then color = COL.unknown end
    return C(COL.spell, name) .. C(COL.punct, open) .. C(COL.keyword, mid)
        .. C(color, num) .. C(COL.punct, close) .. (rest ~= "" and HighlightSpell(rest) or "")
end

local function HighlightCond(s)
    local out, pos = {}, 1
    while pos <= #s + 1 do
        local e = s:find(",", pos, true)
        local tok = s:sub(pos, (e or #s + 1) - 1)
        if tok:match("^%s*@") then
            out[#out + 1] = C(COL.target, tok)
        else
            local k, sep, v = tok:match("^(.-)([:=])(.*)$")
            if k then
                out[#out + 1] = C(COL.cond, k) .. C(COL.punct, sep) .. C(COL.spell, v)
            else
                out[#out + 1] = C(COL.cond, tok)
            end
        end
        if e then
            out[#out + 1] = C(COL.punct, ",")
            pos = e + 1
        else
            break
        end
    end
    return table.concat(out)
end

local function HighlightArgs(s)
    local out, i, n = {}, 1, #s
    while i <= n do
        local c = s:sub(i, i)
        if c == "[" then
            local j = s:find("]", i, true)
            local inner = s:sub(i + 1, (j or n + 1) - 1)
            out[#out + 1] = C(COL.punct, "[") .. HighlightCond(inner) .. (j and C(COL.punct, "]") or "")
            i = (j or n) + 1
        elseif c == ";" then
            out[#out + 1] = C(COL.punct, ";")
            i = i + 1
        else
            local j = s:find("[%[;]", i) or n + 1
            out[#out + 1] = HighlightSpell(s:sub(i, j - 1))
            i = j
        end
    end
    return table.concat(out)
end

-- A line without a leading slash continues the previous command, so it
-- inherits that command's mode ("lua" after /run, "args" after /cast, ...).
local function HighlightLine(line, mode)
    local lead, rest = line:match("^(%s*)(.*)$")
    local first = rest:sub(1, 1)
    if first == "#" then
        local word, tail = rest:match("^(#%S*)(.*)$")
        local lw = word:lower()
        if lw == "#showtooltip" or lw == "#show" then
            return lead .. C(COL.directive, word) .. HighlightArgs(tail), nil
        end
        return lead .. C(COL.directive, word) .. C(COL.spell, tail), nil
    elseif first == "/" then
        local word, tail = rest:match("^(/%S*)(.*)$")
        local lw = word:lower()
        local color = KnownSlash(lw) and COL.slash or COL.unknown
        if LUA_COMMANDS[lw] then
            return lead .. C(color, word) .. HighlightLua(tail), "lua"
        end
        return lead .. C(color, word) .. HighlightArgs(tail), "args"
    elseif rest == "" then
        return Esc(line), mode
    elseif mode == "lua" then
        return lead .. HighlightLua(rest), mode
    elseif mode == "args" then
        return lead .. HighlightArgs(rest), mode
    end
    return Esc(line), mode
end

local function Highlight(plain)
    if MacroIDEDB and MacroIDEDB.plain then return Esc(plain) end
    local out, mode = {}, nil
    for line in (plain .. "\n"):gmatch("(.-)\n") do
        out[#out + 1], mode = HighlightLine(line, mode)
    end
    return table.concat(out, "\n")
end

-- Raw editbox text = plain text + our color codes. These helpers convert
-- between the two and keep the cursor in the right place.
local function Parse(raw)
    local tokens, i, n = {}, 1, #raw
    while i <= n do
        local b = raw:byte(i)
        if b == 124 then
            local nx = raw:sub(i + 1, i + 1)
            if nx == "|" then
                tokens[#tokens + 1] = { k = "pipe", u = 2 }
                i = i + 2
            elseif nx == "r" then
                tokens[#tokens + 1] = { k = "code", u = 2 }
                i = i + 2
            elseif nx == "c" and raw:sub(i + 2, i + 9):match("^%x%x%x%x%x%x%x%x$") then
                tokens[#tokens + 1] = { k = "code", u = 10 }
                i = i + 10
            else
                tokens[#tokens + 1] = { k = "char", s = "|", u = 1 }
                i = i + 1
            end
        else
            local bl = b < 0x80 and 1 or (b < 0xE0 and 2 or (b < 0xF0 and 3 or 4))
            tokens[#tokens + 1] = { k = "char", s = raw:sub(i, i + bl - 1), u = 1 }
            i = i + bl
        end
    end
    return tokens
end

local function Strip(raw, limit)
    local out, n = {}, 0
    for _, t in ipairs(Parse(raw)) do
        if t.k ~= "code" then
            if limit and n >= limit then break end
            out[#out + 1] = (t.k == "pipe") and "|" or t.s
            n = n + 1
        end
    end
    return table.concat(out), n
end

local function RawToPlain(raw, cursor)
    local units, plain = 0, 0
    for _, t in ipairs(Parse(raw)) do
        if units >= cursor then break end
        units = units + t.u
        if t.k ~= "code" then plain = plain + 1 end
    end
    return plain
end

-- Put the cursor right after the target-th visible character, never inside or
-- after a colour code. (A cursor sitting after a following "|cffXXXXXX" made
-- Backspace chew on the code instead of the text.)
local function PlainToRaw(raw, target)
    local units, plain, at = 0, 0, 0
    if target <= 0 then return 0 end
    for _, t in ipairs(Parse(raw)) do
        units = units + t.u
        if t.k ~= "code" then
            plain = plain + 1
            at = units
            if plain >= target then break end
        end
    end
    return at
end

----------------------------------------------------------------------
-- Undo / redo history (plain text snapshots)
----------------------------------------------------------------------

local History = {}
local HISTORY_MAX = 100
local hist

function History.new(text)
    return { stack = { { text = text, cur = 0 } }, idx = 1, kind = nil, time = 0 }
end

-- force = true always starts a new undo step (completions, panel inserts).
-- Otherwise quick one-character edits merge into the current step.
function History.record(h, text, cur, force, now)
    local top = h.stack[h.idx]
    if top.text == text then
        top.cur = cur
        return
    end
    local merge = not force and h.kind == "type" and h.idx == #h.stack and h.idx > 1
        and now - h.time < 1 and math.abs(#text - #top.text) <= 1
    if merge then
        top.text, top.cur = text, cur
    else
        for i = #h.stack, h.idx + 1, -1 do h.stack[i] = nil end
        h.stack[#h.stack + 1] = { text = text, cur = cur }
        if #h.stack > HISTORY_MAX then table.remove(h.stack, 1) end
        h.idx = #h.stack
    end
    h.kind = force and "cmd" or "type"
    h.time = now
end

-- Returns the state to show and where to put the cursor, or nil.
function History.undo(h)
    if h.idx <= 1 then return nil end
    local leaving = h.stack[h.idx]
    h.idx = h.idx - 1
    h.kind = nil
    return h.stack[h.idx], leaving.cur
end

function History.redo(h)
    if h.idx >= #h.stack then return nil end
    h.idx = h.idx + 1
    h.kind = nil
    local st = h.stack[h.idx]
    return st, st.cur
end

----------------------------------------------------------------------
-- Macro actions
----------------------------------------------------------------------

local function NewMacro(perCharacter)
    if InCombatLockdown() then return end
    local numAccount, numCharacter = GetNumMacros()
    if perCharacter and numCharacter >= MAX_CHARACTER then
        Print("Character macro slots are full (" .. MAX_CHARACTER .. ").")
        return
    elseif not perCharacter and numAccount >= MAX_ACCOUNT then
        Print("Account macro slots are full (" .. MAX_ACCOUNT .. ").")
        return
    end
    local name, n = "New Macro", 1
    while GetMacroIndexByName(name) ~= 0 do
        n = n + 1
        name = "New Macro " .. n
    end
    local index = CreateMacro(name, DEFAULT_ICON, "#showtooltip", perCharacter and true or false)
    Collapsed()[perCharacter and "character" or "account"] = false
    RefreshTree()
    if index then TrySelect(index) end
end

local function SaveMacro()
    local index = state.selected
    if not index or InCombatLockdown() then return end
    local typed = ui.nameBox:GetText()
    local name
    if typed == state.baseName then
        name = state.baseName
    else
        name = strtrim(typed)
        if name == "" then name = "Unnamed" end
        local found = GetMacroIndexByName(name)
        if found ~= 0 and found ~= index then
            Print("A macro named \"" .. name .. "\" already exists. Pick another name.")
            return
        end
    end
    local _, icon = GetMacroInfo(index)
    icon = state.icon or icon
    local body = Strip(ui.editBox:GetText())
    local newIndex = EditMacro(index, name, icon or DEFAULT_ICON, body)
    Fire(ns.onSave, newIndex or index, name, body)
    RefreshTree()
    Select(newIndex or index, true)
end

StaticPopupDialogs["MACROIDE_DISCARD"] = {
    text = "Discard your unsaved changes?",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data) Select(data) end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["MACROIDE_DELETE"] = {
    text = "Delete macro \"%s\"? This can't be undone.",
    button1 = DELETE,
    button2 = CANCEL,
    OnAccept = function(self, data)
        if InCombatLockdown() then return end
        DeleteMacro(data)
        RefreshTree()
        Select(nil)
    end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

----------------------------------------------------------------------
-- Selection and UI state
----------------------------------------------------------------------

function Select(index, keep)
    if HidePopup then HidePopup() end
    state.loading = true
    state.selected = index
    state.refId = nil
    state.icon = nil
    if index then
        local name, icon, body = GetMacroInfo(index)
        state.baseIcon = icon or DEFAULT_ICON
        state.baseName = name or ""
        state.baseBody = body or ""
        ui.nameBox:SetText(state.baseName)
        ui.editBox:SetText(Highlight(state.baseBody))
        ui.editBox:SetCursorPosition(0)
    else
        state.baseName, state.baseBody = "", ""
        ui.nameBox:SetText("")
        ui.editBox:SetText("")
    end
    ui.scroll:SetVerticalScroll(0)
    if not keep or not hist then hist = History.new(state.baseBody) end
    state.dirty = false
    state.loading = false
    RefreshTree()
    UpdateUI()
    Fire(ns.onSelect, index, state.baseName, state.baseBody, keep)
end

function TrySelect(index)
    if state.dirty and index ~= state.selected then
        StaticPopup_Show("MACROIDE_DISCARD", nil, nil, index)
    else
        Select(index)
    end
end

function UpdateUI()
    if not ui.frame then return end
    local locked = InCombatLockdown()
    local has = state.selected ~= nil
    local canEdit = has and not locked
    ui.nameBox:SetEnabled(canEdit)
    ui.editBox:SetEnabled(canEdit)
    ui.save:SetEnabled(canEdit and state.dirty)
    ui.delete:SetEnabled(canEdit)
    if ui.duplicate then ui.duplicate:SetEnabled(canEdit) end
    local _, count = Strip(ui.editBox:GetText())
    ui.counter:SetText(count .. " / " .. MAX_BODY)
    if locked then
        ui.status:SetText("|cffff5555Locked during combat|r")
    elseif not has then
        ui.status:SetText("Select a macro, or press + to create one")
    elseif state.dirty then
        ui.status:SetText("|cffffd100Unsaved changes|r")
    else
        ui.status:SetText("Saved")
    end
end

local function MarkDirty()
    if state.loading or not state.selected then return end
    state.dirty = (ui.nameBox:GetText() ~= state.baseName)
        or (Strip(ui.editBox:GetText()) ~= state.baseBody)
        or (state.icon ~= nil and state.icon ~= state.baseIcon)
    UpdateUI()
end

local rehighlighting = false
-- Is text highlighted (dragged, Shift+arrows, Ctrl+A)? The editbox can't tell us, so we track it.
local sel = { active = false, drag = false, moved = false, down = false, startCur = 0, textTime = -1 }
local pendingEnter  -- { expected = plain, cursor = n } while swallowing the newline an Enter-accept would add

local function RecordEdit(force)
    local edit = ui.editBox
    if not hist or not edit or state.loading or not state.selected then return end
    local raw = edit:GetText()
    History.record(hist, (Strip(raw)), RawToPlain(raw, edit:GetCursorPosition()), force, GetTime())
end

local function OnEditChanged(self)
    sel.active, sel.moved, sel.textTime = false, false, GetTime()
    if rehighlighting then return end
    local raw = self:GetText()
    local plain = Strip(raw, MAX_BODY)
    local cursor = RawToPlain(raw, self:GetCursorPosition())
    local pe = pendingEnter
    if pe then
        pendingEnter = nil
        if plain ~= pe.expected then
            local i = 1
            while i <= #plain and plain:byte(i) == pe.expected:byte(i) do i = i + 1 end
            if plain:sub(i, i) == "\n" and plain:sub(1, i - 1) .. plain:sub(i + 1) == pe.expected then
                plain, cursor = pe.expected, pe.cursor
                raw = nil
            end
        end
    end
    local newRaw = Highlight(plain)
    if newRaw ~= raw then
        rehighlighting = true
        self:SetText(newRaw)
        self:SetCursorPosition(PlainToRaw(newRaw, cursor))
        rehighlighting = false
    end
    MarkDirty()
    RecordEdit(false)
    if Schedule then Schedule() end
    if ns.onTextEdited then ns.onTextEdited() end
end

function ns.LoadText(name, body)
    if InCombatLockdown() or not state.selected then return end
    rehighlighting = true
    ui.editBox:SetText(Highlight(body))
    local raw = ui.editBox:GetText()
    local _, total = Strip(raw)
    ui.editBox:SetCursorPosition(PlainToRaw(raw, total))
    rehighlighting = false
    ui.nameBox:SetText(name or "")
    HidePopup()
    MarkDirty()
    RecordEdit(true)
end

function ns.Toggle()
    ui.frame:SetShown(not ui.frame:IsShown())
end

----------------------------------------------------------------------
-- Completion: what to suggest (pure logic, no UI)
----------------------------------------------------------------------

local DIRECTIVES = { "#showtooltip", "#show" }

local CONDITIONALS = {
    "actionbar", "bar", "bonusbar", "btn", "button", "channeling", "combat", "cursor",
    "dead", "equipped", "exists", "extrabar", "flyable", "flying", "form", "group",
    "harm", "help", "indoors", "known", "mod", "modifier", "mounted", "outdoors",
    "overridebar", "party", "pet", "petbattle", "possessbar", "raid", "spec", "stance",
    "stealth", "swimming", "talent", "unithasvehicleui", "vehicleui", "worn",
    "nocombat", "nochanneling", "nocursor", "nodead", "noequipped", "noexists",
    "noflying", "noform", "nogroup", "noharm", "nohelp", "noindoors", "nomod",
    "nomounted", "nooutdoors", "nopet", "nospec", "nostance", "nostealth",
    "noswimming", "novehicleui",
}
table.sort(CONDITIONALS)

local TARGETS = {
    "@player", "@target", "@focus", "@mouseover", "@pet", "@targettarget",
    "@focustarget", "@cursor", "@party1", "@party2", "@party3", "@party4",
    "@softenemy", "@softfriend", "@softinteract", "@vehicle", "@none",
}
local MODS = { "alt", "ctrl", "shift" }

local CASTLIKE = { ["/cast"] = true, ["/castsequence"] = true, ["/castrandom"] = true,
    ["/use"] = true, ["/userandom"] = true }
local ITEMLIKE = { ["/cast"] = true, ["/castsequence"] = true, ["/castrandom"] = true,
    ["/use"] = true, ["/userandom"] = true, ["/equip"] = true, ["/equipslot"] = true }

local Sources = {}

function Sources.slash()
    if cache.slash then return cache.slash end
    local set = {}
    for w in pairs(FALLBACK_SLASH) do set[w] = true end
    if hash_SlashCmdList then
        for k in pairs(hash_SlashCmdList) do
            if type(k) == "string" then set[k:lower()] = true end
        end
    end
    if hash_EmoteTokenList then
        for k in pairs(hash_EmoteTokenList) do
            if type(k) == "string" then set[k:lower()] = true end
        end
    end
    local list = {}
    for w in pairs(set) do list[#list + 1] = w end
    table.sort(list)
    if hash_SlashCmdList then cache.slash = list end
    return list
end

-- Returns the sorted spell names and a table of known ranks keyed by lower-case
-- name: { name, list = {1, 3}, has = {[1]=true, [3]=true}, from = {[1]="book", ...} }.
local function BuildSpells()
    local list, seen, ranks = {}, {}, {}
    local function addRank(name, n, id)
        local key = name:lower()
        local r = ranks[key]
        if not r then
            r = { name = name, list = {}, has = {}, from = {}, ids = {} }
            ranks[key] = r
        end
        if not r.has[n] then
            r.has[n] = true
            r.list[#r.list + 1] = n
        end
        if id then r.ids[n] = id end
        return r
    end
    pcall(function()
        local book = C_SpellBook
        local bank = Enum.SpellBookSpellBank.Player
        local T = Enum.SpellBookItemType
        for line = 1, book.GetNumSpellBookSkillLines() do
            local li = book.GetSpellBookSkillLineInfo(line)
            if li then
                for i = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
                    local info = book.GetSpellBookItemInfo(i, bank)
                    if info and info.name and not info.isPassive
                        and (info.itemType == T.Spell or info.itemType == T.Flyout) then
                        local sub = info.subName
                        if (sub == nil or sub == "") and info.itemType == T.Spell then
                            pcall(function() sub = C_Spell.GetSpellSubtext(info.spellID or info.actionID) end)
                        end
                        local n = type(sub) == "string" and tonumber(sub:match("[Rr]ank%s*(%d+)"))
                        if n then
                            local r = addRank(info.name, n, info.spellID or info.actionID)
                            r.from[n] = "book"
                        end
                        if not seen[info.name] then
                            seen[info.name] = true
                            list[#list + 1] = info.name
                        end
                    end
                end
            end
        end
    end)
    -- The spellbook may only list your newest rank. Look the lower ones up by name,
    -- and only believe an answer that is a different spell id from every rank we know.
    for _, r in pairs(ranks) do
        table.sort(r.list)
        local top = r.list[#r.list]
        local used = {}
        for _, id in pairs(r.ids) do used[id] = true end
        for n = 1, top - 1 do
            if not r.has[n] then
                local ok, res = pcall(C_Spell.GetSpellInfo, r.name .. "(Rank " .. n .. ")")
                local id = ok and type(res) == "table" and res.spellID
                if id and not used[id] then
                    used[id] = true
                    addRank(r.name, n, id)
                    r.from[n] = "lookup"
                end
            end
        end
        table.sort(r.list)
    end
    table.sort(list)
    return list, ranks
end

local function BuildItems()
    local list, seen = {}, {}
    pcall(function()
        local last = (NUM_BAG_SLOTS or 4) + 1
        for bag = 0, last do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                local name = info and info.itemName
                if name and not seen[name] then
                    seen[name] = true
                    list[#list + 1] = name
                end
            end
        end
    end)
    table.sort(list)
    return list
end

function Sources.spells()
    local now = GetTime and GetTime() or 0
    if not cache.spells or now - (cache.spellsAt or 0) > 30 then
        if not cache.spells and now < (cache.emptyUntil or 0) then return {} end
        local list, ranks = BuildSpells()
        if #list == 0 then
            cache.emptyUntil = now + 3  -- spellbook not ready yet: retry shortly, don't remember an empty answer
            return list
        end
        cache.spells, cache.ranks, cache.spellsAt = list, ranks, now
    end
    return cache.spells
end

function Sources.ranks()
    Sources.spells()
    return cache.ranks or {}
end

RankLookup = function(lowerName)
    return Sources.ranks()[lowerName]
end

function Sources.items()
    if not cache.items then cache.items = BuildItems() end
    return cache.items
end

local function Filter(list, prefix, kind, suffix, out, limit)
    local p = prefix:lower()
    local starts, inside = {}, {}
    for _, name in ipairs(list) do
        local pos = name:lower():find(p, 1, true)
        if pos == 1 then
            starts[#starts + 1] = name
        elseif pos and name:sub(pos - 1, pos - 1) == " " then
            inside[#inside + 1] = name
        end
    end
    for _, group in ipairs({ starts, inside }) do
        for _, name in ipairs(group) do
            if #out >= limit then return end
            out[#out + 1] = { text = name, insert = name .. (suffix or ""), kind = kind }
        end
    end
end

local function LastIndex(s, ch)
    for i = #s, 1, -1 do
        if s:sub(i, i) == ch then return i end
    end
end

local function InStringOrComment(s)
    local i, n, quote = 1, #s, nil
    while i <= n do
        local c = s:sub(i, i)
        if quote then
            if c == "\\" then i = i + 1
            elseif c == quote then quote = nil end
        elseif c == '"' or c == "'" then
            quote = c
        elseif s:sub(i, i + 1) == "--" then
            return true
        end
        i = i + 1
    end
    return quote ~= nil
end

local function LuaCandidates(token, out)
    local base, partial = token:match("^(.*)%.([%w_]*)$")
    local source, prefix, label = _G, token, ""
    if base then
        for part in base:gmatch("[^.]+") do
            if type(source) ~= "table" then return end
            source = source[part]
        end
        if type(source) ~= "table" then return end
        prefix, label = partial, base .. "."
    elseif #token < 2 then
        return
    end
    local p, names = prefix:lower(), {}
    for k, v in pairs(source) do
        local t = type(v)
        if type(k) == "string" and (t == "function" or t == "table") and k:lower():sub(1, #p) == p then
            names[#names + 1] = k
        end
    end
    table.sort(names)
    for i = 1, math.min(#names, 12) do
        local full = label .. names[i]
        out[#out + 1] = { text = full, insert = full, kind = type(source[names[i]]) }
    end
end

local afterText = ""

-- After "Spell Name (" or "Spell Name " offer the ranks you know.
local function RankCandidates(token, start)
    local name, partial = token:match("^(.-)%s*%(([^)]*)$")
    local at
    if name then
        at = start + #token - #partial - 1
    else
        name = token:match("^(.-)%s+$")
        if not name or afterText:match("^%s*%(") then return nil end
        partial, at = nil, start + #token
    end
    local data = Sources.ranks()[((name:gsub("^%s+", ""):gsub("%s+$", ""))):lower()]
    if not data or #data.list < (partial and 1 or 2) then return nil end
    local want = partial and ("(" .. partial):lower() or ""
    local out = {}
    for _, n in ipairs(data.list) do
        local label = "(Rank " .. n .. ")"
        local match = want == "" or label:lower():find(want, 1, true) == 1
            or (partial and partial:match("^%d+$") and tostring(n):find(partial, 1, true) == 1)
        if match then out[#out + 1] = { text = label, insert = label, kind = "rank", rank = true } end
    end
    if #out == 0 then return nil end
    return out, at, partial and ("(" .. partial) or ""
end

local function CompleteArgs(mode, cmd, a, aStart)
    local out = {}
    if mode == "lua" then
        if InStringOrComment(a) then return nil end
        local token = a:match("[%a_][%w_%.]*$")
        if not token then return nil end
        LuaCandidates(token, out)
        return out, aStart + #a - #token, token
    end

    local open, close = LastIndex(a, "["), LastIndex(a, "]")
    if open and (not close or open > close) then
        local inner = a:sub(open + 1)
        local seg = inner:match("[^,]*$")
        local lead = seg:match("^%s*")
        local token = seg:sub(#lead + 1)
        local start = aStart + open + (#inner - #seg) + #lead
        if token:sub(1, 1) == "@" then
            Filter(TARGETS, token, "target", nil, out, 12)
        elseif token:find("[:=]") then
            local key, _, val = token:match("^(.-)([:=])(.*)$")
            if key ~= "mod" and key ~= "modifier" then return nil end
            local v = val:match("[^/]*$")
            start = start + #token - #v
            token = v
            Filter(MODS, token, "modifier", nil, out, 6)
        else
            Filter(CONDITIONALS, token, "condition", nil, out, 12)
        end
        return out, start, token
    end

    local wantSpells, wantItems = CASTLIKE[cmd], ITEMLIKE[cmd]
    if not (wantSpells or wantItems) then return nil end
    local sep = 0
    local splitCommas = (cmd == "/castsequence" or cmd == "/castrandom")
    for i = #a, 1, -1 do
        local ch = a:sub(i, i)
        if ch == "]" or ch == ";" or (splitCommas and ch == ",") then
            sep = i
            break
        end
    end
    local seg = a:sub(sep + 1)
    local lead = seg:match("^[%s!?]*")
    local token = seg:sub(#lead + 1)
    local start = aStart + sep + #lead
    if cmd == "/equipslot" then
        local num = token:match("^%d+%s+")
        if num then
            start = start + #num
            token = token:sub(#num + 1)
        end
    end
    if #token < 1 then return nil end
    if wantSpells then
        local ri, rs, rt = RankCandidates(token, start)
        if ri then return ri, rs, rt end
    end
    if wantSpells then Filter(Sources.spells(), token, "spell", nil, out, 40) end
    if wantItems then Filter(Sources.items(), token, "item", nil, out, #out + 10) end
    local stop = splitCommas and "[;,%[%]\n]" or "[;%[%]\n]"
    for _, it in ipairs(out) do it.stop = stop end
    return out, start, token
end

-- plain: macro text, bcur: byte offset of the cursor.
-- Returns items, start (byte index where the token begins), token.
local function Complete(plain, bcur)
    afterText = plain:sub(bcur + 1)
    local before = plain:sub(1, bcur)
    local lineStart = before:match(".*\n()") or 1
    local line = before:sub(lineStart)
    local mode, cmd
    for l in before:sub(1, lineStart - 1):gmatch("(.-)\n") do
        local rest = l:match("^%s*(.*)$")
        local f = rest:sub(1, 1)
        if f == "#" then
            mode, cmd = nil, nil
        elseif f == "/" then
            cmd = rest:match("^(/%S*)"):lower()
            mode = LUA_COMMANDS[cmd] and "lua" or "args"
        end
    end
    local lead, rest = line:match("^(%s*)(.*)$")
    local restStart = lineStart + #lead
    local first = rest:sub(1, 1)
    local out = {}
    if first == "#" then
        if rest:find("%s") then
            local lw = rest:match("^(#%S*)"):lower()
            if lw == "#showtooltip" or lw == "#show" then
                return CompleteArgs("args", "/use", rest:sub(#lw + 1), restStart + #lw)
            end
            return nil
        end
        Filter(DIRECTIVES, rest, "directive", " ", out, 10)
        return out, restStart, rest
    elseif first == "/" then
        local word = rest:match("^(/%S*)")
        if #word == #rest then
            if #rest < 2 then return nil end
            Filter(Sources.slash(), rest, "command", " ", out, 10)
            return out, restStart, rest
        end
        cmd = word:lower()
        mode = LUA_COMMANDS[cmd] and "lua" or "args"
        return CompleteArgs(mode, cmd, rest:sub(#word + 1), restStart + #word)
    elseif mode then
        return CompleteArgs(mode, cmd, rest, restStart)
    end
    return nil
end

local function ByteOffset(s, chars)
    local i = 1
    for _ = 1, chars do
        local b = s:byte(i)
        if not b then break end
        i = i + (b < 0x80 and 1 or (b < 0xE0 and 2 or (b < 0xF0 and 3 or 4)))
    end
    return i - 1
end

local function CharCount(s)
    local _, n = s:gsub("[^\128-\191]", "")
    return n
end

-- Swap the token for the chosen text. Returns new plain text and the new
-- cursor position in characters.
local function ApplyCompletion(plain, start, bcur, insert, tail)
    local new = plain:sub(1, start - 1) .. insert .. plain:sub(bcur + 1 + (tail or 0))
    return new, CharCount(new:sub(1, start - 1 + #insert))
end

-- How many characters after the cursor belong to the word being completed:
-- the part of the chosen name already typed after the cursor, plus any
-- leftover word characters.
local function TailLength(plain, bcur, it)
    if it.rank then
        -- "Spell (Ra|nk 1)": swallow the rest of the old rank text, including its ")".
        local m = plain:match("^[%w ]*%)", bcur + 1)
        return m and #m or 0
    end
    local text, token = it.text, it.token or ""
    if it.stop then
        -- Spell and item names can have spaces: take everything up to the next separator.
        local e = plain:find(it.stop, bcur + 1)
        local region = plain:sub(bcur + 1, (e or #plain + 1) - 1)
        return #(region:gsub("%s+$", ""))
    end
    local cont = ""
    if text:sub(1, #token):lower() == token:lower() then cont = text:sub(#token + 1) end
    local k = 0
    while k < #cont and plain:sub(bcur + k + 1, bcur + k + 1):lower() == cont:sub(k + 1, k + 1):lower() do
        k = k + 1
    end
    local extra = plain:match("^[%w_'%-]*", bcur + k + 1) or ""
    return k + #extra
end

local function ApplyItem(plain, start, bcur, token, it)
    it.token = token
    local tail = TailLength(plain, bcur, it)
    local insert, bump = it.insert, 0
    if insert:sub(-1) == " " and plain:sub(bcur + tail + 1, bcur + tail + 1) == " " then
        insert, bump = insert:sub(1, -2), 1
    end
    local new, cursor = ApplyCompletion(plain, start, bcur, insert, tail)
    return new, cursor + bump
end

-- completion core end

----------------------------------------------------------------------
-- Folder tree
----------------------------------------------------------------------

local function BuildList()
    local list = {}
    local numAccount, numCharacter = GetNumMacros()
    local collapsed = Collapsed()
    local filter = ns.filterText or ""
    local function add(key, label, count, max, first)
        local found = {}
        for i = first, first + count - 1 do
            if filter == "" then
                found[#found + 1] = i
            else
                local n, _, b = GetMacroInfo(i)
                if ((n or "") .. " " .. (b or "")):lower():find(filter, 1, true) then found[#found + 1] = i end
            end
        end
        local isCol = filter == "" and (collapsed[key] and true or false)
        list[#list + 1] = { type = "header", key = key, label = label, count = count, max = max, collapsed = isCol,
            countText = filter ~= "" and (#found .. " found") or nil }
        if not isCol then
            for _, i in ipairs(found) do
                list[#list + 1] = { type = "macro", index = i }
            end
        end
    end
    add("account", "Account macros", numAccount, MAX_ACCOUNT, 1)
    add("character", "Character specific", numCharacter, MAX_CHARACTER, MAX_ACCOUNT + 1)
    if ns.extraList then ns.extraList(list, collapsed) end
    return list
end

local function GetRow(i)
    local row = rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, ui.tree.child)
    row:SetSize(TREE_W, ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(ns.Theme.selColor())
    row.sel:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.count:SetJustifyH("RIGHT")
    row.plus = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.plus:SetSize(20, 16)
    row.plus:SetText("+")
    ns.Theme.button(row.plus)
    row.plus:SetPoint("RIGHT", -2, 0)
    row.count:SetPoint("RIGHT", row.plus, "LEFT", -4, 0)
    row.plus:SetScript("OnClick", function()
        if row.item and row.item.noPlus then return end
        NewMacro(row.item and row.item.key == "character")
    end)
    row:SetScript("OnClick", function(self)
        local item = self.item
        if not item then return end
        if item.type == "header" then
            local c = Collapsed()
            c[item.key] = not item.collapsed
            RefreshTree()
        elseif item.type == "ref" then
            if ns.onRef then ns.onRef(item) end
        else
            TrySelect(item.index)
        end
    end)
    row:RegisterForDrag("LeftButton")
    row:SetScript("OnDragStart", function(self)
        local item = self.item
        if not item or item.type ~= "macro" then return end
        if InCombatLockdown() then
            Print("Can't pick up macros during combat.")
            return
        end
        if not GetMacroInfo(item.index) then return end
        ClearCursor()
        PickupMacro(item.index)
        ns.dragging = item
    end)
    row:SetScript("OnDragStop", function()
        local item = ns.dragging
        ns.dragging = nil
        if item and ns.onDragStop then ns.onDragStop(item) end
    end)
    row:SetScript("OnEnter", function(self)
        local item = self.item
        if not item or item.type ~= "macro" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Drag to an action bar", 1, 1, 1)
        GameTooltip:AddLine("Drag onto the other section to move it (hold Ctrl to copy).", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = row
    return row
end

function RefreshTree()
    if not ui.tree then return end
    local list = BuildList()
    local collapsed = Collapsed()
    for i, item in ipairs(list) do
        local row = GetRow(i)
        row.item = item
        row.icon:ClearAllPoints()
        row.text:ClearAllPoints()
        if item.type == "header" then
            row.icon:SetPoint("LEFT", 2, 0)
            row.icon:SetTexture(item.collapsed
                and "Interface\\Buttons\\UI-PlusButton-Up"
                or "Interface\\Buttons\\UI-MinusButton-Up")
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
            row.text:SetPoint("RIGHT", row.count, "LEFT", -2, 0)
            row.text:SetFontObject(GameFontNormalSmall)
            row.text:SetText(item.label)
            row.count:SetText(item.countText or (item.count .. "/" .. item.max))
            row.count:Show()
            row.plus:SetShown(not item.noPlus)
            row.sel:Hide()
        elseif item.type == "ref" then
            row.icon:SetPoint("LEFT", 16, 0)
            row.icon:SetTexture(item.icon or DEFAULT_ICON)
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
            row.text:SetPoint("RIGHT", row, "RIGHT", -2, 0)
            row.text:SetFontObject(GameFontHighlightSmall)
            local shown = strtrim(item.label or "")
            if shown == "" then shown = "|cff888888(blank name)|r" end
            row.text:SetText(shown)
            row.count:Hide()
            row.plus:Hide()
            row.sel:SetShown(item.id == state.refId)
        else
            local name, icon = GetMacroInfo(item.index)
            row.icon:SetPoint("LEFT", 16, 0)
            row.icon:SetTexture(icon or DEFAULT_ICON)
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
            row.text:SetPoint("RIGHT", row, "RIGHT", -2, 0)
            row.text:SetFontObject(GameFontHighlightSmall)
            local shown = name and strtrim(name) or ""
            if shown == "" then shown = "|cff888888(blank name)|r" end
            row.text:SetText(shown)
            row.count:Hide()
            row.plus:Hide()
            row.sel:SetShown(item.index == state.selected and not state.refId)
        end
        row:Show()
    end
    for i = #list + 1, #rows do
        rows[i].item = nil
        rows[i]:Hide()
    end
    ui.tree.child:SetHeight(math.max(#list * ROW_H, 1))
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------

local PANEL_BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local rep = { key = nil, t = 0, nextAt = 0 }
local StartRepeat, StopRepeat

local function SetCapture(on)
    local e = ui.editBox
    if e and e.SetAltArrowKeyMode then e:SetAltArrowKeyMode(on) end
end

local function KeyHeld(k)
    local ok, v = pcall(IsKeyDown, k)
    return ok and v
end

local MAX_ROWS, POPUP_W, POPUP_ROW = 10, 300, 16
local popup
local comp = { items = {}, sel = 1, top = 1, start = 1, token = "", key = "", shown = false }
local pending = false

local function BuildPopup()
    if popup then return end
    popup = CreateFrame("Frame", "MacroIDEPopup", ui.frame, "BackdropTemplate")
    popup:SetBackdrop(PANEL_BACKDROP)
    popup:SetBackdropColor(0.05, 0.05, 0.08, 0.98)
    ns.Theme.frame(popup, "popup")
    popup:SetFrameStrata("TOOLTIP")
    popup:SetClampedToScreen(true)
    popup.rows = {}
    for i = 1, MAX_ROWS do
        local row = CreateFrame("Button", nil, popup)
        row:SetSize(POPUP_W - 10, POPUP_ROW)
        row:SetPoint("TOPLEFT", 5, -5 - (i - 1) * POPUP_ROW)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.sel = row:CreateTexture(nil, "BACKGROUND")
        row.sel:SetAllPoints()
        row.sel:SetColorTexture(ns.Theme.popupSel())
        row.sel:Hide()
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 4, 0)
        row.label:SetPoint("RIGHT", -72, 0)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row.kind = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.kind:SetPoint("RIGHT", -4, 0)
        row:SetScript("OnClick", function(self)
            comp.sel = self.idx or 1
            ns.AcceptCompletion()
        end)
        popup.rows[i] = row
    end
    popup.count = popup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    popup.count:SetPoint("BOTTOMRIGHT", -8, 4)
    ns.popupRows = popup.rows
    popup:Hide()
end

local function ShowPopup()
    BuildPopup()
    local total = #comp.items
    local n = math.min(total, MAX_ROWS)
    if comp.sel < comp.top then
        comp.top = comp.sel
    elseif comp.sel > comp.top + MAX_ROWS - 1 then
        comp.top = comp.sel - MAX_ROWS + 1
    end
    comp.top = math.max(1, math.min(comp.top, math.max(1, total - MAX_ROWS + 1)))
    for i = 1, MAX_ROWS do
        local idx = comp.top + i - 1
        local row, it = popup.rows[i], comp.items[idx]
        if it and i <= n then
            row.idx = idx
            row.label:SetText(it.text)
            row.kind:SetText(it.kind)
            row.sel:SetShown(idx == comp.sel)
            row:Show()
        else
            row:Hide()
        end
    end
    popup.count:SetText(total > MAX_ROWS and (comp.sel .. "/" .. total) or "")
    popup:SetSize(POPUP_W, n * POPUP_ROW + 10 + (total > MAX_ROWS and 14 or 0))
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", ui.editBox, "TOPLEFT", ui.cx or 0, (ui.cy or 0) - (ui.ch or 14) - 2)
    popup:Show()
    comp.shown = true
    SetCapture(true)
    -- Describe the selected suggestion beside the list.
    local it = comp.items[comp.sel]
    local info = it and ns.Docs and ns.Docs.Lookup(it.kind, it.text)
    if info then
        ns.Docs.ShowTooltip(popup, "ANCHOR_NONE", info)
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", popup, "TOPRIGHT", 4, 0)
    elseif ns.Docs then
        ns.Docs.Hide(popup)
    end
end

function HidePopup()
    comp.shown = false
    if popup then
        popup:Hide()
        if ns.Docs then ns.Docs.Hide(popup) end
    end
    if not rep.key then SetCapture(false) end
end

local function UpdateCompletion()
    if comp.hold then return end
    if sel.active or (sel.drag and sel.moved) then return HidePopup() end
    local edit = ui.editBox
    if not edit or MacroIDEDB.complete == false or not state.selected
        or InCombatLockdown() or not edit:HasFocus() then
        return HidePopup()
    end
    local raw = edit:GetText()
    local plain = Strip(raw)
    local bcur = ByteOffset(plain, RawToPlain(raw, edit:GetCursorPosition()))
    local ok, items, start, token = pcall(Complete, plain, bcur)
    if not ok then
        if not comp.warned then
            comp.warned = true
            Print("Completion error: " .. tostring(items))
        end
        return HidePopup()
    end
    if not items then return HidePopup() end
    local filtered = {}
    for _, it in ipairs(items) do
        if it.text ~= token then filtered[#filtered + 1] = it end
    end
    if #filtered == 0 then return HidePopup() end
    -- Holding Left/Right as a popup becomes available: take over the repeat so
    -- the editbox (which stops listening to arrows while the popup is up) keeps moving.
    if not rep.key and not (IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()) then
        for _, k in ipairs({ "LEFT", "RIGHT" }) do
            if KeyHeld(k) then
                StartRepeat(k)
                return HidePopup()
            end
        end
    end
    local key = start .. ":" .. token
    if key ~= comp.key then
        comp.sel, comp.top = 1, 1
        comp.key = key
    end
    comp.items, comp.start, comp.token = filtered, start, token
    if comp.sel > #filtered then comp.sel = 1 end
    ShowPopup()
end

function Schedule()
    if pending then return end
    pending = true
    C_Timer.After(0, function()
        pending = false
        UpdateCompletion()
    end)
end

function ns.AcceptCompletion(fromEnter)
    local it = comp.items[comp.sel]
    local edit = ui.editBox
    if not it or not edit then return end
    local raw = edit:GetText()
    local plain = Strip(raw)
    local bcur = ByteOffset(plain, RawToPlain(raw, edit:GetCursorPosition()))
    local new, cursor = ApplyItem(plain, comp.start, bcur, comp.token, it)
    if CharCount(new) > MAX_BODY then
        Print("That would go over " .. MAX_BODY .. " characters.")
        return
    end
    rehighlighting = true
    edit:SetText(Highlight(new))
    edit:SetCursorPosition(PlainToRaw(edit:GetText(), cursor))
    rehighlighting = false
    if fromEnter then
        pendingEnter = { expected = new, cursor = cursor }
        C_Timer.After(0.15, function() pendingEnter = nil end)
    end
    HidePopup()
    MarkDirty()
    RecordEdit(true)
    edit:SetFocus()
    Schedule()
end

local function DoUndo(redo)
    local edit = ui.editBox
    if not hist or not edit or not state.selected or InCombatLockdown() then return end
    local st, cur
    if redo then st, cur = History.redo(hist) else st, cur = History.undo(hist) end
    if not st then return end
    rehighlighting = true
    edit:SetText(Highlight(st.text))
    local _, total = Strip(edit:GetText())
    edit:SetCursorPosition(PlainToRaw(edit:GetText(), math.min(cur or st.cur, total)))
    rehighlighting = false
    HidePopup()
    MarkDirty()
end

local function MoveSelection(delta)
    local n = #comp.items
    if n == 0 then return end
    comp.sel = (comp.sel - 1 + delta) % n + 1
    ShowPopup()
end

-- panel core start
local PANEL_SECTIONS = {
    { key = "slash", label = "Slash commands", kind = "command", get = function() return Sources.slash() end },
    { key = "cond", label = "Conditionals", kind = "condition", get = function() return CONDITIONALS end },
    { key = "dir", label = "Directives", kind = "directive", get = function() return DIRECTIVES end },
    { key = "target", label = "Targets", kind = "target", get = function() return TARGETS end },
    { key = "spell", label = "My spells", kind = "spell", get = function() return Sources.spells() end },
    { key = "item", label = "Items in bags", kind = "item", get = function() return Sources.items() end },
    { key = "api", label = "API for /run", kind = "function", api = true },
}

local function ApiEntries(search)
    local out, names = {}, {}
    local s = search:lower()
    local source, p, label = _G, s, ""
    local base, partial = search:match("^(.*)%.([%w_]*)$")
    if base then
        for part in base:gmatch("[^.]+") do
            if type(source) ~= "table" then return out end
            source = source[part]
        end
        if type(source) ~= "table" then return out end
        p, label = partial:lower(), base .. "."
    elseif s == "" then
        for k, v in pairs(_G) do
            if type(k) == "string" and type(v) == "table" and k:sub(1, 2) == "C_" then
                names[#names + 1] = k
            end
        end
    elseif #s < 2 then
        return out
    end
    if #names == 0 and (base or s ~= "") then
        for k, v in pairs(source) do
            local t = type(v)
            if type(k) == "string" and (t == "function" or t == "table") and k:lower():find(p, 1, true) then
                names[#names + 1] = k
            end
        end
    end
    table.sort(names)
    for i = 1, math.min(#names, 200) do
        local full = label .. names[i]
        out[#out + 1] = { text = full, insert = full, kind = type(source[names[i]]) }
    end
    return out
end

local function BuildPanelItems(search, collapsed)
    local s = search:lower()
    local items = {}
    for _, sec in ipairs(PANEL_SECTIONS) do
        local entries = {}
        if sec.api then
            entries = ApiEntries(search)
        else
            for _, name in ipairs(sec.get()) do
                if s == "" or name:lower():find(s, 1, true) then
                    entries[#entries + 1] = { text = name, insert = name, kind = sec.kind }
                end
            end
        end
        if s == "" or #entries > 0 then
            items[#items + 1] = { header = true, key = sec.key, label = sec.label, count = #entries }
            if s ~= "" or not collapsed[sec.key] then
                for _, e in ipairs(entries) do
                    e.section = sec.key
                    items[#items + 1] = e
                end
            end
        end
    end
    return items
end

-- Work out what to type into the macro for a clicked reference entry.
local function PanelInsert(plain, bcur, it)
    local before = plain:sub(1, bcur)
    local lineStart = before:match(".*\n()") or 1
    local lineBefore = before:sub(lineStart)
    local text, k = it.insert, it.kind
    if k == "command" or k == "directive" then
        if lineBefore:find("%S") then text = "\n" .. text end
        text = text .. " "
    elseif k == "condition" or k == "target" or k == "modifier" then
        local open, close = LastIndex(lineBefore, "["), LastIndex(lineBefore, "]")
        if open and (not close or open > close) then
            local tail = lineBefore:sub(open + 1)
            if tail:find("%S") and not tail:find(",%s*$") then text = "," .. text end
        else
            text = "[" .. text .. "]"
        end
    end
    return ApplyCompletion(plain, bcur + 1, bcur, text)
end
-- panel core end

local PANEL_W, PROW_H, PROWS = 220, 18, 60
local panel = { items = {}, rows = {} }
local RefreshPanel, UpdatePanelRows

local function PanelCollapsed()
    MacroIDEDB.panelCollapsed = MacroIDEDB.panelCollapsed or { slash = true, api = true, item = true }
    return MacroIDEDB.panelCollapsed
end

local function InsertFromPanel(it)
    local edit = ui.editBox
    if not state.selected then
        Print("Select or create a macro first.")
        return
    end
    if InCombatLockdown() then return end
    local raw = edit:GetText()
    local plain = Strip(raw)
    local bcur = ByteOffset(plain, RawToPlain(raw, edit:GetCursorPosition()))
    local new, cursor = PanelInsert(plain, bcur, it)
    if CharCount(new) > MAX_BODY then
        Print("That would go over " .. MAX_BODY .. " characters.")
        return
    end
    rehighlighting = true
    edit:SetText(Highlight(new))
    edit:SetCursorPosition(PlainToRaw(edit:GetText(), cursor))
    rehighlighting = false
    MarkDirty()
    RecordEdit(true)
    edit:SetFocus()
end

function UpdatePanelRows()
    if not panel.frame then return end
    local offset = math.floor(panel.scroll:GetVerticalScroll() / PROW_H + 0.5)
    local collapsed = PanelCollapsed()
    for i = 1, PROWS do
        local row, item = panel.rows[i], panel.items[offset + i]
        if item then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", panel.child, "TOPLEFT", 0, -(offset + i - 1) * PROW_H)
            row.item = item
            row.icon:ClearAllPoints()
            row.text:ClearAllPoints()
            if item.header then
                row.icon:SetPoint("LEFT", 2, 0)
                row.icon:SetTexture(collapsed[item.key] and panel.search:GetText() == ""
                    and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
                row.icon:Show()
                row.text:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
                row.text:SetPoint("RIGHT", -4, 0)
                row.text:SetFontObject(GameFontNormalSmall)
                row.text:SetText(item.label .. " (" .. item.count .. ")")
            else
                row.icon:Hide()
                row.text:SetPoint("LEFT", 16, 0)
                row.text:SetPoint("RIGHT", -2, 0)
                row.text:SetFontObject(GameFontHighlightSmall)
                row.text:SetText(item.text)
            end
            row:Show()
        else
            row.item = nil
            row:Hide()
        end
    end
end

function RefreshPanel()
    if not panel.frame then return end
    local ok, items = pcall(BuildPanelItems, strtrim(panel.search:GetText()), PanelCollapsed())
    panel.items = ok and items or {}
    panel.child:SetHeight(math.max(#panel.items * PROW_H, 1))
    UpdatePanelRows()
end

local function BuildReference(parent)
    local rp = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    rp:SetBackdrop(PANEL_BACKDROP)
    rp:SetBackdropColor(0, 0, 0, 0.55)
    ns.Theme.frame(rp, "panel")
    ui.reference = rp
    rp:SetPoint("TOPRIGHT", -16, -44)
    rp:SetPoint("BOTTOMRIGHT", -16, 18)
    rp:SetWidth(PANEL_W)

    local search = CreateFrame("EditBox", nil, rp, "InputBoxTemplate")
    search:SetSize(PANEL_W - 30, 20)
    search:SetPoint("TOPLEFT", 16, -8)
    search:SetAutoFocus(false)
    ns.Theme.edit(search)
    search.hint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    search.hint:SetPoint("LEFT", 2, 0)
    search.hint:SetText("Search reference")
    search:SetScript("OnTextChanged", function(self)
        self.hint:SetShown(self:GetText() == "")
        panel.scroll:SetVerticalScroll(0)
        RefreshPanel()
    end)
    search:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    search:SetScript("OnEnterPressed", search.ClearFocus)

    local scroll = CreateFrame("ScrollFrame", nil, rp, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -34)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(PANEL_W - 34, 1)
    scroll:SetScrollChild(child)
    panel.frame, panel.search, panel.scroll, panel.child = rp, search, scroll, child

    for i = 1, PROWS do
        local row = CreateFrame("Button", nil, child)
        row:SetSize(PANEL_W - 34, PROW_H)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(14, 14)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            local it = self.item
            if not it then return end
            if it.header then
                local c = PanelCollapsed()
                c[it.key] = not c[it.key]
                RefreshPanel()
            elseif it.section == "api" and it.kind == "table" then
                search:SetText(it.text .. ".")
            else
                InsertFromPanel(it)
            end
        end)
        row:SetScript("OnEnter", function(self)
            local it = self.item
            local info = it and not it.header and ns.Docs and ns.Docs.Lookup(it.kind, it.text)
            if info then ns.Docs.ShowTooltip(self, "ANCHOR_LEFT", info) end
        end)
        row:SetScript("OnLeave", function(self)
            if ns.Docs then ns.Docs.Hide(self) end
        end)
        panel.rows[i] = row
    end
    scroll:HookScript("OnVerticalScroll", UpdatePanelRows)
    return rp
end

local REPEAT_DELAY, REPEAT_RATE = 0.3, 0.035

function StartRepeat(key)
    rep.key, rep.t, rep.nextAt = key, 0, REPEAT_DELAY
    if key == "LEFT" or key == "RIGHT" then comp.hold = true end
    SetCapture(true)
end

function StopRepeat()
    if not rep.key then return end
    rep.key = nil
    comp.hold = false
    if not comp.shown then SetCapture(false) end
    Schedule()
end

local function ArrowAction(key)
    if key == "UP" then
        MoveSelection(-1)
    elseif key == "DOWN" then
        MoveSelection(1)
    else
        local edit = ui.editBox
        local raw = edit:GetText()
        local _, total = Strip(raw)
        local p = RawToPlain(raw, edit:GetCursorPosition()) + (key == "LEFT" and -1 or 1)
        edit:SetCursorPosition(PlainToRaw(raw, math.max(0, math.min(p, total))))
        if comp.shown then HidePopup() end
    end
end

local function RepeatTick(elapsed)
    if not rep.key then return end
    if not KeyHeld(rep.key) or not state.selected or not ui.editBox:HasFocus()
        or ((rep.key == "UP" or rep.key == "DOWN") and not comp.shown) then
        return StopRepeat()
    end
    rep.t = rep.t + elapsed
    if rep.t >= rep.nextAt then
        rep.nextAt = rep.t + REPEAT_RATE
        ArrowAction(rep.key)
    end
end

local function Build()
    local f = CreateFrame("Frame", "MacroIDEFrame", UIParent, "BackdropTemplate")
    ui.frame = f
    f:SetSize(1040, 500)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    ns.Theme.frame(f, "frame")
    f:Hide()
    tinsert(UISpecialFrames, "MacroIDEFrame")

    -- Swallow the arrow keys while MacroIDE is open so they don't move the character.
    f:EnableKeyboard(true)
    f:SetPropagateKeyboardInput(true)
    f:SetScript("OnKeyDown", function(self, key)
        if key ~= "UP" and key ~= "DOWN" and key ~= "LEFT" and key ~= "RIGHT" then
            self:SetPropagateKeyboardInput(true)
            if key == "S" and IsControlKeyDown() and state.dirty then SaveMacro() end
            return
        end
        self:SetPropagateKeyboardInput(false)
        if rep.key == key then return end
        if rep.key then StopRepeat() end
        if comp.shown and ui.editBox then
            StartRepeat(key)
            ArrowAction(key)
        end
    end)
    f:SetScript("OnKeyUp", function(_, key)
        if rep.key == key then StopRepeat() end
    end)
    f:SetScript("OnUpdate", function(_, elapsed)
        RepeatTick(elapsed)
        local edit = ui.editBox
        if not edit then return end
        local down = IsMouseButtonDown("LeftButton")
        if down and not sel.down then
            if edit:IsMouseOver() then
                sel.drag, sel.moved, sel.active = true, false, false
                sel.startCur = edit:GetCursorPosition()
            end
        elseif sel.drag and not down then
            sel.drag = false
            sel.active = sel.moved
            sel.moved = false
            if sel.active then HidePopup() else Schedule() end
        end
        sel.down = down
    end)
    f:SetScript("OnShow", function() RefreshPanel() end)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText("MacroIDE: Forever")
    ui.title = title

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    ui.close = close

    -- Left: tree
    local left = CreateFrame("Frame", nil, f, "BackdropTemplate")
    left:SetBackdrop(PANEL_BACKDROP)
    left:SetBackdropColor(0, 0, 0, 0.55)
    ns.Theme.frame(left, "panel")
    left:SetPoint("TOPLEFT", 16, -44)
    left:SetPoint("BOTTOMLEFT", 16, 18)
    left:SetWidth(TREE_W + 34)

    local treeScroll = CreateFrame("ScrollFrame", nil, left, "UIPanelScrollFrameTemplate")
    treeScroll:SetPoint("TOPLEFT", 6, -6)
    treeScroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local child = CreateFrame("Frame", nil, treeScroll)
    child:SetSize(TREE_W, 1)
    treeScroll:SetScrollChild(child)
    ui.tree = { scroll = treeScroll, child = child }

    -- Right: editor
    local rp = BuildReference(f)

    local right = CreateFrame("Frame", nil, f)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 10, 0)
    right:SetPoint("BOTTOMRIGHT", rp, "BOTTOMLEFT", -10, 0)
    ui.right = right

    local nameLabel = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nameLabel:SetPoint("TOPLEFT", 4, -4)
    nameLabel:SetText("Name")

    local nameBox = CreateFrame("EditBox", nil, right, "InputBoxTemplate")
    nameBox:SetSize(140, 20)
    nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 12, 0)
    nameBox:SetAutoFocus(false)
    nameBox:SetMaxLetters(MAX_NAME)
    ns.Theme.edit(nameBox)
    nameBox:SetScript("OnTextChanged", MarkDirty)
    nameBox:SetScript("OnEscapePressed", nameBox.ClearFocus)
    nameBox:SetScript("OnEnterPressed", nameBox.ClearFocus)
    nameBox:SetScript("OnKeyDown", function(_, key)
        if key == "S" and (IsControlKeyDown() or (IsMetaKeyDown and IsMetaKeyDown())) and state.dirty then
            SaveMacro()
        end
    end)
    ui.nameBox = nameBox

    local delete = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    delete:SetSize(70, 22)
    delete:SetText("Delete")
    delete:SetPoint("TOPRIGHT", 0, 0)
    ns.Theme.button(delete)
    delete:SetScript("OnClick", function()
        if not state.selected then return end
        local name = GetMacroInfo(state.selected)
        StaticPopup_Show("MACROIDE_DELETE", name or "?", nil, state.selected)
    end)
    ui.delete = delete

    local save = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    save:SetSize(70, 22)
    save:SetText("Save")
    save:SetPoint("RIGHT", delete, "LEFT", -6, 0)
    ns.Theme.button(save)
    save:SetScript("OnClick", SaveMacro)
    ui.save = save

    local box = CreateFrame("Frame", nil, right, "BackdropTemplate")
    box:SetBackdrop(PANEL_BACKDROP)
    box:SetBackdropColor(0.04, 0.04, 0.06, 0.9)
    ns.Theme.frame(box, "editor")
    box:SetPoint("TOPLEFT", 0, -32)
    box:SetPoint("BOTTOMRIGHT", 0, 22)

    local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    ui.scroll = scroll

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextInsets(2, 2, 2, 2)
    edit:SetWidth(scroll:GetWidth() > 0 and scroll:GetWidth() or 480)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnSizeChanged", function(_, w) edit:SetWidth(w) end)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
    edit:SetScript("OnEscapePressed", function(self)
        if comp.shown then HidePopup() else self:ClearFocus() end
    end)
    edit:SetScript("OnKeyDown", function(_, key)
        if key == "S" and (IsControlKeyDown() or (IsMetaKeyDown and IsMetaKeyDown())) then
            if state.dirty then SaveMacro() end
            return
        end
        if key == "A" and (IsControlKeyDown() or (IsMetaKeyDown and IsMetaKeyDown())) then
            sel.active = true
            HidePopup()
        end
        if (key == "ENTER" or key == "NUMPADENTER") and comp.shown and comp.items[comp.sel]
            and not (IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()) then
            ns.AcceptCompletion(true)
            return
        end
        if not (IsControlKeyDown() or (IsMetaKeyDown and IsMetaKeyDown())) then return end
        if key == "Z" then
            DoUndo(IsShiftKeyDown())
        elseif key == "Y" then
            DoUndo(true)
        end
    end)
    edit:SetScript("OnTabPressed", function()
        if not comp.shown then return end
        if IsShiftKeyDown() then MoveSelection(1) else ns.AcceptCompletion() end
    end)
    edit:SetScript("OnEditFocusLost", function()
        if popup and popup:IsMouseOver() then return end
        HidePopup()
    end)
    edit:SetScript("OnTextChanged", OnEditChanged)
    edit:SetScript("OnCursorChanged", function(self, x, y, _, h)
        ui.cx, ui.cy, ui.ch = x, y, h
        local cur = self:GetCursorPosition()
        if sel.drag then
            if cur ~= sel.startCur then sel.moved = true end
        elseif cur ~= sel.lastCur and GetTime() - sel.textTime > 0.05 then
            -- the cursor really moved and it wasn't typing: Shift extends a selection, anything else drops it
            sel.active = IsShiftKeyDown() and true or false
        end
        sel.lastCur = cur
        Schedule()
        if ns.onCursor then ns.onCursor() end
        local sf = self:GetParent()
        local offset = sf:GetVerticalScroll()
        y = -y
        if y < offset then
            sf:SetVerticalScroll(y)
        else
            local bottom = y + h - sf:GetHeight() + 8
            if bottom > offset then sf:SetVerticalScroll(bottom) end
        end
    end)
    ui.editBox = edit

    local status = right:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("BOTTOMLEFT", 4, 4)
    ui.status = status

    local counter = right:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    counter:SetPoint("BOTTOMRIGHT", -4, 4)
    ui.counter = counter

    RefreshTree()
    UpdateUI()
    ns.Theme.apply()
    Fire(ns.onBuild)
end

----------------------------------------------------------------------
-- Events and slash commands
----------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("UPDATE_MACROS")
events:RegisterEvent("SPELLS_CHANGED")
pcall(events.RegisterEvent, events, "SPELL_TEXT_UPDATE")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        InitDB()
        Build()
    elseif event == "UPDATE_MACROS" then
        RefreshTree()
    elseif event == "SPELL_TEXT_UPDATE" then
        cache.spells = nil
    elseif event == "SPELLS_CHANGED" then
        cache.spells = nil
        if ui.frame and ui.frame:IsShown() then RefreshPanel() end
    elseif event == "BAG_UPDATE_DELAYED" then
        cache.items = nil
        if ui.frame and ui.frame:IsShown() then RefreshPanel() end
    else
        UpdateUI()
    end
end)

function ns.commands.ranks()
    cache.spells = nil
    local ranks = Sources.ranks()
    local names = {}
    for _, r in pairs(ranks) do names[#names + 1] = r end
    table.sort(names, function(x, y) return x.name < y.name end)
    if #names == 0 then
        Print("No ranked spells found. Open your spellbook, tick Show All Spell Ranks, then try /mide ranks again.")
        return
    end
    local lookup = false
    for i, r in ipairs(names) do
        if i > 30 then
            Print("...and " .. (#names - 30) .. " more.")
            break
        end
        local parts = {}
        for _, n in ipairs(r.list) do
            parts[#parts + 1] = n .. (r.from[n] == "lookup" and "*" or "")
            if r.from[n] == "lookup" then lookup = true end
        end
        Print(r.name .. ": " .. table.concat(parts, ", "))
    end
    if lookup then Print("* found by name lookup, not listed in your spellbook") end
end

ns.RefreshTree, ns.TrySelect, ns.Select, ns.UpdateUI, ns.MarkDirty = RefreshTree, TrySelect, Select, UpdateUI, MarkDirty
ns.Highlight, ns.Strip, ns.NewMacro, ns.DEFAULT_ICON, ns.MAX_BODY, ns.MAX_NAME = Highlight, Strip, NewMacro, DEFAULT_ICON, MAX_BODY, MAX_NAME
ns.MAX_CHARACTER, ns.Collapsed = MAX_CHARACTER, Collapsed
ns.RawToPlain, ns.PlainToRaw = RawToPlain, PlainToRaw
ns.CONDITIONALS, ns.TARGETS = CONDITIONALS, TARGETS
ns.IsPopupShown = function() return comp.shown end
do
    local list = {}
    for w in pairs(FALLBACK_SLASH) do list[#list + 1] = w end
    table.sort(list)
    ns.FALLBACK_SLASH = list
end

-- What the syntax checker (Lint.lua) needs to know about the game.
do
    local condSet = {}
    for _, c in ipairs(CONDITIONALS) do condSet[c] = true end
    ns.Lang = {
        conditionals = condSet, slash = Sources.slash, spells = Sources.spells, ranks = Sources.ranks,
        known = KnownSlash, luaCommands = LUA_COMMANDS, common = FALLBACK_SLASH,
    }
end

SLASH_MACROIDE1 = "/macroide"
SLASH_MACROIDE2 = "/mide"
SlashCmdList["MACROIDE"] = function(msg)
    if not ui.frame then return end
    local sub, arg = strtrim(msg or ""):lower():match("^(%S*)%s*(.-)$")
    if ns.commands[sub] then
        ns.commands[sub](arg)
        return
    end
    if strtrim(msg or ""):lower() == "plain" then
        MacroIDEDB.plain = not MacroIDEDB.plain
        Print("Syntax highlighting " .. (MacroIDEDB.plain and "off" or "on") .. ".")
        if state.selected then OnEditChanged(ui.editBox) end
        return
    end
    if strtrim(msg or ""):lower() == "complete" then
        MacroIDEDB.complete = (MacroIDEDB.complete == false)
        Print("Completion " .. (MacroIDEDB.complete == false and "off" or "on") .. ".")
        if MacroIDEDB.complete == false then HidePopup() end
        return
    end
    ui.frame:SetShown(not ui.frame:IsShown())
end
