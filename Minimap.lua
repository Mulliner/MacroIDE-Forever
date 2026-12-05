local ADDON_NAME, ns = ...

local button
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

local function Place()
    local angle = MacroIDEDB.minimap.angle or 3.8
    local cx, cy = math.cos(angle), math.sin(angle)
    local half = Minimap:GetWidth() / 2 + 10
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    local x, y
    if shape == "ROUND" then
        x, y = cx * half, cy * half
    else
        local m = math.max(math.abs(cx), math.abs(cy))
        x, y = cx / m * half, cy / m * half
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function Dragging()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    MacroIDEDB.minimap.angle = atan2(cy / s - my, cx / s - mx)
    Place()
end

local function Create()
    if button then return end
    button = CreateFrame("Button", "MacroIDEMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetPoint("TOPLEFT", 7, -6)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", function() ns.Toggle() end)
    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", Dragging)
        GameTooltip:Hide()
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("MacroIDE: Forever")
        GameTooltip:AddLine("Click to open or close", 1, 1, 1)
        GameTooltip:AddLine("Drag to move this button", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    Place()
end

table.insert(ns.onBuild, function()
    if not MacroIDEDB.minimap.hide then Create() end
end)

ns.commands.minimap = function()
    local m = MacroIDEDB.minimap
    m.hide = not m.hide
    if m.hide then
        if button then button:Hide() end
    else
        Create()
        button:Show()
    end
    ns.Print("Minimap button " .. (m.hide and "hidden" or "shown") .. ".")
end
