local ADDON_NAME, ns = ...

-- Descriptions for slash commands, conditionals, targets and directives.
-- Shown as tooltips when hovering a word in the editor, a reference panel
-- row or the selected completion suggestion.

local D = {}
ns.Docs = D

----------------------------------------------------------------------
-- Slash commands
-- A string value means "same as this command" (a true alias).
----------------------------------------------------------------------

D.commands = {
    -- Casting and items
    ["/cast"] = {
        usage = "/cast [conditions] Spell Name",
        desc = "Casts a spell. Separate options with ; and the first one whose conditions are true is cast. Add (Rank N) to cast a lower rank. It can also use an item by name.",
        example = "/cast [mod:shift] Mend Pet (Rank 1); Mend Pet",
    },
    ["/spell"] = "/cast",
    ["/use"] = {
        usage = "/use [conditions] Item Name  or  /use slot",
        desc = "Uses an item from your bags or an equipped item. A number uses that equipment slot (13 and 14 are the trinkets). It can also cast a spell by name.",
        example = "/use 13",
    },
    ["/castsequence"] = {
        usage = "/castsequence [conditions] reset=n/target/combat Spell1, Spell2, ...",
        desc = "Casts the next spell in the list each time you press the macro. reset= sets when it goes back to the start: a number of seconds idle, target (new target), combat (leaving combat), or shift/ctrl/alt (holding that key).",
        example = "/castsequence reset=target Hunter's Mark, Serpent Sting",
    },
    ["/castrandom"] = {
        usage = "/castrandom [conditions] Spell1, Spell2, ...",
        desc = "Casts one spell picked at random from the list.",
        example = "/castrandom Summon Felsteed, Summon Dreadsteed",
    },
    ["/userandom"] = {
        usage = "/userandom [conditions] Item1, Item2, ...",
        desc = "Uses one item picked at random from the list.",
    },
    ["/equip"] = {
        usage = "/equip Item Name",
        desc = "Equips an item from your bags in its normal slot. Cannot swap most gear in combat (weapons are the exception).",
        example = "/equip Skull of Impending Doom",
    },
    ["/equipslot"] = {
        usage = "/equipslot slot Item Name",
        desc = "Equips an item into a specific slot number, e.g. 16 main hand, 17 off hand, 13 or 14 trinket.",
        example = "/equipslot 14 Carrot on a Stick",
    },
    ["/stopcasting"] = {
        usage = "/stopcasting",
        desc = "Stops the spell you are casting or channeling. Often put before an interrupt so it goes off at once.",
        example = "/stopcasting\n/cast Kick",
    },
    ["/stopspelltarget"] = {
        usage = "/stopspelltarget",
        desc = "Cancels a spell that is waiting for you to pick a target (the glowing hand cursor).",
    },
    ["/cancelaura"] = {
        usage = "/cancelaura [conditions] Buff Name",
        desc = "Removes a buff from yourself, as if you right-clicked it.",
        example = "/cancelaura Blessing of Protection",
    },
    ["/cancelform"] = {
        usage = "/cancelform [conditions]",
        desc = "Leaves your current shapeshift form (druid forms, Ghost Wolf, Shadowform and similar).",
        example = "/cancelform [form]",
    },
    ["/dismount"] = {
        usage = "/dismount [conditions]",
        desc = "Gets you off your mount.",
        example = "/dismount [mounted]",
    },
    ["/stopmacro"] = {
        usage = "/stopmacro [conditions]",
        desc = "Stops the macro here if the conditions are true. Lines below it do not run.",
        example = "/stopmacro [nocombat]",
    },
    ["/click"] = {
        usage = "/click ButtonName [mouse button]",
        desc = "Clicks a button frame by its name, as if you clicked it with the mouse.",
        example = "/click ActionButton1",
    },
    ["/changeactionbar"] = {
        usage = "/changeactionbar [conditions] page",
        desc = "Switches your main action bar to the given page (1-6).",
        example = "/changeactionbar [mod:shift] 2; 1",
    },
    ["/swapactionbar"] = {
        usage = "/swapactionbar [conditions] page1 page2",
        desc = "Flips your main action bar between two pages each time it runs.",
        example = "/swapactionbar 1 2",
    },

    -- Combat and targeting
    ["/startattack"] = {
        usage = "/startattack [conditions] [unit]",
        desc = "Turns on melee auto-attack against your target or the given unit. Does nothing if it is already on, unlike the Attack ability, which toggles.",
        example = "/startattack\n/cast Heroic Strike",
    },
    ["/stopattack"] = {
        usage = "/stopattack",
        desc = "Turns off auto-attack.",
    },
    ["/target"] = {
        usage = "/target [conditions] Name or unit",
        desc = "Targets a unit by name (the nearest match) or by unit id such as player, pet, focus or party1.",
        example = "/target [@mouseover,exists] ; Ragnaros",
    },
    ["/tar"] = "/target",
    ["/targetexact"] = {
        usage = "/targetexact Name",
        desc = "Targets a unit whose name matches exactly, instead of the closest partial match /target would pick.",
        example = "/targetexact Hogger",
    },
    ["/targetenemy"] = {
        usage = "/targetenemy [conditions]",
        desc = "Cycles to the next nearby enemy, like pressing Tab. /targetenemy 1 cycles backwards.",
    },
    ["/targetenemyplayer"] = {
        usage = "/targetenemyplayer",
        desc = "Cycles to the next nearby enemy player.",
    },
    ["/targetfriend"] = {
        usage = "/targetfriend [conditions]",
        desc = "Cycles to the next nearby friendly unit.",
    },
    ["/targetfriendplayer"] = {
        usage = "/targetfriendplayer",
        desc = "Cycles to the next nearby friendly player.",
    },
    ["/targetparty"] = {
        usage = "/targetparty",
        desc = "Cycles through your party members.",
    },
    ["/targetraid"] = {
        usage = "/targetraid",
        desc = "Cycles through your raid members.",
    },
    ["/targetlasttarget"] = {
        usage = "/targetlasttarget",
        desc = "Targets whatever you had targeted before your current target.",
        example = "/target Hogger\n/cast Polymorph\n/targetlasttarget",
    },
    ["/targetlastenemy"] = {
        usage = "/targetlastenemy",
        desc = "Targets the last enemy you had targeted.",
    },
    ["/targetlastfriend"] = {
        usage = "/targetlastfriend",
        desc = "Targets the last friendly unit you had targeted.",
    },
    ["/cleartarget"] = {
        usage = "/cleartarget [conditions]",
        desc = "Clears your current target.",
        example = "/cleartarget [dead]",
    },
    ["/assist"] = {
        usage = "/assist [conditions] [Name or unit]",
        desc = "Targets the target of the given unit, or of your current target if none is given.",
        example = "/assist [@focus]",
    },
    ["/a"] = "/assist",
    ["/focus"] = {
        usage = "/focus [conditions] [unit]",
        desc = "Sets your focus to your target (or the given unit), so macros can use @focus to act on it without changing target.",
        example = "/focus [@mouseover,exists]",
    },
    ["/clearfocus"] = {
        usage = "/clearfocus",
        desc = "Clears your focus.",
    },
    ["/follow"] = {
        usage = "/follow [Name or unit]",
        desc = "Follows your target or the named player.",
    },
    ["/f"] = "/follow",

    -- Pets
    ["/petattack"] = {
        usage = "/petattack [conditions] [unit]",
        desc = "Sends your pet to attack your target or the given unit.",
        example = "/petattack [@mouseover,harm]",
    },
    ["/petfollow"] = { usage = "/petfollow", desc = "Tells your pet to stop and follow you." },
    ["/petstay"] = { usage = "/petstay", desc = "Tells your pet to stay where it is." },
    ["/petmoveto"] = { usage = "/petmoveto", desc = "Sends your pet to a spot you click on the ground." },
    ["/petpassive"] = { usage = "/petpassive", desc = "Sets your pet to passive: it will not attack unless told to." },
    ["/petdefensive"] = { usage = "/petdefensive", desc = "Sets your pet to defensive: it attacks whatever attacks you or it." },
    ["/petaggressive"] = { usage = "/petaggressive", desc = "Sets your pet to aggressive: it attacks any enemy in range." },
    ["/petautocaston"] = {
        usage = "/petautocaston Spell Name",
        desc = "Turns on autocast for one of your pet's abilities.",
        example = "/petautocaston Growl",
    },
    ["/petautocastoff"] = {
        usage = "/petautocastoff Spell Name",
        desc = "Turns off autocast for one of your pet's abilities.",
        example = "/petautocastoff Growl",
    },
    ["/petautocasttoggle"] = {
        usage = "/petautocasttoggle Spell Name",
        desc = "Flips autocast on or off for one of your pet's abilities.",
    },

    -- Scripting
    ["/run"] = {
        usage = "/run Lua code",
        desc = "Runs a line of Lua. Useful for things there is no slash command for. Some game functions are blocked in combat.",
        example = "/run print(GetMoney())",
    },
    ["/script"] = "/run",
    ["/dump"] = {
        usage = "/dump expression",
        desc = "Prints the value of a Lua expression to your chat window, with tables expanded. Handy for testing.",
        example = "/dump UnitHealth(\"target\")",
    },
    ["/print"] = {
        usage = "/print text",
        desc = "Prints text to your own chat window. Nobody else sees it.",
    },
    ["/console"] = {
        usage = "/console setting [value]",
        desc = "Changes a game setting (a CVar). With no value it shows the current value.",
        example = "/console Sound_EnableSFX 0",
    },
    ["/reload"] = {
        usage = "/reload",
        desc = "Reloads the user interface and all add-ons. Saves add-on settings.",
    },
    ["/rl"] = "/reload",
    ["/reloadui"] = "/reload",
    ["/framestack"] = {
        usage = "/framestack",
        desc = "Shows the names of the UI frames under your mouse. Useful to find a button name for /click.",
    },
    ["/fstack"] = "/framestack",
    ["/eventtrace"] = {
        usage = "/eventtrace",
        desc = "Opens a window that logs game events as they fire. For add-on developers.",
    },
    ["/etrace"] = "/eventtrace",
    ["/macro"] = {
        usage = "/macro",
        desc = "Opens the game's own macro window.",
    },
    ["/m"] = "/macro",

    -- Chat
    ["/say"] = {
        usage = "/say message",
        desc = "Says a message to players near you.",
        example = "/say Sheeping %t, do not break it!",
    },
    ["/s"] = "/say",
    ["/yell"] = { usage = "/yell message", desc = "Yells a message to players in a wide area around you." },
    ["/y"] = "/yell",
    ["/sh"] = "/yell",
    ["/party"] = {
        usage = "/party message",
        desc = "Sends a message to your party. %t is replaced with your target's name.",
        example = "/party Healing %t",
    },
    ["/p"] = "/party",
    ["/raid"] = { usage = "/raid message", desc = "Sends a message to your raid." },
    ["/ra"] = "/raid",
    ["/raidwarning"] = {
        usage = "/raidwarning message",
        desc = "Shows a message in the middle of every raid member's screen. Leader or assistant only.",
    },
    ["/rw"] = "/raidwarning",
    ["/guild"] = { usage = "/guild message", desc = "Sends a message to your guild." },
    ["/g"] = "/guild",
    ["/officer"] = { usage = "/officer message", desc = "Sends a message to your guild's officer chat." },
    ["/o"] = "/officer",
    ["/whisper"] = {
        usage = "/whisper Name message",
        desc = "Sends a private message to one player.",
        example = "/w %t Thanks for the buff!",
    },
    ["/w"] = "/whisper",
    ["/tell"] = "/whisper",
    ["/t"] = "/whisper",
    ["/reply"] = { usage = "/reply message", desc = "Replies to the last player who whispered you." },
    ["/r"] = "/reply",
    ["/emote"] = {
        usage = "/emote text",
        desc = "Shows a custom emote line, e.g. \"/emote waves\" appears as \"YourName waves\".",
    },
    ["/e"] = "/emote",
    ["/me"] = "/emote",
    ["/join"] = { usage = "/join Channel [password]", desc = "Joins a chat channel." },
    ["/leave"] = { usage = "/leave Channel", desc = "Leaves a chat channel." },
    ["/chatlog"] = { usage = "/chatlog", desc = "Turns saving chat to Logs/WoWChatLog.txt on or off." },
    ["/combatlog"] = { usage = "/combatlog", desc = "Turns saving the combat log to Logs/WoWCombatLog.txt on or off." },

    -- Group
    ["/invite"] = { usage = "/invite Name", desc = "Invites a player to your group." },
    ["/inv"] = "/invite",
    ["/uninvite"] = { usage = "/uninvite Name", desc = "Removes a player from your group." },
    ["/kick"] = "/uninvite",
    ["/promote"] = { usage = "/promote Name", desc = "Makes a player the group leader." },
    ["/readycheck"] = { usage = "/readycheck", desc = "Asks everyone in the group if they are ready. Leader or assistant only." },
    ["/roll"] = {
        usage = "/roll [min] [max]",
        desc = "Rolls a random number, 1-100 by default, and shows the result to people nearby or your group.",
        example = "/roll 1 10",
    },
    ["/random"] = "/roll",
    ["/rand"] = "/roll",
    ["/rnd"] = "/roll",
    ["/lootmethod"] = { usage = "/lootmethod method", desc = "Sets the group's loot method. Leader only." },

    -- Social and status
    ["/who"] = { usage = "/who text", desc = "Searches for online players by name, zone, guild, class or level range." },
    ["/afk"] = { usage = "/afk [message]", desc = "Marks you as away. Whispers get your message as an auto-reply." },
    ["/dnd"] = { usage = "/dnd [message]", desc = "Marks you as do not disturb. Whispers get your message as an auto-reply." },
    ["/friend"] = { usage = "/friend Name", desc = "Adds a player to your friends list." },
    ["/removefriend"] = { usage = "/removefriend Name", desc = "Removes a player from your friends list." },
    ["/ignore"] = { usage = "/ignore Name", desc = "Adds a player to your ignore list, or removes them if already there." },
    ["/unignore"] = { usage = "/unignore Name", desc = "Removes a player from your ignore list." },
    ["/inspect"] = { usage = "/inspect", desc = "Opens the inspect window for your target to see their gear." },
    ["/ins"] = "/inspect",
    ["/trade"] = { usage = "/trade", desc = "Opens a trade with your target." },
    ["/duel"] = { usage = "/duel", desc = "Challenges your target to a duel." },
    ["/forfeit"] = { usage = "/forfeit", desc = "Gives up the duel you are in." },
    ["/yield"] = "/forfeit",
    ["/concede"] = "/forfeit",
    ["/pvp"] = { usage = "/pvp", desc = "Turns your PvP flag on or off." },
    ["/played"] = { usage = "/played", desc = "Shows how long you have played this character, in total and at this level." },
    ["/time"] = { usage = "/time", desc = "Shows the current server and local time." },
    ["/stopwatch"] = { usage = "/stopwatch", desc = "Shows or hides the stopwatch." },
    ["/help"] = { usage = "/help", desc = "Lists the game's chat commands." },
    ["/logout"] = { usage = "/logout", desc = "Logs out to the character list after a short delay (instant in a rest area)." },
    ["/camp"] = "/logout",
    ["/quit"] = { usage = "/quit", desc = "Logs out and closes the game." },
    ["/exit"] = "/quit",
    ["/sit"] = { usage = "/sit", desc = "Sits down. Also an emote." },
    ["/stand"] = { usage = "/stand", desc = "Stands up. Also an emote." },
}

----------------------------------------------------------------------
-- Conditionals (only the positive form; "no" + name is handled in Lookup)
----------------------------------------------------------------------

D.conditions = {
    actionbar = { usage = "actionbar:n", desc = "True when your main action bar is on page n (1-6)." },
    bar = "actionbar",
    bonusbar = { usage = "bonusbar or bonusbar:n", desc = "True when a bonus action bar is showing (e.g. stance or form bars), or that bar number." },
    btn = { usage = "btn:n", desc = "True when the macro was clicked with mouse button n: 1 left, 2 right, 3 middle, 4 and 5 side buttons.", example = "/cast [btn:2] Renew; Flash Heal" },
    button = "btn",
    channeling = { usage = "channeling or channeling:Spell", desc = "True while you are channeling a spell, or that spell.", example = "/stopmacro [channeling]" },
    combat = { usage = "combat", desc = "True when you are in combat.", example = "/cast [nocombat] Prowl" },
    cursor = { usage = "cursor", desc = "True when you are holding something on the cursor (an item, spell or macro being dragged)." },
    dead = { usage = "dead", desc = "True when the target (or the @unit) is dead.", example = "/cleartarget [dead]" },
    equipped = { usage = "equipped:type", desc = "True when you have that kind of item equipped, e.g. Shields, Daggers, Two-Hand, Fishing Poles.", example = "/cast [equipped:Shields] Shield Bash" },
    worn = "equipped",
    exists = { usage = "exists", desc = "True when the target (or the @unit) exists.", example = "/cast [@mouseover,exists] Renew" },
    extrabar = { usage = "extrabar", desc = "True when the extra action button is showing." },
    flyable = { usage = "flyable", desc = "True in zones where you can use a flying mount." },
    flying = { usage = "flying", desc = "True when you are flying." },
    form = { usage = "form or form:n", desc = "True when you are in any shapeshift form, or form number n. 0 means no form. Numbers follow the order of your form buttons.", example = "/cast [form:1] Maul; Wrath" },
    stance = "form",
    group = { usage = "group or group:party/raid", desc = "True when you are in a group, or in a party or a raid." },
    party = { usage = "party", desc = "True when the target (or the @unit) is in your party." },
    raid = { usage = "raid", desc = "True when the target (or the @unit) is in your raid." },
    harm = { usage = "harm", desc = "True when the target (or the @unit) can be attacked.", example = "/cast [harm] Smite; Lesser Heal" },
    help = { usage = "help", desc = "True when the target (or the @unit) is friendly and can be helped.", example = "/cast [@mouseover,help] Renew" },
    indoors = { usage = "indoors", desc = "True when you are indoors." },
    outdoors = { usage = "outdoors", desc = "True when you are outdoors (where mounts work)." },
    known = { usage = "known:Spell", desc = "True when you know the spell." },
    mod = { usage = "mod or mod:shift/ctrl/alt", desc = "True when a modifier key is held. mod:shift/ctrl means either one.", example = "/cast [mod:shift] Frost Nova; Frostbolt" },
    modifier = "mod",
    mounted = { usage = "mounted", desc = "True when you are on a mount.", example = "/dismount [mounted]" },
    overridebar = { usage = "overridebar", desc = "True when an override action bar is replacing yours." },
    possessbar = { usage = "possessbar", desc = "True when you are controlling another unit (e.g. Mind Control)." },
    vehicleui = { usage = "vehicleui", desc = "True when you are in a vehicle with its own action bar." },
    unithasvehicleui = { usage = "unithasvehicleui", desc = "True when the target (or the @unit) is in a vehicle with its own bar." },
    canexitvehicle = { usage = "canexitvehicle", desc = "True when you can leave the vehicle you are in." },
    pet = { usage = "pet or pet:Name/family", desc = "True when you have a pet out, or one with that name or family (e.g. pet:Voidwalker).", example = "/cast [pet:Voidwalker] Sacrifice" },
    petbattle = { usage = "petbattle", desc = "True during a pet battle." },
    spec = { usage = "spec:n", desc = "True when talent spec n is active." },
    talent = { usage = "talent:row/column", desc = "True when you have the talent in that row and column." },
    pvptalent = { usage = "pvptalent:row/column", desc = "True when you have that PvP talent." },
    stealth = { usage = "stealth", desc = "True when you are stealthed.", example = "/cast [stealth] Cheap Shot; Sinister Strike" },
    swimming = { usage = "swimming", desc = "True when you are swimming." },
    advflyable = { usage = "advflyable", desc = "True where advanced flying is allowed." },
}

-- Modifier keys, as offered by completion after mod:
D.modifiers = {
    shift = { desc = "The Shift key." },
    ctrl = { desc = "The Ctrl key." },
    alt = { desc = "The Alt key." },
}

----------------------------------------------------------------------
-- Targets
----------------------------------------------------------------------

D.targets = {
    ["@player"] = { desc = "Yourself.", example = "/cast [@player] Power Word: Shield" },
    ["@target"] = { desc = "Your current target. This is the default when no @unit is given." },
    ["@focus"] = { desc = "Your focus (set with /focus). Lets you act on it without changing target.", example = "/cast [@focus] Polymorph" },
    ["@mouseover"] = { desc = "The unit under your mouse, in the world or on a unit frame.", example = "/cast [@mouseover,help,nodead] Renew; Renew" },
    ["@pet"] = { desc = "Your pet.", example = "/cast [@pet] Mend Pet" },
    ["@targettarget"] = { desc = "Your target's target. Add more \"target\" to go further." },
    ["@focustarget"] = { desc = "Your focus's target." },
    ["@pettarget"] = { desc = "Your pet's target." },
    ["@cursor"] = { desc = "Places a ground-targeted spell where your mouse cursor is, without the targeting circle.", example = "/cast [@cursor] Blizzard" },
    ["@softenemy"] = { desc = "Your soft (action) target enemy." },
    ["@softfriend"] = { desc = "Your soft (action) target friend." },
    ["@softinteract"] = { desc = "Your soft interact target." },
    ["@vehicle"] = { desc = "The vehicle you are in." },
    ["@none"] = { desc = "No unit. A targeted spell waits for you to click a target instead of using your current one." },
}

local UNIT_PATTERNS = {
    { "^@party(%d)$", "Party member %s (1-4, in party frame order)." },
    { "^@raid(%d+)$", "Raid member %s (1-40)." },
    { "^@partypet(%d)$", "Party member %s's pet." },
    { "^@raidpet(%d+)$", "Raid member %s's pet." },
    { "^@arena(%d)$", "Arena enemy %s." },
    { "^@boss(%d)$", "Boss %s on the boss frames." },
}

----------------------------------------------------------------------
-- Directives
----------------------------------------------------------------------

D.directives = {
    ["#showtooltip"] = {
        usage = "#showtooltip [Spell or Item]",
        desc = "First line only. Makes the macro's button show the icon, cooldown and tooltip of the spell it will cast. Give a name to pick which one. Use the question-mark icon so it can change.",
        example = "#showtooltip\n/cast [mod:shift] Rejuvenation; Healing Touch",
    },
    ["#show"] = {
        usage = "#show [Spell or Item]",
        desc = "Like #showtooltip but without the tooltip: the button shows the icon and cooldown only.",
    },
}

----------------------------------------------------------------------
-- Lookup
----------------------------------------------------------------------

local function Resolve(tbl, key)
    local v, seen = tbl[key], 0
    while type(v) == "string" and seen < 5 do
        key, v, seen = v, tbl[v], seen + 1
    end
    if type(v) == "table" then return v, key end
end

local function Info(title, entry, note)
    return {
        title = title, usage = entry.usage, desc = entry.desc, example = entry.example, note = note,
    }
end

-- Command handlers. hash_SlashCmdList / hash_SecureCmdList map "/CMD" to a function;
-- SlashCmdList / SecureCmdList map "KEY" to the same function.
local function Handler(upper)
    return (hash_SecureCmdList and hash_SecureCmdList[upper])
        or (hash_SlashCmdList and hash_SlashCmdList[upper])
end

local handlerDoc  -- function -> documented command
local function HandlerDoc(fn)
    if not handlerDoc then
        handlerDoc = {}
        local names = {}
        for k, v in pairs(D.commands) do
            if type(v) == "table" then names[#names + 1] = k end
        end
        table.sort(names)
        for _, k in ipairs(names) do
            local h = Handler(k:upper())
            if h and not handlerDoc[h] then handlerDoc[h] = k end
        end
    end
    return handlerDoc[fn]
end

local function HandlerKey(fn)
    for _, list in ipairs({ SecureCmdList or {}, SlashCmdList or {} }) do
        for k, v in pairs(list) do
            if v == fn then return k end
        end
    end
end

local function Aliases(key, except)
    local out = {}
    for i = 1, 20 do
        local a = _G["SLASH_" .. key .. i]
        if type(a) ~= "string" then break end
        if a:lower() ~= except then out[#out + 1] = a:lower() end
    end
    return out
end

local commandCache = {}
local imported = false

local function LookupCommand(word)
    if word == "" or word == "/" then return nil end
    if commandCache[word] then return commandCache[word] end
    -- The game fills the hash_* tables lazily; make sure they are complete.
    if not imported and ChatFrame_ImportAllListsToHash then
        imported = pcall(ChatFrame_ImportAllListsToHash)
    end
    local info
    local entry, canon = Resolve(D.commands, word)
    if entry then
        info = Info(word, entry, canon ~= word and ("Same as " .. canon .. ".") or nil)
    elseif word:match("^/%d+$") then
        info = { title = word, usage = word .. " message",
            desc = "Sends a message to chat channel " .. word:sub(2) .. " (e.g. 1 is General, 2 is Trade in cities)." }
    else
        local upper = word:upper()
        local fn = Handler(upper)
        local doc = fn and HandlerDoc(fn)
        local emote = hash_EmoteTokenList and hash_EmoteTokenList[upper]
        if doc then
            info = Info(word, Resolve(D.commands, doc), "Same as " .. doc .. ".")
        elseif emote then
            info = { title = word, usage = word .. " [target]",
                desc = "Emote: your character performs the " .. word:sub(2) .. " emote. With a target selected it is aimed at them." }
        elseif fn then
            local key = HandlerKey(fn)
            local desc = "Added by the game or an add-on" .. (key and (" (" .. key .. ")") or "") .. ". No description is available."
            local also = key and Aliases(key, word) or {}
            info = { title = word, desc = desc, note = #also > 0 and ("Also: " .. table.concat(also, ", ")) or nil }
        end
    end
    -- Misses are not cached: an add-on may register the command later.
    commandCache[word] = info
    return info
end

local function LookupCondition(word)
    local name, arg = word:match("^%s*([%a]+)%s*[:=]?%s*(.-)%s*$")
    if not name then return nil end
    name = name:lower()
    local entry = Resolve(D.conditions, name)
    local negated = false
    if not entry and name:sub(1, 2) == "no" then
        entry = Resolve(D.conditions, name:sub(3))
        negated = entry ~= nil
    end
    if not entry then return nil end
    local info = Info(word, entry)
    if negated then
        info.note = "\"no\" in front reverses it: true when " .. name:sub(3) .. " is false."
    end
    return info
end

local function LookupTarget(word)
    local w = word:lower():gsub("^target%s*=%s*", "@")
    local entry = D.targets[w]
    local info
    if entry then
        info = Info(word, entry)
    else
        for _, p in ipairs(UNIT_PATTERNS) do
            local n = w:match(p[1])
            if n then
                info = { title = word, desc = p[2]:format(n) }
                break
            end
        end
        if not info and w:match("^@[%a]+target$") then
            info = { title = word, desc = "The target of " .. w:sub(2, -7) .. "." }
        end
    end
    if not info then return nil end
    info.usage = "[@unit] or [target=unit]"
    if word:lower():match("^target") then info.note = "target=unit is the older spelling of @unit." end
    return info
end

-- kind: "command", "condition", "target", "directive" or "modifier". Returns
-- { title, usage, desc, example, note } or nil.
function D.Lookup(kind, word)
    if type(word) ~= "string" then return nil end
    word = word:match("^%s*(.-)%s*$")
    if kind == "command" then
        return LookupCommand(word:lower())
    elseif kind == "condition" then
        return LookupCondition(word)
    elseif kind == "target" then
        return LookupTarget(word)
    elseif kind == "directive" then
        local entry = D.directives[word:lower()]
        return entry and Info(word, entry)
    elseif kind == "modifier" then
        local entry = D.modifiers[word:lower()]
        return entry and { title = "mod:" .. word:lower(), desc = "True while " .. entry.desc:lower():gsub("%.$", "") .. " is held." }
    end
end

function D.ShowTooltip(owner, anchor, info)
    local tip = GameTooltip
    tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    tip:SetText(info.title, 1, 1, 1)
    if info.usage then tip:AddLine(info.usage, 0.6, 0.75, 1, true) end
    if info.desc then tip:AddLine(info.desc, 0.9, 0.9, 0.9, true) end
    if info.note then tip:AddLine(info.note, 0.6, 0.6, 0.6, true) end
    if info.example then
        tip:AddLine(" ")
        tip:AddLine("Example:", 1, 0.82, 0)
        for l in (info.example .. "\n"):gmatch("(.-)\n") do
            tip:AddLine(l, 0.55, 0.85, 0.55)
        end
    end
    tip:Show()
end

function D.Hide(owner)
    if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

-- /mide docs: list completion entries that have no hand-written description.
ns.commands["docs"] = function()
    local missing = {}
    for _, w in ipairs(ns.FALLBACK_SLASH or {}) do
        if not Resolve(D.commands, w) then missing[#missing + 1] = w end
    end
    for _, c in ipairs(ns.CONDITIONALS or {}) do
        if not LookupCondition(c) then missing[#missing + 1] = c end
    end
    for _, t in ipairs(ns.TARGETS or {}) do
        if not LookupTarget(t) then missing[#missing + 1] = t end
    end
    if #missing == 0 then
        ns.Print("Every built-in command, condition and target has a description.")
    else
        ns.Print("No description for: " .. table.concat(missing, ", "))
    end
end
