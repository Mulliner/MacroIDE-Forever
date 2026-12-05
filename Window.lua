local ADDON_NAME, ns = ...
local ui, T = ns.ui, ns.Theme

local MIN_W, MIN_H = 1000, 380

local function SaveGeometry()
    local f = ui.frame
    local w, h = f:GetSize()
    local point, _, relPoint, x, y = f:GetPoint(1)
    if point then
        MacroIDEDB.geometry = { w = w, h = h, point = point, relPoint = relPoint, x = x, y = y }
    end
end

local function ApplyScale(v)
    v = math.max(0.7, math.min(1.5, math.floor(v * 20 + 0.5) / 20))
    MacroIDEDB.scale = v
    ui.frame:SetScale(v)
    if ui.scaleLabel then ui.scaleLabel:SetText(math.floor(v * 100 + 0.5) .. "%") end
end

local function Restore()
    local f, g = ui.frame, MacroIDEDB.geometry
    if g and g.w and g.point then
        f:SetSize(math.max(MIN_W, g.w), math.max(MIN_H, g.h))
        f:ClearAllPoints()
        f:SetPoint(g.point, UIParent, g.relPoint or g.point, g.x or 0, g.y or 0)
    end
    ApplyScale(MacroIDEDB.scale or 1)
end

local function BuildGrip(f)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(MIN_W, MIN_H, 2400, 1400)
    elseif f.SetMinResize then
        f:SetMinResize(MIN_W, MIN_H)
    end
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel(f:GetFrameLevel() + 20)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        SaveGeometry()
    end)
    f:HookScript("OnDragStop", SaveGeometry)
end

local function SmallButton(parent, text, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 20)
    b:SetText(text)
    T.button(b)
    return b
end

local function BuildControls(f)
    local plus = SmallButton(f, "+", 22)
    plus:SetPoint("RIGHT", ui.close, "LEFT", -4, 0)
    local label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("RIGHT", plus, "LEFT", -4, 0)
    label:SetWidth(36)
    label:SetJustifyH("CENTER")
    ui.scaleLabel = label
    local minus = SmallButton(f, "-", 22)
    minus:SetPoint("RIGHT", label, "LEFT", -4, 0)
    plus:SetScript("OnClick", function() ApplyScale((MacroIDEDB.scale or 1) + 0.05) end)
    minus:SetScript("OnClick", function() ApplyScale((MacroIDEDB.scale or 1) - 0.05) end)
    plus:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Window scale")
        GameTooltip:Show()
    end)
    plus:SetScript("OnLeave", GameTooltip_Hide)
    label:SetText(math.floor((MacroIDEDB.scale or 1) * 100 + 0.5) .. "%")

    -- Theme drop-down
    local btn = SmallButton(f, "", 150)
    btn:SetPoint("RIGHT", minus, "LEFT", -12, 0)
    ui.themeButton = btn
    local function Label() btn:SetText("Theme: " .. T.defs[MacroIDEDB.theme or "default"].label) end
    Label()
    table.insert(T.onChange, Label)

    local menu = CreateFrame("Frame", nil, f, "BackdropTemplate")
    menu:SetFrameStrata("DIALOG")
    menu:SetFrameLevel(60)
    menu:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 0, -2)
    menu:SetSize(150, #T.list * 22 + 8)
    menu:EnableMouse(true)
    T.frame(menu, "popup")
    menu:Hide()
    local rows = {}
    for i, key in ipairs(T.list) do
        local row = CreateFrame("Button", nil, menu)
        row:SetSize(142, 22)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 22)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 8, 0)
        row.key = key
        row:SetScript("OnClick", function()
            T.set(key)
            menu:Hide()
        end)
        rows[i] = row
    end
    local function Refresh()
        for _, row in ipairs(rows) do
            local name = T.defs[row.key].label
            if row.key == (MacroIDEDB.theme or "default") then name = "|cffffd100" .. name .. "|r" end
            row.text:SetText(name)
        end
    end
    menu:SetScript("OnShow", Refresh)
    menu:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() and not btn:IsMouseOver() then
            self:Hide()
        end
    end)
    btn:SetScript("OnClick", function() menu:SetShown(not menu:IsShown()) end)
end

table.insert(ns.onBuild, function()
    local f = ui.frame
    Restore()
    BuildGrip(f)
    BuildControls(f)
end)

ns.commands.reset = function()
    MacroIDEDB.geometry = nil
    ui.frame:SetSize(1040, 500)
    ui.frame:ClearAllPoints()
    ui.frame:SetPoint("CENTER")
    ApplyScale(1)
    ns.Print("Window size, position and scale reset.")
end


----------------------------------------------------------------------
-- Open MacroIDE instead of the game's macro window
-- (Game Menu > Macros and /macro). Hold Shift while clicking to get the original.
----------------------------------------------------------------------

local function TakeOver()
    if MacroIDEDB and MacroIDEDB.takeover == false then return end
    if IsShiftKeyDown() then return end
    if not ns.ui.frame then return end
    C_Timer.After(0, function()
        if MacroFrame and MacroFrame:IsShown() then HideUIPanel(MacroFrame) end
        ns.ui.frame:Show()
    end)
end

local hooked = false
local function HookMacroFrame()
    if hooked then return end
    if hooksecurefunc and type(_G.ShowMacroFrame) == "function" then
        hooksecurefunc("ShowMacroFrame", TakeOver)
        hooked = true
    end
    if MacroFrame and MacroFrame.HookScript and not MacroFrame.macroIDEHooked then
        MacroFrame.macroIDEHooked = true
        MacroFrame:HookScript("OnShow", TakeOver)
    end
end

table.insert(ns.onBuild, HookMacroFrame)

local hookEvents = CreateFrame("Frame")
hookEvents:RegisterEvent("ADDON_LOADED")
hookEvents:SetScript("OnEvent", function(_, _, name)
    if name == "Blizzard_MacroUI" then HookMacroFrame() end
end)

ns.commands["blizzard"] = function()
    MacroIDEDB.takeover = (MacroIDEDB.takeover == false)
    ns.Print(MacroIDEDB.takeover == false
        and "The game's Macros button now opens the default macro window."
        or "The game's Macros button now opens MacroIDE (hold Shift to get the default window).")
end
