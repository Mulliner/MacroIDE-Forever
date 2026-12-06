local ADDON_NAME, ns = ...
local ui, state, T = ns.ui, ns.state, ns.Theme

-- Help window: a short tutorial with one page per feature.

local H = {}
ns.Help = H

local GOLD = "|cffffd100"
local GREY = "|cff999999"
local END = "|r"

local function Key(text) return GOLD .. text .. END end

----------------------------------------------------------------------
-- Pages
----------------------------------------------------------------------

local pages = {}

pages[#pages + 1] = {
    title = "Welcome",
    text = "MacroIDE: Forever is a macro editor built like a code editor. Your real game macros are on the left, and the editor is on the right. Everything you save goes straight into the game's macro slots, so your action bars keep working.\n\n"
        .. GOLD .. "Left side|r  The folder tree: Account macros, Character macros, Other characters and the Library. The search box above it filters all of them.\n\n"
        .. GOLD .. "Right side|r  The editor for the selected macro, with its name, icon and Save, Delete, Duplicate and History buttons.\n\n"
        .. GOLD .. "Top bar|r  Window scale (+ and -), the theme drop-down and this Help button.\n\n"
        .. "Use the topic list on the left, or the Next button, to see each feature. You can open Help at any time.\n\n"
        .. GREY .. "Commands: /mide opens or closes the window. /mide help opens this guide.|r",
}

pages[#pages + 1] = {
    title = "Move and copy macros",
    visual = "drag",
    text = GOLD .. "Account macros|r are shared by every character you play (up to 120). " .. GOLD .. "Character macros|r belong only to the character you are on (up to 30).\n\n"
        .. Key("Move:") .. " drag a macro and drop it on the other list's header, or on any macro in the other list. You will be asked to confirm. The macro is recreated there, so its action bar button is cleared.\n\n"
        .. Key("Copy:") .. " hold " .. Key("Ctrl") .. " while you drop. The original stays where it is.\n\n"
        .. Key("Name:") .. " the macro keeps its name. A number is added only if the target list already has a macro with that name.\n\n"
        .. Key("Action bars:") .. " drag a macro straight from the tree onto a button on your action bars to place it.\n\n"
        .. Key("Duplicate:") .. " the Duplicate button makes a copy in the same list.\n\n"
        .. GREY .. "Click a list header to collapse it. The + on a header makes a new macro in that list.|r",
}

pages[#pages + 1] = {
    title = "Writing macros",
    text = "The editor colors slash commands, conditions in [brackets], spell names and numbers so mistakes stand out.\n\n"
        .. Key("Completion:") .. " as you type, a list of suggestions appears for slash commands, conditions and spell names. Press " .. Key("Tab") .. " or " .. Key("Enter") .. " to accept, the arrow keys to move, and " .. Key("Esc") .. " to dismiss. Suggestions hide while you have text selected.\n\n"
        .. Key("Spell ranks:") .. " after a spell name, suggestions include the ranks you know, for example Mend Pet (Rank 1). This lets one macro cast a lower rank when you hold a key:\n"
        .. GREY .. "/cast [mod:ctrl] Mend Pet (Rank 1); Mend Pet|r\n\n"
        .. Key("Descriptions:") .. " rest the mouse on a slash command, a condition such as mod:shift, or a target such as @mouseover, and a tooltip explains what it does. The same tooltip appears beside the selected suggestion and on the reference list.\n\n"
        .. Key("Saving:") .. " press " .. Key("Ctrl+S") .. " or the Save button. Macros are limited to 255 characters and names to 16.\n\n"
        .. GREY .. "/mide plain turns highlighting off. /mide complete turns completion off or on. /mide hover turns editor descriptions off or on.|r",
}

pages[#pages + 1] = {
    title = "Syntax checking",
    text = "MacroIDE checks your macro as you type and underlines problems in red, for example a misspelled command like /cas.\n\n"
        .. "Move the cursor onto a marked line and the message appears under the editor. The " .. Key("Problems") .. " button lists every issue in the macro, and clicking one jumps to it.\n\n"
        .. "It looks for unknown slash commands, unknown conditions, spells your character does not know, bad rank numbers, missing colons and brackets, and Lua errors inside /run and /script lines.\n\n"
        .. GREY .. "The checker is a guide, not a rule. If it flags something that works in game, you can ignore it. /mide lint turns checking off or on.|r",
}

pages[#pages + 1] = {
    title = "Library and search",
    text = "The " .. Key("Library") .. " section holds ready-made macros. Open it in the tree, pick your class (it opens first) or General, then a category.\n\n"
        .. "Click any entry to preview it. Replace words like SPELL or ITEM NAME with your own, then choose " .. Key("Add to account macros") .. " or " .. Key("Add to this character") .. ". Macros that need a talent say so in their description.\n\n"
        .. Key("Search:") .. " the box above the tree filters your macros, other characters' macros and the Library by name and macro text. Matching sections open by themselves. Press Esc or the x button to clear it.\n\n"
        .. GREY .. "/mide library jumps to the search box.|r",
}

pages[#pages + 1] = {
    title = "Other characters",
    text = "MacroIDE keeps a saved copy of each character's macros whenever you log in, change macros or log out. They appear under " .. Key("Other characters") .. " in the tree.\n\n"
        .. "Click one to preview it, then add it to your account macros or to the character you are on. This is a quick way to reuse a macro you wrote on an alt.\n\n"
        .. GREY .. "These are read-only copies. /mide forget Name-Realm removes a character you no longer play from the list.|r",
}

pages[#pages + 1] = {
    title = "Import and export",
    text = "Share macros with friends or back them up. The Import and Export buttons are at the bottom of the left panel.\n\n"
        .. Key("Export:") .. " choose This macro, Account, Character or Everything. MacroIDE produces a block of text. Copy it and send it anywhere.\n\n"
        .. Key("Import:") .. " paste a block of text and press Import. The macros are added to your lists, and names are adjusted if they clash. A damaged or incomplete paste is rejected rather than half-imported.\n\n"
        .. GREY .. "/mide export and /mide import open the same windows.|r",
}

pages[#pages + 1] = {
    title = "Icons",
    text = "The icon button next to the name box changes the macro's picture, like the game's own macro window.\n\n"
        .. "The picker has tabs for " .. Key("Spells") .. ", " .. Key("Items") .. " and " .. Key("All icons") .. ". You can also type an icon ID or name into the box.\n\n"
        .. "Picking an icon marks the macro as changed. Press Save to keep it.",
}

pages[#pages + 1] = {
    title = "Version history",
    text = "Every time you press Save, MacroIDE keeps the previous text of that macro.\n\n"
        .. "Press " .. Key("History") .. " to see the saved versions. Click one to load it into the editor, then press Save to keep it, or select another macro to leave it unsaved.\n\n"
        .. "This is handy when an edit goes wrong, or when you want to go back to an older version of a macro.",
}

pages[#pages + 1] = {
    title = "Window and settings",
    text = Key("Move:") .. " drag the window by its title. " .. Key("Resize:") .. " drag the corner grip. " .. Key("Scale:") .. " use + and - at the top.\n\n"
        .. Key("Themes:") .. " the Theme drop-down switches the look of the whole window.\n\n"
        .. Key("Macros button:") .. " the game's own Macros button opens MacroIDE instead. Hold Shift while clicking to get the default window. /mide blizzard turns this off or on.\n\n"
        .. Key("Minimap button:") .. " click to open or close the window. /mide minimap hides or shows it.\n\n"
        .. GREY .. "/mide reset restores the default window size, position and scale.|r",
}

----------------------------------------------------------------------
-- Visuals
----------------------------------------------------------------------

local function MiniList(parent, title, rows, x, highlightRow)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(190, 24 + #rows * 16 + 8)
    box:SetPoint("TOPLEFT", x, 0)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    box:SetBackdropColor(0.08, 0.08, 0.1, 1)
    box:SetBackdropBorderColor(0.35, 0.35, 0.4, 1)
    local head = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    head:SetPoint("TOPLEFT", 8, -7)
    head:SetText(title)
    for i, text in ipairs(rows) do
        local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", 16, -24 - (i - 1) * 16)
        fs:SetText(text)
        if i == highlightRow then fs:SetTextColor(1, 0.82, 0) end
    end
    return box
end

local visuals = {}

visuals.drag = function(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(480, 100)
    f.visualHeight = 100
    local a = MiniList(f, "Account macros", { "Heal", "Mount", "Fishing" }, 0, 0)
    local c = MiniList(f, "Character macros", { "Opener", "Interrupt" }, 290, 0)
    local mid = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    mid:SetPoint("CENTER", f, "TOPLEFT", 240, -34)
    mid:SetText("<   drag   >")
    local note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOP", mid, "BOTTOM", 0, -4)
    note:SetText("Ctrl = copy")
    return f
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------

local panel, list, buttons, current = nil, nil, {}, 1
local content, bodyText, titleText, visualHolder, pageLabel, prev, nxt, scroll

local function ShowPage(i)
    current = math.max(1, math.min(#pages, i))
    local p = pages[current]
    titleText:SetText(p.title)
    for _, v in pairs(visualHolder.frames) do v:Hide() end
    local y = 0
    if p.visual and visuals[p.visual] then
        local v = visualHolder.frames[p.visual]
        if not v then
            v = visuals[p.visual](content)
            visualHolder.frames[p.visual] = v
        end
        v:ClearAllPoints()
        v:SetPoint("TOPLEFT", 4, -4)
        v:Show()
        y = (v.visualHeight or 100) + 14
    end
    bodyText:ClearAllPoints()
    bodyText:SetPoint("TOPLEFT", 4, -y)
    bodyText:SetText(p.text)
    content:SetHeight(y + (bodyText:GetStringHeight() or 0) + 12)
    scroll:SetVerticalScroll(0)
    pageLabel:SetText(current .. " / " .. #pages)
    prev:SetEnabled(current > 1)
    nxt:SetEnabled(current < #pages)
    for k, b in ipairs(buttons) do
        b.text:SetText((k == current and GOLD or "") .. pages[k].title .. (k == current and END or ""))
        b.sel:SetShown(k == current)
    end
end

local function Build()
    if panel then return end
    panel = CreateFrame("Frame", "MacroIDEHelp", ui.frame, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", 8, -44)
    panel:SetPoint("BOTTOMRIGHT", -8, 8)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(80)
    panel:EnableMouse(true)
    T.frame(panel, "popup")
    panel:Hide()

    panel.bg = panel:CreateTexture(nil, "BACKGROUND")
    panel.bg:SetAllPoints()
    panel.bg:SetColorTexture(0.05, 0.05, 0.07, 0.98)

    local head = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    head:SetPoint("TOPLEFT", 16, -14)
    head:SetText("Help")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- Topic list
    for i, p in ipairs(pages) do
        local b = CreateFrame("Button", nil, panel)
        b:SetSize(176, 24)
        b:SetPoint("TOPLEFT", 12, -46 - (i - 1) * 26)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.sel = b:CreateTexture(nil, "BACKGROUND")
        b.sel:SetAllPoints()
        b.sel:SetColorTexture(1, 1, 1, 0.08)
        b.sel:Hide()
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.text:SetPoint("LEFT", 8, 0)
        b:SetScript("OnClick", function() ShowPage(i) end)
        buttons[i] = b
    end

    -- Content
    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(1, 1, 1, 0.12)
    divider:SetWidth(1)
    divider:SetPoint("TOPLEFT", 200, -44)
    divider:SetPoint("BOTTOMLEFT", 200, 44)

    titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    titleText:SetPoint("TOPLEFT", 216, -42)

    scroll = CreateFrame("ScrollFrame", "MacroIDEHelpScroll", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 216, -78)
    scroll:SetPoint("BOTTOMRIGHT", -32, 48)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 400)
    scroll:SetScrollChild(content)
    scroll:HookScript("OnSizeChanged", function(self, w)
        if w and w > 50 then content:SetWidth(w) bodyText:SetWidth(w - 8) if panel:IsShown() then ShowPage(current) end end
    end)

    bodyText = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bodyText:SetWidth(540)
    bodyText:SetJustifyH("LEFT")
    bodyText:SetJustifyV("TOP")
    bodyText:SetSpacing(3)
    visualHolder = { frames = {} }

    -- Pager
    prev = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    prev:SetSize(80, 22)
    prev:SetText("Back")
    prev:SetPoint("BOTTOMLEFT", 216, 14)
    T.button(prev)
    prev:SetScript("OnClick", function() ShowPage(current - 1) end)

    nxt = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    nxt:SetSize(80, 22)
    nxt:SetText("Next")
    nxt:SetPoint("LEFT", prev, "RIGHT", 8, 0)
    T.button(nxt)
    nxt:SetScript("OnClick", function() ShowPage(current + 1) end)

    pageLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pageLabel:SetPoint("LEFT", nxt, "RIGHT", 12, 0)

    local done = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    done:SetSize(90, 22)
    done:SetText("Close")
    done:SetPoint("BOTTOMRIGHT", -16, 14)
    T.button(done)
    done:SetScript("OnClick", function() panel:Hide() end)

    panel:SetScript("OnShow", function() ShowPage(current) end)
    tinsert(UISpecialFrames, "MacroIDEHelp")
end

function H.open(index)
    Build()
    panel:Show()
    if index then ShowPage(index) end
end

function H.toggle()
    Build()
    if panel:IsShown() then panel:Hide() else panel:Show() end
end

table.insert(ns.onBuild, function()
    local btn = CreateFrame("Button", nil, ui.frame, "UIPanelButtonTemplate")
    btn:SetSize(60, 20)
    btn:SetText("Help")
    T.button(btn)
    if ui.themeButton then
        btn:SetPoint("RIGHT", ui.themeButton, "LEFT", -8, 0)
    else
        btn:SetPoint("TOPRIGHT", ui.frame, "TOPRIGHT", -330, -10)
    end
    btn:SetScript("OnClick", H.toggle)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Help", 1, 1, 1)
        GameTooltip:AddLine("A short guide to every feature.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    ui.helpButton = btn
end)

ns.commands["help"] = function()
    ui.frame:Show()
    H.open()
end
