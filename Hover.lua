local ADDON_NAME, ns = ...
local ui, state = ns.ui, ns.state

-- Editor hover: rest the mouse on a slash command, a condition or an @target
-- and a tooltip describes it. Text comes from Docs.lua; the measuring helpers
-- (ns.TextWidth, ns.LineHeight, ns.WrapLimit) come from Lint.lua.

local DELAY = 0.3  -- seconds the mouse must rest on a word before the tooltip shows
local TICK = 0.05

local function Enabled()
    return not (MacroIDEDB and MacroIDEDB.hover == false)
end

-- The words on one line we can describe, as { kind, word, c1, c2 } with byte
-- columns. mode carries over between lines the way the highlighter does it:
-- a line without a leading / continues the previous command.
local function Tokens(line, mode, luaCommands)
    local out = {}
    local lead = #line:match("^%s*")
    local first = line:sub(lead + 1, lead + 1)
    if first == "/" or first == "#" then
        local word = line:match("^[/#]%S*", lead + 1)
        out[1] = { kind = first == "/" and "command" or "directive", word = word, c1 = lead + 1, c2 = lead + #word }
        if first == "#" then
            mode = nil
        else
            mode = luaCommands[word:lower()] and "lua" or "args"
        end
    end
    if mode == "lua" then return out, mode end

    -- Each comma-separated piece inside [ ... ]
    local pos = 1
    while true do
        local open = line:find("[", pos, true)
        if not open then break end
        local close = line:find("]", open + 1, true) or (#line + 1)
        local p = open + 1
        while p < close do
            local comma = line:find(",", p, true)
            if not comma or comma > close then comma = close end
            local piece = line:sub(p, comma - 1)
            local ls = #piece:match("^%s*")
            local body = piece:sub(ls + 1):match("^(.-)%s*$")
            if body ~= "" then
                local lower = body:lower()
                local kind = (lower:sub(1, 1) == "@" or lower:match("^target%s*=")) and "target" or "condition"
                local c1 = p + ls
                out[#out + 1] = { kind = kind, word = body, c1 = c1, c2 = c1 + #body - 1 }
            end
            p = comma + 1
        end
        pos = close + 1
    end
    return out, mode
end

-- The token under the mouse, and its line number, or nil.
local function WordAt(edit, plain)
    local left, top = edit:GetLeft(), edit:GetTop()
    if not left or not top then return nil end
    local scale = edit:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    -- 2 = the edit box's text inset (SetTextInsets in MacroIDE.lua)
    local x = cx / scale - left - 2
    local y = top - cy / scale - 2
    local lh = ns.LineHeight()
    if not lh or lh < 4 or x < 0 or y < 0 then return nil end

    local text = {}
    for l in (plain .. "\n"):gmatch("(.-)\n") do text[#text + 1] = l end
    local n = math.floor(y / lh) + 1
    if n > ns.WrapLimit(text) then return nil end

    local mode, toks
    local luaCommands = ns.Lang.luaCommands
    for i = 1, n do
        toks, mode = Tokens(text[i], mode, luaCommands)
    end
    local line = text[n]
    for _, t in ipairs(toks) do
        local x1 = ns.TextWidth(line:sub(1, t.c1 - 1))
        local x2 = ns.TextWidth(line:sub(1, t.c2))
        if x >= x1 and x <= x2 then return t, n end
    end
end

local hover = { key = nil, since = 0, shown = nil, mx = nil, my = nil, text = nil, wait = false }
local acc = 0

local function Hide()
    hover.shown = nil
    if ui.editBox then ns.Docs.Hide(ui.editBox) end
end

-- Is the mouse over the visible part of the editor, with nothing on top of it?
local function MouseOverEditor()
    local edit, scroll = ui.editBox, ui.scroll
    if not (edit and scroll and edit:IsVisible()) then return false end
    if not (edit:IsMouseOver() and scroll:IsMouseOver()) then return false end
    local focus
    if GetMouseFoci then
        focus = GetMouseFoci()[1]
    elseif GetMouseFocus then
        focus = GetMouseFocus()
    end
    if focus and focus ~= edit and focus ~= scroll then return false end
    return true
end

local function Tick(_, elapsed)
    acc = acc + elapsed
    if acc < TICK then return end
    local dt = acc
    acc = 0

    if not Enabled() or not state.selected or ns.IsPopupShown() or IsMouseButtonDown("LeftButton")
        or not MouseOverEditor() then
        hover.key = nil
        if hover.shown then Hide() end
        return
    end

    local edit = ui.editBox
    local mx, my = GetCursorPosition()
    local moved = mx ~= hover.mx or my ~= hover.my
    hover.mx, hover.my = mx, my
    local raw = edit:GetText()
    if raw ~= hover.text then
        hover.text = raw
        if not moved then
            -- Typing with the mouse resting on the text: get out of the way
            -- until the mouse moves again.
            hover.key, hover.wait = nil, true
            if hover.shown then Hide() end
            return
        end
    end
    if hover.wait then
        if not moved then return end
        hover.wait = false
    end

    local ok, t, n = pcall(WordAt, edit, ns.Strip(raw))
    local key = ok and t and (n .. ":" .. t.c1 .. ":" .. t.word) or nil
    if key ~= hover.key then
        hover.key, hover.since = key, 0
        if hover.shown then Hide() end
        return
    end
    if not key or hover.shown == key then return end
    hover.since = hover.since + dt
    if hover.since < DELAY then return end

    hover.shown = key
    local info = ns.Docs.Lookup(t.kind, t.word)
    if info then ns.Docs.ShowTooltip(edit, "ANCHOR_CURSOR", info) end
end

table.insert(ns.onBuild, function()
    local driver = CreateFrame("Frame", nil, ui.frame)
    driver:SetScript("OnUpdate", Tick)
    driver:SetScript("OnHide", Hide)
end)

table.insert(ns.onSelect, function()
    hover.key = nil
    Hide()
end)

ns.commands["hover"] = function()
    MacroIDEDB.hover = (MacroIDEDB.hover == false)
    ns.Print("Hover descriptions in the editor " .. (MacroIDEDB.hover == false and "off" or "on") .. ".")
    if MacroIDEDB.hover == false then Hide() end
end
