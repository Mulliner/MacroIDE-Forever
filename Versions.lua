local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

local V = {}
ns.Versions = V

local VERSION_MAX, CHAIN_MAX, ROWS, ROW_H = 30, 250, 10, 22

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

local function Same(c, scope, ck)
    return c.scope == scope and (scope == "account" or c.char == ck)
end

function V.record(c, name, body, tag)
    if not c then return end
    local last = c.versions[#c.versions]
    if last and last.name == name and last.body == body then return end
    c.versions[#c.versions + 1] = { t = time(), name = name, body = body, tag = tag }
    while #c.versions > VERSION_MAX do table.remove(c.versions, 1) end
    c.name, c.last = name, time()
end

-- Macros have no stable id, so a history is matched to a macro by what it
-- currently holds (name and text), then by name. Blank names never match by name.
function V.find(index, name, body)
    local scope, ck = index > ns.MAX_ACCOUNT and "char" or "account", CharKey()
    local list = MacroIDEDB.versions
    for _, c in ipairs(list) do
        if Same(c, scope, ck) then
            local last = c.versions[#c.versions]
            if last and last.name == name and last.body == body then return c end
        end
    end
    if strtrim(name or "") ~= "" then
        for i = #list, 1, -1 do
            local c = list[i]
            if Same(c, scope, ck) and c.name == name then
                V.record(c, name, body, "Changed outside MacroIDE")
                return c
            end
        end
    end
    local c = {
        scope = scope, char = scope == "char" and ck or nil, name = name, last = time(),
        versions = { { t = time(), name = name, body = body, tag = "Original" } },
    }
    list[#list + 1] = c
    if #list > CHAIN_MAX then
        local oldest = 1
        for i = 2, #list - 1 do
            if (list[i].last or 0) < (list[oldest].last or 0) then oldest = i end
        end
        table.remove(list, oldest)
    end
    return c
end

----------------------------------------------------------------------
-- Panel
----------------------------------------------------------------------

local panel, offset = nil, 0

local function Escape(s) return (s:gsub("|", "||")) end

local function Render()
    if not panel or not panel:IsShown() then return end
    local list = V.chain and V.chain.versions or {}
    local total = #list
    offset = math.max(0, math.min(offset, total - ROWS))
    panel.title:SetText(total == 0 and "No saved versions" or ("Saved versions (" .. total .. ")"))
    panel.empty:SetShown(total <= 1)
    for i = 1, ROWS do
        local row = panel.rows[i]
        local v = list[total - offset - i + 1]
        if v then
            row.v = v
            local current = v.body == state.baseBody and v.name == state.baseName
            row.time:SetText(date("%b %d  %H:%M", v.t or 0))
            row.info:SetText((current and "|cff55ff55current|r  " or "") .. (v.tag and ("|cff999999" .. v.tag .. "|r  ") or "")
                .. "|cff999999" .. #v.body .. " chars|r")
            row:Show()
        else
            row.v = nil
            row:Hide()
        end
    end
end

local function BuildPanel()
    if panel then return end
    panel = CreateFrame("Frame", "MacroIDEHistoryPanel", ui.frame, "BackdropTemplate")
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(60)
    panel:SetSize(340, ROWS * ROW_H + 56)
    panel:SetPoint("TOPRIGHT", ui.history, "BOTTOMRIGHT", 0, -2)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    T.frame(panel, "popup")
    panel:Hide()

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 10, -10)
    panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hint:SetPoint("BOTTOMLEFT", 10, 8)
    panel.hint:SetText("Click a version to load it, then press Save to keep it.")
    panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.empty:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 0, -ROWS * ROW_H + 4)
    panel.empty:SetText("Each time you press Save, the new version is kept here.")
    panel.empty:SetWordWrap(true)
    panel.empty:SetWidth(300)

    panel.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(320, ROW_H)
        row:SetPoint("TOPLEFT", 10, -28 - (i - 1) * ROW_H)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.time = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.time:SetPoint("LEFT", 4, 0)
        row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.info:SetPoint("RIGHT", -4, 0)
        row.info:SetJustifyH("RIGHT")
        row:SetScript("OnClick", function(self)
            if not self.v then return end
            if InCombatLockdown() then
                ns.Print("You can't edit macros in combat.")
                return
            end
            ns.LoadText(self.v.name, self.v.body)
            panel:Hide()
        end)
        row:SetScript("OnEnter", function(self)
            if not self.v then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            local nm = strtrim(self.v.name or "")
            GameTooltip:AddLine(nm == "" and "(blank name)" or Escape(nm))
            GameTooltip:AddLine(Escape(self.v.body), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", GameTooltip_Hide)
        panel.rows[i] = row
    end

    panel:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        Render()
    end)
    panel:SetScript("OnShow", Render)
    panel:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not ui.history:IsMouseOver() then
            self:Hide()
        end
    end)
end

function V.refresh()
    if ui.history then ui.history:SetEnabled(state.selected ~= nil and V.chain ~= nil) end
    if panel and panel:IsShown() then
        if not V.chain then panel:Hide() else Render() end
    end
end

table.insert(ns.onBuild, function()
    local btn = CreateFrame("Button", nil, ui.right, "UIPanelButtonTemplate")
    btn:SetSize(70, 22)
    btn:SetText("History")
    btn:SetPoint("RIGHT", ui.save, "LEFT", -6, 0)
    T.button(btn)
    btn:SetScript("OnClick", function()
        BuildPanel()
        offset = 0
        panel:SetShown(not panel:IsShown())
    end)
    ui.history = btn
    V.refresh()
end)

table.insert(ns.onSelect, function(index, name, body, keep)
    if not index then
        V.chain = nil
    elseif not (keep and V.chain) then
        V.chain = V.find(index, name, body)
    end
    V.refresh()
end)

table.insert(ns.onSave, function(index, name, body)
    if V.chain then V.record(V.chain, name, body) end
end)
