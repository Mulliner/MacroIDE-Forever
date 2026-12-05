local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

local I = {}
ns.Icons = I

local COLS, ROWS, CELL = 10, 7, 34

local panel, tab = nil, "spells"
local lists = {}
local offset = 0   -- first visible row

local function Texture(icon)
    if type(icon) == "string" and not icon:find("[\\/]") and not tonumber(icon) then
        return "INTERFACE\\ICONS\\" .. icon
    end
    return icon
end

local function Add(list, seen, icon)
    if icon and not seen[icon] then
        seen[icon] = true
        list[#list + 1] = Texture(icon)
    end
end

local function BuildSpells()
    local list, seen = { ns.DEFAULT_ICON }, { [ns.DEFAULT_ICON] = true }
    pcall(function()
        local book, bank, T2 = C_SpellBook, Enum.SpellBookSpellBank.Player, Enum.SpellBookItemType
        for line = 1, book.GetNumSpellBookSkillLines() do
            local li = book.GetSpellBookSkillLineInfo(line)
            if li then
                for i = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
                    local info = book.GetSpellBookItemInfo(i, bank)
                    if info and not info.isPassive and (info.itemType == T2.Spell or info.itemType == T2.Flyout) then
                        local icon = info.iconID
                        if not icon and info.spellID then icon = C_Spell.GetSpellTexture(info.spellID) end
                        Add(list, seen, icon)
                    end
                end
            end
        end
    end)
    return list
end

local function BuildItems()
    local list, seen = { ns.DEFAULT_ICON }, { [ns.DEFAULT_ICON] = true }
    pcall(function()
        for slot = 1, 19 do Add(list, seen, GetInventoryItemTexture("player", slot)) end
        local maxBag = (NUM_BAG_SLOTS or 4) + (NUM_REAGENTBAG_SLOTS or 0)
        for bag = 0, maxBag do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info then Add(list, seen, info.iconFileID) end
            end
        end
    end)
    return list
end

local function BuildAll()
    local list, seen = { ns.DEFAULT_ICON }, { [ns.DEFAULT_ICON] = true }
    local found = false
    for _, name in ipairs({ "GetLooseMacroIcons", "GetLooseMacroItemIcons", "GetMacroIcons", "GetMacroItemIcons" }) do
        local fn = _G[name] or (C_Macro and C_Macro[name])
        if fn then
            local t = {}
            if pcall(fn, t) then
                for _, icon in ipairs(t) do Add(list, seen, icon); found = true end
            end
        end
    end
    I.allMissing = not found
    if not found then
        for _, icon in ipairs(BuildSpells()) do Add(list, seen, icon) end
        for _, icon in ipairs(BuildItems()) do Add(list, seen, icon) end
    end
    return list
end

local function Current()
    if not lists[tab] then
        lists[tab] = (tab == "spells" and BuildSpells()) or (tab == "items" and BuildItems()) or BuildAll()
    end
    return lists[tab]
end

local function ShowIcon()
    if not ui.iconBtn then return end
    local icon = state.icon
    if not icon and state.selected then
        local _, i = GetMacroInfo(state.selected)
        icon = i
    end
    ui.iconBtn.tex:SetTexture(Texture(icon or ns.DEFAULT_ICON))
end

local function Pick(icon)
    if InCombatLockdown() or not state.selected then return end
    state.icon = icon
    ShowIcon()
    ns.MarkDirty()
    ns.UpdateUI()
end

local function Render()
    if not panel or not panel:IsShown() then return end
    local list = Current()
    local totalRows = math.max(1, math.ceil(#list / COLS))
    offset = math.max(0, math.min(offset, totalRows - ROWS))
    for r = 1, ROWS do
        for c = 1, COLS do
            local cell = panel.cells[(r - 1) * COLS + c]
            local icon = list[(offset + r - 1) * COLS + c]
            if icon then
                cell.icon = icon
                cell.tex:SetTexture(icon)
                cell:Show()
            else
                cell.icon = nil
                cell:Hide()
            end
        end
    end
    panel.count:SetText(#list .. " icons")
    panel.page:SetText(math.min(offset + 1, totalRows) .. "-" .. math.min(offset + ROWS, totalRows) .. " / " .. totalRows)
    for key, b in pairs(panel.tabs) do b:SetEnabled(key ~= tab) end
    panel.note:SetText(tab == "all" and I.allMissing
        and "The game's full icon list isn't available here, so this shows your spell and item icons."
        or "Pick the ? icon so #showtooltip can change the icon for you.")
end

local function Build()
    if panel then return end
    panel = CreateFrame("Frame", "MacroIDEIconPanel", ui.frame, "BackdropTemplate")
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(70)
    panel:SetSize(COLS * CELL + 24, ROWS * CELL + 112)
    panel:SetPoint("TOPLEFT", ui.iconBtn, "BOTTOMLEFT", 0, -2)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    T.frame(panel, "popup")
    panel:Hide()

    panel.tabs = {}
    local names = { spells = "Spells", items = "Items", all = "All icons" }
    for i, key in ipairs({ "spells", "items", "all" }) do
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(84, 20)
        b:SetText(names[key])
        b:SetPoint("TOPLEFT", 10 + (i - 1) * 88, -10)
        T.button(b)
        b:SetScript("OnClick", function()
            tab, offset = key, 0
            Render()
        end)
        panel.tabs[key] = b
    end

    panel.cells = {}
    for r = 1, ROWS do
        for c = 1, COLS do
            local cell = CreateFrame("Button", nil, panel)
            cell:SetSize(CELL - 2, CELL - 2)
            cell:SetPoint("TOPLEFT", 12 + (c - 1) * CELL, -38 - (r - 1) * CELL)
            cell.tex = cell:CreateTexture(nil, "ARTWORK")
            cell.tex:SetAllPoints()
            cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
            cell:SetScript("OnClick", function(self)
                if self.icon then Pick(self.icon) end
                panel:Hide()
            end)
            cell:SetScript("OnEnter", function(self)
                if not self.icon then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(tostring(self.icon), 1, 1, 1)
                GameTooltip:Show()
            end)
            cell:SetScript("OnLeave", GameTooltip_Hide)
            panel.cells[(r - 1) * COLS + c] = cell
        end
    end

    local y = -(ROWS * CELL + 44)
    panel.count = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.count:SetPoint("TOPLEFT", 12, y)
    panel.page = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.page:SetPoint("TOPRIGHT", -64, y)

    local prev = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    prev:SetSize(24, 18)
    prev:SetText("<")
    prev:SetPoint("TOPRIGHT", -36, y + 3)
    T.button(prev)
    prev:SetScript("OnClick", function() offset = offset - ROWS Render() end)
    local nxt = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    nxt:SetSize(24, 18)
    nxt:SetText(">")
    nxt:SetPoint("TOPRIGHT", -10, y + 3)
    T.button(nxt)
    nxt:SetScript("OnClick", function() offset = offset + ROWS Render() end)

    panel.note = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.note:SetPoint("TOPLEFT", 12, y - 20)
    panel.note:SetPoint("RIGHT", panel, "RIGHT", -12, 0)
    panel.note:SetJustifyH("LEFT")

    local idLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    idLabel:SetPoint("BOTTOMLEFT", 12, 12)
    idLabel:SetText("Icon ID or name")
    local id = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    id:SetSize(150, 20)
    id:SetPoint("LEFT", idLabel, "RIGHT", 12, 0)
    id:SetAutoFocus(false)
    T.edit(id)
    id:SetScript("OnEscapePressed", id.ClearFocus)
    id:SetScript("OnEnterPressed", function(self)
        local text = strtrim(self:GetText())
        if text ~= "" then
            Pick(tonumber(text) or text)
            panel:Hide()
        end
        self:ClearFocus()
    end)
    panel.id = id

    panel:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * 2
        Render()
    end)
    panel:SetScript("OnShow", Render)
    panel:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not ui.iconBtn:IsMouseOver() then
            self:Hide()
        end
    end)
end

table.insert(ns.onBuild, function()
    local btn = CreateFrame("Button", nil, ui.right)
    btn:SetSize(22, 22)
    btn:SetPoint("LEFT", ui.nameBox, "RIGHT", 10, 0)
    btn.tex = btn:CreateTexture(nil, "ARTWORK")
    btn.tex:SetAllPoints()
    btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    btn:SetScript("OnClick", function()
        if InCombatLockdown() or not state.selected then return end
        Build()
        offset = 0
        panel:SetShown(not panel:IsShown())
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Change icon", 1, 1, 1)
        GameTooltip:AddLine("Pick an icon, then Save.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    ui.iconBtn = btn
    ShowIcon()
end)

table.insert(ns.onSelect, function(index)
    lists.items = nil     -- bags change; spells and the big list are kept
    lists.spells = nil
    if ui.iconBtn then
        ui.iconBtn:SetEnabled(index ~= nil)
        ui.iconBtn:SetAlpha(index and 1 or 0.35)
        ShowIcon()
    end
    if panel then panel:Hide() end
end)
