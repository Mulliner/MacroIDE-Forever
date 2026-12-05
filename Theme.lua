local ADDON_NAME, ns = ...
local T = ns.Theme

local FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
local DIALOG = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
}
local PANEL = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local DEFAULT_COLORS = {
    panel = { 0, 0, 0, 0.55 },
    editor = { 0.04, 0.04, 0.06, 0.9 },
    popup = { 0.05, 0.05, 0.08, 0.98 },
}

T.list = { "default", "glass", "flat" }
T.defs = {
    default = { label = "Default" },
    glass = {
        label = "Glass", modern = true, sheen = true,
        frame = { 0.055, 0.062, 0.08, 0.985 }, panel = { 0.085, 0.095, 0.12, 1 },
        editor = { 0.035, 0.04, 0.055, 1 }, popup = { 0.07, 0.08, 0.10, 1 },
        border = { 0.24, 0.29, 0.38, 1 }, button = { 0.12, 0.14, 0.19, 1 },
        hover = { 0.17, 0.23, 0.32, 1 }, accent = { 0.36, 0.62, 1.0 },
    },
    flat = {
        label = "Flat (class color)", modern = true,
        frame = { 0.10, 0.10, 0.10, 1 }, panel = { 0.07, 0.07, 0.07, 1 },
        editor = { 0.045, 0.045, 0.045, 1 }, popup = { 0.07, 0.07, 0.07, 1 },
        border = { 0, 0, 0, 1 }, button = { 0.16, 0.16, 0.16, 1 },
        hover = { 0.23, 0.23, 0.23, 1 }, accent = "class",
    },
}
T.onChange = {}

local reg = { frames = {}, buttons = {}, edits = {} }

local function Current()
    local key = MacroIDEDB and MacroIDEDB.theme or "default"
    return T.defs[key] or T.defs.default
end

local function Accent(th)
    if th.accent == "class" then
        local _, cls = UnitClass("player")
        local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
        if c then return c.r, c.g, c.b end
        return 0.3, 0.8, 0.5
    end
    if th.accent then return th.accent[1], th.accent[2], th.accent[3] end
    return 1, 0.82, 0
end

local function StyleFrame(f, role)
    local th = Current()
    if not th.modern then
        if role == "frame" then
            f:SetBackdrop(DIALOG)
            f:SetBackdropColor(1, 1, 1, 1)
        else
            f:SetBackdrop(PANEL)
            local c = DEFAULT_COLORS[role] or DEFAULT_COLORS.panel
            f:SetBackdropColor(c[1], c[2], c[3], c[4])
        end
        f:SetBackdropBorderColor(1, 1, 1, 1)
        if f.sheen then f.sheen:Hide() end
        return
    end
    f:SetBackdrop(FLAT)
    local c, b = th[role] or th.panel, th.border
    f:SetBackdropColor(c[1], c[2], c[3], c[4])
    f:SetBackdropBorderColor(b[1], b[2], b[3], b[4])
    if role == "frame" then
        if th.sheen then
            if not f.sheen then
                f.sheen = f:CreateTexture(nil, "BACKGROUND", nil, 1)
                f.sheen:SetPoint("TOPLEFT", 1, -1)
                f.sheen:SetPoint("TOPRIGHT", -1, -1)
                f.sheen:SetHeight(90)
                pcall(function()
                    f.sheen:SetColorTexture(1, 1, 1, 1)
                    f.sheen:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.06))
                end)
            end
            f.sheen:Show()
        elseif f.sheen then
            f.sheen:Hide()
        end
    end
end

local function HideTextures(w, hide)
    for _, r in ipairs({ w:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") then r:SetAlpha(hide and 0 or 1) end
    end
end

local function MakeFlat(w)
    local fl = CreateFrame("Frame", nil, w, "BackdropTemplate")
    fl:SetAllPoints(w)
    fl:SetFrameLevel(math.max(w:GetFrameLevel() - 1, 0))
    w.flat = fl
    return fl
end

local function StyleButton(b)
    local th = Current()
    HideTextures(b, th.modern)
    local fl = b.flat
    if not fl then
        fl = MakeFlat(b)
        b:HookScript("OnEnter", function(self)
            local f = self.flat
            if f:IsShown() and f.hover then f:SetBackdropColor(f.hover[1], f.hover[2], f.hover[3], f.hover[4]) end
        end)
        b:HookScript("OnLeave", function(self)
            local f = self.flat
            if f:IsShown() and f.base then f:SetBackdropColor(f.base[1], f.base[2], f.base[3], f.base[4]) end
        end)
    end
    fl:SetShown(th.modern and true or false)
    if th.modern then
        fl:SetBackdrop(FLAT)
        fl.base, fl.hover = th.button, th.hover
        fl:SetBackdropColor(th.button[1], th.button[2], th.button[3], th.button[4])
        fl:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], th.border[4])
    end
end

local function StyleEdit(e)
    local th = Current()
    if not e.defInsets then e.defInsets = { e:GetTextInsets() } end
    HideTextures(e, th.modern)
    local fl = e.flat or MakeFlat(e)
    fl:SetShown(th.modern and true or false)
    if th.modern then
        fl:SetBackdrop(FLAT)
        fl:SetBackdropColor(th.editor[1], th.editor[2], th.editor[3], th.editor[4])
        fl:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], th.border[4])
        e:SetTextInsets(6, 6, 0, 0)
    else
        local d = e.defInsets
        e:SetTextInsets(d[1], d[2], d[3], d[4])
    end
end

function T.frame(f, role)
    reg.frames[#reg.frames + 1] = { f = f, role = role }
    StyleFrame(f, role)
end

function T.button(b)
    reg.buttons[#reg.buttons + 1] = b
    StyleButton(b)
end

function T.edit(e)
    reg.edits[#reg.edits + 1] = e
    StyleEdit(e)
end

function T.selColor()
    local th = Current()
    if th.modern then
        local r, g, b = Accent(th)
        return r, g, b, 0.28
    end
    return 1, 1, 1, 0.12
end

function T.popupSel()
    local th = Current()
    if th.modern then
        local r, g, b = Accent(th)
        return r, g, b, 0.4
    end
    return 0.2, 0.4, 0.8, 0.35
end

function T.apply()
    local th = Current()
    for _, e in ipairs(reg.frames) do StyleFrame(e.f, e.role) end
    for _, b in ipairs(reg.buttons) do StyleButton(b) end
    for _, e in ipairs(reg.edits) do StyleEdit(e) end
    if ns.ui.title then
        if th.modern then ns.ui.title:SetTextColor(Accent(th)) else ns.ui.title:SetTextColor(1, 0.82, 0) end
    end
    for _, r in ipairs(ns.rows) do r.sel:SetColorTexture(T.selColor()) end
    for _, r in ipairs(ns.popupRows or {}) do r.sel:SetColorTexture(T.popupSel()) end
end

function T.set(key)
    if not T.defs[key] then return false end
    MacroIDEDB.theme = key
    T.apply()
    for _, fn in ipairs(T.onChange) do pcall(fn, key) end
    return true
end

ns.commands.theme = function(arg)
    if arg == "" then
        ns.Print("Themes: default, glass, flat. Current: " .. (MacroIDEDB.theme or "default") .. ".")
    elseif not T.set(arg) then
        ns.Print("No theme called \"" .. arg .. "\". Try default, glass or flat.")
    end
end
