local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

local L = {}
ns.Library = L

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

local function Chars()
    MacroIDEDB = MacroIDEDB or {}
    MacroIDEDB.chars = MacroIDEDB.chars or {}
    return MacroIDEDB.chars
end

----------------------------------------------------------------------
-- Remember this character's macros so other characters can see them.
-- (The game only exposes the character you're logged in as.)
----------------------------------------------------------------------

local function Snapshot()
    if not MacroIDEDB then return end
    local _, numCharacter = GetNumMacros()
    local list = {}
    for i = ns.MAX_ACCOUNT + 1, ns.MAX_ACCOUNT + numCharacter do
        local name, icon, body = GetMacroInfo(i)
        if name then list[#list + 1] = { name = name, icon = icon, body = body or "" } end
    end
    local _, class = UnitClass("player")
    Chars()[CharKey()] = {
        name = UnitName("player"), realm = GetRealmName(), class = class,
        updated = time(), macros = list,
    }
end
L.snapshot = Snapshot

local ev = CreateFrame("Frame")
ev:RegisterEvent("UPDATE_MACROS")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LOGOUT")
local pending = false
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        Snapshot()
        return
    end
    if pending then return end
    pending = true
    C_Timer.After(2, function()
        pending = false
        Snapshot()
        if ui.frame and ui.frame:IsShown() then ns.RefreshTree() end
    end)
end)

----------------------------------------------------------------------
-- Library data and the extra sections of the folder tree
----------------------------------------------------------------------

local CLASS_NAMES = {
    GENERAL = "General", DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", PALADIN = "Paladin",
    PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior",
}
local CLASS_ORDER = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

local function Colored(name, class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and c.colorStr then return "|c" .. c.colorStr .. name .. "|r" end
    if c and c.r then return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, name) end
    return name
end

local ABOUT = {
    name = "About", title = "About this library", cat = "", body = "",
    desc = "These macros are written for MacroIDE: Forever using standard techniques from the macro "
        .. "community: mouseover and focus casting, modifier choices, form and stance handling, "
        .. "cast sequences and rank selection. Good places to read more are the Icy Veins and Wowhead "
        .. "Classic macro guides, the Warcraft Wiki macro reference and WoW Forever community guides.\n\n"
        .. "Spell names were checked against the Wowhead Forever spell lists (Dec 2026), and macros that need a talent say so. Spell names are the Classic names. If your client names something differently, or a macro "
        .. "does nothing, replace the name and check /mide ranks. Not every macro has been tested in "
        .. "Forever, so please report any that misbehave.",
}

local function Entries()
    if L.entries then return L.entries end
    local out = {}
    for i, e in ipairs(ns.LibraryData or {}) do
        out[#out + 1] = {
            id = "l:" .. i, class = e.class, cat = e.cat, label = e.title,
            macro = { name = e.short or e.title:sub(1, ns.MAX_NAME), title = e.title, desc = e.desc,
                body = e.body, cat = e.cat, class = e.class },
            hay = (CLASS_NAMES[e.class] .. " " .. e.cat .. " " .. e.title .. " " .. e.desc .. " " .. e.body):lower(),
        }
    end
    L.entries = out
    return out
end

function ns.extraList(list, collapsed)
    local filter = ns.filterText or ""
    local filtering = filter ~= ""
    local function isCol(key, default)
        if filtering then return false end
        local v = collapsed[key]
        if v == nil then return default end
        return v and true or false
    end
    local function hit(text) return not filtering or text:lower():find(filter, 1, true) ~= nil end

    -- Other characters
    local me = CharKey()
    local keys = {}
    for k, c in pairs(Chars()) do if k ~= me and c.macros then keys[#keys + 1] = k end end
    table.sort(keys)
    local charBlocks, charTotal = {}, 0
    for _, k in ipairs(keys) do
        local c, found = Chars()[k], {}
        for i, m in ipairs(c.macros) do
            if hit((m.name or "") .. " " .. (m.body or "")) then found[#found + 1] = { i, m } end
        end
        if #found > 0 or not filtering then
            charBlocks[#charBlocks + 1] = { key = k, info = c, found = found }
            charTotal = charTotal + #found
        end
    end
    if not filtering or charTotal > 0 then
        local top = isCol("chars", true)
        list[#list + 1] = { type = "header", key = "chars", label = "Other characters",
            countText = filtering and (charTotal .. " found") or tostring(#keys), noPlus = true, collapsed = top }
        if not top then
            for _, blk in ipairs(charBlocks) do
                local key = "char:" .. blk.key
                local col = isCol(key, true)
                list[#list + 1] = { type = "header", key = key, label = "   " .. Colored(blk.info.name or blk.key, blk.info.class),
                    countText = tostring(#blk.found), noPlus = true, collapsed = col }
                if not col then
                    for _, f in ipairs(blk.found) do
                        local m = f[2]
                        list[#list + 1] = { type = "ref", id = "c:" .. blk.key .. ":" .. f[1], label = m.name, icon = m.icon,
                            src = "char", charKey = blk.key, charInfo = blk.info, macro = m }
                    end
                end
            end
        end
    end

    -- Library
    local _, myClass = UnitClass("player")
    local byClass, total = {}, 0
    for _, e in ipairs(Entries()) do
        if not filtering or e.hay:find(filter, 1, true) then
            byClass[e.class] = byClass[e.class] or {}
            table.insert(byClass[e.class], e)
            total = total + 1
        end
    end
    if filtering and total == 0 then return end
    local top = isCol("lib", true)
    list[#list + 1] = { type = "header", key = "lib", label = "Library",
        countText = filtering and (total .. " found") or tostring(#Entries()), noPlus = true, collapsed = top }
    if top then return end
    local order = {}
    if myClass and byClass[myClass] then order[#order + 1] = myClass end
    if byClass.GENERAL then order[#order + 1] = "GENERAL" end
    for _, c in ipairs(CLASS_ORDER) do
        if c ~= myClass and byClass[c] then order[#order + 1] = c end
    end
    for _, class in ipairs(order) do
        local group = byClass[class]
        local key = "lib:" .. class
        local col = isCol(key, class ~= myClass)
        local label = "   " .. (class == "GENERAL" and CLASS_NAMES[class] or Colored(CLASS_NAMES[class], class))
            .. (class == myClass and " |cff999999(yours)|r" or "")
        list[#list + 1] = { type = "header", key = key, label = label, countText = tostring(#group), noPlus = true, collapsed = col }
        if not col then
            local cats, seen = {}, {}
            for _, e in ipairs(group) do
                if not seen[e.cat] then seen[e.cat] = true; cats[#cats + 1] = e.cat end
            end
            for _, cat in ipairs(cats) do
                local ckey = key .. ":" .. cat
                local ccol = isCol(ckey, false)
                local n = 0
                for _, e in ipairs(group) do if e.cat == cat then n = n + 1 end end
                list[#list + 1] = { type = "header", key = ckey, label = "      " .. cat, countText = tostring(n),
                    noPlus = true, collapsed = ccol }
                if not ccol then
                    for _, e in ipairs(group) do
                        if e.cat == cat then
                            list[#list + 1] = { type = "ref", id = e.id, label = e.label, icon = ns.DEFAULT_ICON,
                                src = "library", macro = e.macro }
                        end
                    end
                end
            end
        end
    end
    if not filtering then
        list[#list + 1] = { type = "ref", id = "l:about", label = "About this library", icon = 134400, src = "about", macro = ABOUT }
    end
end

----------------------------------------------------------------------
-- Read-only preview with "Add" buttons
----------------------------------------------------------------------

local pv

local function Add(perChar)
    local item = pv and pv.item
    if not item then return end
    local m = item.macro
    local index, why = ns.AddMacro(m.name, m.icon or ns.DEFAULT_ICON, m.body, perChar)
    if not index then
        if why == "combat" then ns.Print("You can't change macros in combat.")
        elseif why == "full" then ns.Print((perChar and "Character" or "Account") .. " macro slots are full.")
        else ns.Print("The game refused to create that macro.") end
        return
    end
    ns.Collapsed()[perChar and "character" or "account"] = false
    pv:Hide()
    state.refId = nil
    ns.RefreshTree()
    ns.TrySelect(index)
end

local function Build()
    if pv then return end
    pv = CreateFrame("Frame", nil, ui.right, "BackdropTemplate")
    pv:SetAllPoints(ui.right)
    pv:SetFrameLevel(ui.right:GetFrameLevel() + 20)
    pv:EnableMouse(true)
    T.frame(pv, "editor")
    pv:Hide()
    pv.bg = pv:CreateTexture(nil, "BACKGROUND")
    pv.bg:SetAllPoints()
    pv.bg:SetColorTexture(0.05, 0.05, 0.07, 1)

    pv.icon = pv:CreateTexture(nil, "ARTWORK")
    pv.icon:SetSize(36, 36)
    pv.icon:SetPoint("TOPLEFT", 10, -10)
    pv.title = pv:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    pv.title:SetPoint("TOPLEFT", pv.icon, "TOPRIGHT", 10, -2)
    pv.sub = pv:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pv.sub:SetPoint("TOPLEFT", pv.title, "BOTTOMLEFT", 0, -4)
    pv.desc = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pv.desc:SetPoint("TOPLEFT", pv.icon, "BOTTOMLEFT", 0, -10)
    pv.desc:SetPoint("RIGHT", pv, "RIGHT", -10, 0)
    pv.desc:SetJustifyH("LEFT")
    pv.desc:SetWordWrap(true)

    pv.body = pv:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    pv.body:SetJustifyH("LEFT")
    pv.body:SetJustifyV("TOP")
    pv.body:SetWordWrap(true)

    local acct = CreateFrame("Button", nil, pv, "UIPanelButtonTemplate")
    acct:SetSize(170, 24)
    acct:SetText("Add to account macros")
    acct:SetPoint("BOTTOMLEFT", 10, 10)
    T.button(acct)
    acct:SetScript("OnClick", function() Add(false) end)
    pv.acct = acct

    local char = CreateFrame("Button", nil, pv, "UIPanelButtonTemplate")
    char:SetSize(170, 24)
    char:SetText("Add to this character")
    char:SetPoint("LEFT", acct, "RIGHT", 8, 0)
    T.button(char)
    char:SetScript("OnClick", function() Add(true) end)
    pv.char = char

    local back = CreateFrame("Button", nil, pv, "UIPanelButtonTemplate")
    back:SetSize(80, 24)
    back:SetText("Close")
    back:SetPoint("BOTTOMRIGHT", -10, 10)
    T.button(back)
    back:SetScript("OnClick", function()
        pv:Hide()
        state.refId = nil
        ns.RefreshTree()
    end)

    pv.body:SetPoint("TOPLEFT", pv.desc, "BOTTOMLEFT", 6, -26)
    pv.body:SetPoint("RIGHT", pv, "RIGHT", -16, 0)
    pv.bodyLabel = pv:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    pv.bodyLabel:SetPoint("BOTTOMLEFT", pv.body, "TOPLEFT", -6, 6)
    pv.bodyLabel:SetText("Macro text")
    pv.hint = pv:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pv.hint:SetPoint("BOTTOMLEFT", acct, "TOPLEFT", 0, 8)
    pv.hint:SetPoint("RIGHT", pv, "RIGHT", -10, 0)
    pv.hint:SetJustifyH("LEFT")
end

function ns.onRef(item)
    Build()
    pv.item = item
    state.refId = item.id
    local m = item.macro
    local nm = strtrim(m.title or m.name or "")
    pv.icon:SetTexture(item.icon or ns.DEFAULT_ICON)
    pv.title:SetText(nm == "" and "(blank name)" or nm)
    local about = item.src == "about"
    pv.acct:SetShown(not about)
    pv.char:SetShown(not about)
    pv.bodyLabel:SetShown(not about)
    if item.src == "char" then
        local c = item.charInfo or {}
        pv.sub:SetText("From " .. (c.name or "?") .. (c.realm and (" - " .. c.realm) or "")
            .. (c.updated and ("   saved " .. date("%b %d", c.updated)) or ""))
        pv.desc:SetText("")
        pv.hint:SetText("This is a saved copy of that character's macro. Add it here to use or edit it.")
    elseif about then
        pv.sub:SetText("Library")
        pv.desc:SetText(m.desc or "")
        pv.hint:SetText("")
    else
        pv.sub:SetText("Library - " .. (CLASS_NAMES[m.class] or "") .. " - " .. (m.cat or ""))
        pv.desc:SetText(m.desc or "")
        pv.hint:SetText("Replace words like SPELL or ITEM NAME with your own, then Save. Macro name: " .. (m.name or ""))
    end
    pv.body:SetText(ns.Highlight(m.body or ""))
    pv:Show()
    ns.RefreshTree()
end

table.insert(ns.onSelect, function()
    if pv then pv:Hide() end
end)

ns.commands["forget"] = function(arg)
    arg = strtrim(arg or ""):lower()
    if arg == "" then
        ns.Print("Usage: /mide forget Name-Realm  (removes a saved other-character list)")
        return
    end
    for k in pairs(Chars()) do
        if k:lower() == arg or k:lower():find("^" .. arg:gsub("%p", "%%%0")) then
            Chars()[k] = nil
            ns.Print("Forgot " .. k .. ".")
            ns.RefreshTree()
            return
        end
    end
    ns.Print("No saved character matches \"" .. arg .. "\".")
end


----------------------------------------------------------------------
-- Duplicate, and moving / copying between account and character lists
----------------------------------------------------------------------

local function IsCharacter(index) return index > ns.MAX_ACCOUNT end

-- Makes a copy of a saved macro in the account or character list. Returns the new index.
local function CopyMacro(index, toCharacter)
    local name, icon, body = GetMacroInfo(index)
    if not name then return nil end
    local new, why = ns.AddMacro(name, icon or ns.DEFAULT_ICON, body or "", toCharacter)
    if not new then
        if why == "combat" then ns.Print("You can't change macros in combat.")
        elseif why == "full" then ns.Print((toCharacter and "Character" or "Account") .. " macro slots are full.")
        else ns.Print("The game refused to create that macro.") end
    end
    return new
end

function L.duplicate()
    local index = state.selected
    if not index then return end
    if InCombatLockdown() then ns.Print("You can't change macros in combat.") return end
    local new = CopyMacro(index, IsCharacter(index))
    if new then
        ns.Collapsed()[IsCharacter(index) and "character" or "account"] = false
        ns.RefreshTree()
        ns.TrySelect(new)
    end
end

local function DoMove(index, toCharacter)
    if InCombatLockdown() then ns.Print("You can't change macros in combat.") return end
    local name = GetMacroInfo(index)
    if not name then return end
    local new = CopyMacro(index, toCharacter)
    if not new then return end
    local wasSelected = state.selected == index
    local sel = state.selected
    DeleteMacro(index)
    -- deleting shifts the later macros in the same list down by one
    if sel and not wasSelected and IsCharacter(sel) == IsCharacter(index) and sel > index then
        state.selected = sel - 1
    end
    ns.Collapsed()[toCharacter and "character" or "account"] = false
    if wasSelected then
        ns.Select(new)
    else
        ns.RefreshTree()
    end
    ns.Print("Moved \"" .. strtrim(name) .. "\" to " .. (toCharacter and "Character specific" or "Account macros") .. ".")
end

StaticPopupDialogs["MACROIDE_MOVE"] = {
    text = "Move \"%s\" to the other list?\n\nIt is recreated there, so its action bar button will be cleared. Hold Ctrl while dropping to copy instead.",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data) DoMove(data.index, data.toCharacter) end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- Called when a dragged macro is released. Dropping on an action bar is handled by the game;
-- dropping on a row or header of the other section moves (or, with Ctrl, copies) it.
function ns.onDragStop(item)
    local target
    for _, row in ipairs(ns.rows) do
        if row:IsShown() and row.item and row:IsMouseOver() then target = row.item break end
    end
    if not target then return end
    ClearCursor()
    local toCharacter
    if target.type == "header" then
        if target.key == "character" then toCharacter = true
        elseif target.key == "account" then toCharacter = false
        else return end
    elseif target.type == "macro" then
        toCharacter = IsCharacter(target.index)
    else
        return
    end
    if toCharacter == IsCharacter(item.index) then return end
    if InCombatLockdown() then ns.Print("You can't change macros in combat.") return end
    if IsControlKeyDown() then
        local new = CopyMacro(item.index, toCharacter)
        if new then
            ns.Collapsed()[toCharacter and "character" or "account"] = false
            ns.RefreshTree()
        end
    else
        local name = GetMacroInfo(item.index)
        StaticPopup_Show("MACROIDE_MOVE", strtrim(name or "?"), nil, { index = item.index, toCharacter = toCharacter })
    end
end

table.insert(ns.onBuild, function()
    for _, b in ipairs({ ui.delete, ui.save, ui.history }) do b:SetWidth(62) end
    local dup = CreateFrame("Button", nil, ui.right, "UIPanelButtonTemplate")
    dup:SetSize(76, 22)
    dup:SetText("Duplicate")
    dup:SetPoint("RIGHT", ui.history, "LEFT", -6, 0)
    T.button(dup)
    dup:SetScript("OnClick", L.duplicate)
    dup:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Duplicate", 1, 1, 1)
        GameTooltip:AddLine("Makes a copy of the saved macro in the same list.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    dup:SetScript("OnLeave", GameTooltip_Hide)
    ui.duplicate = dup
end)

table.insert(ns.onSelect, function(index)
    if ui.duplicate then ui.duplicate:SetEnabled(index ~= nil and not InCombatLockdown()) end
end)


----------------------------------------------------------------------
-- Search box above the folder tree
----------------------------------------------------------------------

table.insert(ns.onBuild, function()
    local left = ui.tree.scroll:GetParent()
    ui.tree.scroll:ClearAllPoints()
    ui.tree.scroll:SetPoint("TOPLEFT", 6, -34)
    ui.tree.scroll:SetPoint("BOTTOMRIGHT", -26, 34)

    local box = CreateFrame("EditBox", nil, left, "InputBoxTemplate")
    box:SetHeight(20)
    box:SetPoint("TOPLEFT", 14, -8)
    box:SetPoint("TOPRIGHT", -30, -8)
    box:SetAutoFocus(false)
    box:SetMaxLetters(40)
    T.edit(box)

    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", 2, 0)
    hint:SetText("Search macros and library...")

    local clear = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    clear:SetSize(18, 18)
    clear:SetText("x")
    clear:SetPoint("LEFT", box, "RIGHT", 4, 0)
    T.button(clear)
    clear:Hide()

    local function Apply()
        local text = box:GetText() or ""
        ns.filterText = strtrim(text):lower()
        hint:SetShown(text == "")
        clear:SetShown(text ~= "")
        ui.tree.scroll:SetVerticalScroll(0)
        ns.RefreshTree()
    end
    box:SetScript("OnTextChanged", Apply)
    box:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then self:SetText("") end
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    clear:SetScript("OnClick", function()
        box:SetText("")
        box:ClearFocus()
    end)
    ui.search = box
end)

ns.commands["library"] = function() ui.frame:Show() if ui.search then ui.search:SetFocus() end end
