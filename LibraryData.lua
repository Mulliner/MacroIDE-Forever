local ADDON_NAME, ns = ...

-- The macro library. Spell names are the Classic names; replace anything your client calls differently.
-- Each entry: class, category, title, description, macro text, optional short macro name (16 characters max).

local D = {}
ns.LibraryData = D

local function M(class, cat, title, desc, body, short)
    D[#D + 1] = { class = class, cat = cat, title = title, desc = desc, body = body, short = short }
end

----------------------------------------------------------------------
-- General (any class)
----------------------------------------------------------------------
local G = "GENERAL"
M(G, "Targeting", "Smart Enemy Target", "Targets the nearest enemy if you have no hostile target, then starts attacking.",
  "#showtooltip\n/targetenemy [noharm][dead]\n/startattack", "Smart Target")
M(G, "Targeting", "Focus Mouseover", "Sets focus to the unit under your mouse, otherwise to your target.",
  "/focus [@mouseover,exists,nodead][]", "Focus Mouseover")
M(G, "Targeting", "Assist Focus", "Targets whatever your focus is targeting.", "/assist focus", "Assist Focus")
M(G, "Targeting", "Clear Target", "Drops your target. Handy before a stealth opener or a new pull.", "/cleartarget", "Clear Target")
M(G, "Targeting", "Target Nearest Friend", "Targets the nearest friendly player or NPC.", "/targetfriend", "Nearest Friend")
M(G, "Targeting", "Target Last Target", "Switches back to the target you had before.", "/targetlasttarget", "Last Target")

M(G, "Casting", "Mouseover Heal", "Heals the unit under your mouse, else your target, else yourself. Replace SPELL.",
  "#showtooltip SPELL\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] SPELL", "Mouseover Heal")
M(G, "Casting", "Mouseover Harm", "Casts on a hostile unit under your mouse, otherwise your target. Replace SPELL.",
  "#showtooltip SPELL\n/cast [@mouseover,harm,nodead][] SPELL", "Mouseover Harm")
M(G, "Casting", "Cast on Self (Alt)", "Holding Alt casts on yourself. Replace SPELL.",
  "#showtooltip SPELL\n/cast [mod:alt,@player] SPELL; SPELL", "Self Cast Alt")
M(G, "Casting", "Cast at Focus", "Casts on your focus if it is hostile and alive, otherwise on your target. Replace SPELL.",
  "#showtooltip SPELL\n/cast [@focus,harm,nodead][] SPELL", "Cast at Focus")
M(G, "Casting", "Rank by Modifier", "Holding Ctrl casts a lower rank, otherwise the highest. Replace SPELL and the rank.",
  "#showtooltip\n/cast [modifier:ctrl] SPELL (Rank 1); SPELL", "Rank by Modifier")
M(G, "Casting", "Interrupt and Cast", "Stops whatever you are casting, then casts SPELL.",
  "#showtooltip SPELL\n/stopcasting\n/cast SPELL", "Interrupt + Cast")
M(G, "Casting", "Cast Sequence", "Cycles through spells on each press and resets on a new target or when combat ends.",
  "#showtooltip\n/castsequence reset=target/combat SPELL1, SPELL2, SPELL3", "Cast Sequence")
M(G, "Casting", "Different Spell per Modifier", "Shift, Ctrl and no key each cast something different.",
  "#showtooltip\n/cast [mod:shift] SPELL2; [mod:ctrl] SPELL3; SPELL1", "Modifier Spells")
M(G, "Casting", "Combat-Only Cast", "Only casts while you are in combat.", "#showtooltip SPELL\n/cast [combat] SPELL", "Combat Only")
M(G, "Casting", "Cast on Target's Target", "Casts on whatever your target is targeting, if it is friendly.",
  "#showtooltip SPELL\n/cast [@targettarget,help,nodead] SPELL", "Target's Target")
M(G, "Casting", "Self Cast Only", "Always casts on yourself, whatever you have targeted.", "#showtooltip SPELL\n/cast [@player] SPELL", "Self Cast")
M(G, "Casting", "Resurrect Mouseover", "Resurrects the dead friendly under your mouse, or your dead target.",
  "#showtooltip SPELL\n/cast [@mouseover,help,dead][help,dead] SPELL", "Resurrect")

M(G, "Items", "Trinkets + Ability", "Uses both trinkets, then casts SPELL.", "#showtooltip SPELL\n/use 13\n/use 14\n/cast SPELL", "Trinkets+Ability")
M(G, "Items", "Both Trinkets", "Uses both trinket slots with one button.", "/use 13\n/use 14", "Both Trinkets")
M(G, "Items", "Use Item", "Uses an item by name and shows its icon and cooldown.", "#showtooltip ITEM NAME\n/use ITEM NAME", "Use Item")
M(G, "Items", "Eat or Drink", "Uses food or drink out of combat only.", "#showtooltip FOOD NAME\n/use [nocombat] FOOD NAME", "Eat or Drink")
M(G, "Items", "Food and Drink Together", "Eats and drinks at the same time (replace both names).", "/use FOOD NAME\n/use DRINK NAME", "Eat and Drink")
M(G, "Items", "Healing Potion + Healthstone", "Uses a healthstone, then a potion if the stone is on cooldown.",
  "#showtooltip\n/use Healthstone\n/use HEALING POTION NAME", "Emergency Heal")
M(G, "Items", "Bandage Yourself", "Uses a bandage on yourself, whatever you have targeted.", "#showtooltip\n/use [@player] BANDAGE NAME", "Bandage Self")
M(G, "Items", "Equip Main Hand", "Puts an item into your main hand.", "/equipslot 16 ITEM NAME", "Equip Main Hand")
M(G, "Items", "Equip Off Hand", "Puts an item into your off hand.", "/equipslot 17 ITEM NAME", "Equip Off Hand")

M(G, "Utility", "Dismount and Cast", "Gets off your mount before casting.", "#showtooltip SPELL\n/dismount [mounted]\n/cast SPELL", "Dismount + Cast")
M(G, "Utility", "Mount or Dismount", "One button to mount up outdoors and get off again.",
  "#showtooltip MOUNT NAME\n/dismount [mounted]\n/use [nomounted,outdoors] MOUNT NAME", "Mount Toggle")
M(G, "Utility", "Cancel Buff", "Removes a buff by name.", "/cancelaura BUFF NAME", "Cancel Buff")
M(G, "Utility", "Stop Macro While Mounted", "Put on the first line so the rest of the macro is skipped when you are mounted.",
  "/stopmacro [mounted]\n/cast SPELL", "Skip if Mounted")
M(G, "Utility", "Announce Cast", "Casts SPELL and tells nearby players.", "#showtooltip SPELL\n/cast SPELL\n/say Casting SPELL on %t!", "Announce Cast")
M(G, "Utility", "Reset Instances", "Resets all your instances (when you are not inside one).", "/script ResetInstances()", "Reset Instances")
M(G, "Utility", "Leave Party", "Leaves your current party.", "/script LeaveParty()", "Leave Party")
M(G, "Utility", "Skull Marker", "Marks your target with the skull.", "/script SetRaidTarget(\"target\", 8)", "Skull Marker")
M(G, "Utility", "Clear Marker", "Removes the raid marker from your target.", "/script SetRaidTarget(\"target\", 0)", "Clear Marker")
M(G, "Utility", "Wand Toggle", "Starts shooting your wand and does not turn it off if you press it again.", "#showtooltip Shoot\n/cast !Shoot", "Wand")

----------------------------------------------------------------------
-- Druid
----------------------------------------------------------------------
local DR = "DRUID"
M(DR, "Forms", "Cat Form (stay in)", "Shifts into Cat Form and does not shift out if pressed again.", "#showtooltip Cat Form\n/cast !Cat Form", "Cat Form")
M(DR, "Forms", "Bear Form (stay in)", "Shifts into Bear Form and stays there.", "#showtooltip Bear Form\n/cast !Bear Form", "Bear Form")
M(DR, "Forms", "Dire Bear Form (stay in)", "Shifts into Dire Bear Form and stays there.", "#showtooltip Dire Bear Form\n/cast !Dire Bear Form", "Dire Bear Form")
M(DR, "Forms", "Travel Form (stay in)", "Shifts into Travel Form and stays there.", "#showtooltip Travel Form\n/cast !Travel Form", "Travel Form")
M(DR, "Forms", "Aquatic Form (stay in)", "Shifts into Aquatic Form and stays there.", "#showtooltip Aquatic Form\n/cast !Aquatic Form", "Aquatic Form")
M(DR, "Forms", "Moonkin Form (stay in)", "Shifts into Moonkin Form and stays there. Needs the Moonkin Form talent.", "#showtooltip Moonkin Form\n/cast !Moonkin Form", "Moonkin Form")
M(DR, "Forms", "Leave Form", "Takes you out of whatever form you are in.", "/cancelform", "Leave Form")
M(DR, "Forms", "Power-shift", "Leaves Cat Form and re-enters it to refill energy. Needs mana.",
  "#showtooltip Cat Form\n/cancelform\n/cast Cat Form", "Power-shift")
M(DR, "Forms", "Dash from Any Form", "Shifts into Cat Form if you are not in it, then Dash.",
  "#showtooltip Dash\n/cancelform [noform:3]\n/cast [noform:3] Cat Form\n/cast !Dash", "Dash")
M(DR, "Forms", "Prowl", "Shifts into Cat Form, then Prowls on the next press.", "#showtooltip Prowl\n/cast [noform:3] Cat Form; Prowl", "Prowl")

M(DR, "Healing", "Mouseover Rejuvenation", "Rejuvenation on your mouseover, else target, else you. Leaves a form first.",
  "#showtooltip Rejuvenation\n/cancelform [form]\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Rejuvenation", "Rejuv Mouseover")
M(DR, "Healing", "Mouseover Regrowth", "Regrowth on your mouseover, else target, else you. Leaves a form first.",
  "#showtooltip Regrowth\n/cancelform [form]\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Regrowth", "Regrowth Mouse")
M(DR, "Healing", "Mouseover Healing Touch", "Healing Touch on your mouseover, else target, else you. Leaves a form first.",
  "#showtooltip Healing Touch\n/cancelform [form]\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Healing Touch", "HT Mouseover")
M(DR, "Healing", "Healing Touch Rank Choice", "Plain press casts your top rank. Shift casts Rank 1, Ctrl casts Rank 4.",
  "#showtooltip Healing Touch\n/cast [mod:shift] Healing Touch (Rank 1); [mod:ctrl] Healing Touch (Rank 4); Healing Touch", "HT Ranks")
M(DR, "Healing", "Swiftmend", "Swiftmend on your mouseover, else target, else you. Needs the Swiftmend talent.",
  "#showtooltip Swiftmend\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Swiftmend", "Swiftmend")
M(DR, "Healing", "Nature's Swiftness Heal", "Nature's Swiftness, then an instant Healing Touch on your mouseover or target. Needs the Nature's Swiftness talent.",
  "#showtooltip Healing Touch\n/cast Nature's Swiftness\n/cast [@mouseover,help,nodead][] Healing Touch", "NS + Heal")
M(DR, "Healing", "Remove Curse Mouseover", "Removes a curse from your mouseover, else target, else you.",
  "#showtooltip Remove Curse\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Remove Curse", "Remove Curse")
M(DR, "Healing", "Cleanse Poison Mouseover", "Abolish Poison on your mouseover, else target, else you.",
  "#showtooltip Abolish Poison\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Abolish Poison", "Abolish Poison")
M(DR, "Healing", "Rebirth Mouseover", "Brings back the dead player under your mouse, or your dead target.",
  "#showtooltip Rebirth\n/cast [@mouseover,help,dead][help,dead] Rebirth", "Rebirth")
M(DR, "Healing", "Innervate Mouseover", "Innervate on your mouseover or target, otherwise on you.",
  "#showtooltip Innervate\n/cast [@mouseover,help,nodead][help,nodead][@player] Innervate", "Innervate")
M(DR, "Healing", "Mark of the Wild", "Mark of the Wild, or Gift of the Wild while holding Shift.",
  "#showtooltip Mark of the Wild\n/cast [mod:shift] Gift of the Wild; Mark of the Wild", "Wild Buff")
M(DR, "Healing", "Thorns Mouseover", "Thorns on your mouseover or target.",
  "#showtooltip Thorns\n/cast [@mouseover,help,nodead][] Thorns", "Thorns")

M(DR, "Balance", "Faerie Fire", "Faerie Fire in any form, with the tooltip and cooldown shown.",
  "#showtooltip Faerie Fire\n/cast Faerie Fire", "Faerie Fire")
M(DR, "Balance", "Moonfire Mouseover", "Moonfire on your mouseover enemy, else your target. Leaves a form first.",
  "#showtooltip Moonfire\n/cancelform [form]\n/cast [@mouseover,harm,nodead][] Moonfire", "Moonfire Mouse")
M(DR, "Balance", "Entangling Roots Mouseover", "Roots your mouseover enemy, else your target.",
  "#showtooltip Entangling Roots\n/cancelform [form]\n/cast [@mouseover,harm,nodead][] Entangling Roots", "Roots Mouseover")
M(DR, "Balance", "Hibernate Mouseover", "Hibernates your mouseover beast or dragonkin, else your target.",
  "#showtooltip Hibernate\n/cancelform [form]\n/cast [@mouseover,harm,nodead][] Hibernate", "Hibernate")
M(DR, "Balance", "Wrath or Starfire", "Wrath normally, Starfire while holding Shift.",
  "#showtooltip Wrath\n/cancelform [form]\n/cast [mod:shift] Starfire; Wrath", "Wrath/Starfire")
M(DR, "Balance", "Soothe Animal", "Soothe Animal on your mouseover or target.",
  "#showtooltip Soothe Animal\n/cast [@mouseover,harm,nodead][] Soothe Animal", "Soothe Animal")
M(DR, "Balance", "Barkskin", "Barkskin from any form.", "#showtooltip Barkskin\n/cancelform [noform:1]\n/cast Barkskin", "Barkskin")

M(DR, "Feral", "Cat Opener", "From stealth Pounce, otherwise Rake.", "#showtooltip\n/startattack\n/cast [stealth] Pounce; Rake", "Cat Opener")
M(DR, "Feral", "Ravage or Shred", "Ravage from stealth, Shred otherwise.", "#showtooltip\n/startattack\n/cast [stealth] Ravage; Shred", "Ravage / Shred")
M(DR, "Feral", "Finisher", "Ferocious Bite, or Rip while holding Shift.", "#showtooltip\n/startattack\n/cast [mod:shift] Rip; Ferocious Bite", "Finisher")
M(DR, "Feral", "Bear Tank Rotation", "Auto-attacks and uses Maul, or Swipe while holding Shift.", "#showtooltip\n/startattack\n/cast [mod:shift] Swipe; Maul", "Maul / Swipe")
M(DR, "Feral", "Growl Mouseover", "Growls at your mouseover enemy, else your target.", "#showtooltip Growl\n/cast [@mouseover,harm,nodead][] Growl", "Growl")
M(DR, "Feral", "Bash", "Bashes your mouseover enemy, else your target.", "#showtooltip Bash\n/cast [@mouseover,harm,nodead][] Bash", "Bash")
M(DR, "Feral", "Enrage + Frenzied Regeneration", "Enrage for rage, then Frenzied Regeneration.", "#showtooltip Frenzied Regeneration\n/cast Enrage\n/cast Frenzied Regeneration", "Enrage + FR")
M(DR, "Feral", "Feral Charge", "Charges your mouseover enemy, else your target.", "#showtooltip Feral Charge\n/cast [@mouseover,harm,nodead][] Feral Charge", "Feral Charge")

----------------------------------------------------------------------
-- Hunter
----------------------------------------------------------------------
local HU = "HUNTER"
M(HU, "Shots", "Auto Shot (stays on)", "Starts Auto Shot and does not toggle it off if pressed again.", "#showtooltip Auto Shot\n/cast !Auto Shot", "Auto Shot")
M(HU, "Shots", "Arcane Shot + Pet Attack", "Sends your pet in and fires Arcane Shot.", "#showtooltip Arcane Shot\n/petattack\n/cast Arcane Shot", "Arcane + Pet")
M(HU, "Shots", "Hunter's Mark + Pet Attack", "Marks the target and sends your pet in.", "#showtooltip Hunter's Mark\n/petattack\n/cast Hunter's Mark", "Mark + Pet")
M(HU, "Shots", "Raptor Strike", "Starts auto-attack and uses Raptor Strike.", "#showtooltip Raptor Strike\n/startattack\n/cast Raptor Strike", "Raptor Strike")
M(HU, "Shots", "Serpent Sting Mouseover", "Serpent Sting on your mouseover enemy, else your target.", "#showtooltip Serpent Sting\n/cast [@mouseover,harm,nodead][] Serpent Sting", "Sting Mouseover")
M(HU, "Shots", "Multi-Shot or Arcane", "Multi-Shot normally, Arcane Shot while holding Shift.", "#showtooltip Multi-Shot\n/cast [mod:shift] Arcane Shot; Multi-Shot", "Multi/Arcane")
M(HU, "Shots", "Concussive Shot Mouseover", "Slows your mouseover enemy, else your target.", "#showtooltip Concussive Shot\n/cast [@mouseover,harm,nodead][] Concussive Shot", "Concussive")
M(HU, "Shots", "Scatter Shot", "Scatter Shot on your mouseover enemy, else your target. Needs the Scatter Shot talent.", "#showtooltip Scatter Shot\n/cast [@mouseover,harm,nodead][] Scatter Shot", "Scatter Shot")
M(HU, "Survival", "Feign Death", "Stops attacking, then Feign Death.", "#showtooltip Feign Death\n/stopattack\n/cast Feign Death", "Feign Death")
M(HU, "Survival", "Aspect by Situation", "Aspect of the Hawk in combat, Aspect of the Cheetah otherwise.",
  "#showtooltip\n/cast [combat] Aspect of the Hawk; Aspect of the Cheetah", "Aspect Swap")
M(HU, "Survival", "Aspect by Modifier", "Hawk, Monkey while holding Shift, Cheetah while holding Ctrl.",
  "#showtooltip\n/cast [mod:shift] Aspect of the Monkey; [mod:ctrl] Aspect of the Cheetah; Aspect of the Hawk", "Aspect Choice")
M(HU, "Survival", "Traps by Modifier", "Freezing Trap, Frost Trap with Shift, Immolation Trap with Ctrl.",
  "#showtooltip\n/cast [mod:shift] Frost Trap; [mod:ctrl] Immolation Trap; Freezing Trap", "Traps")
M(HU, "Survival", "Disengage", "Disengage and stop auto-attacking.", "#showtooltip Disengage\n/stopattack\n/cast Disengage", "Disengage")
M(HU, "Pet", "Pet Call / Revive / Mend", "Calls your pet if you have none, revives it when dead, otherwise mends it.",
  "#showtooltip\n/cast [nopet] Call Pet; [@pet,dead] Revive Pet; Mend Pet", "Pet Care")
M(HU, "Pet", "Mend Pet Rank Choice", "Plain press casts your top rank, Ctrl casts Rank 1.", "#showtooltip Mend Pet\n/cast [mod:ctrl] Mend Pet (Rank 1); Mend Pet", "Mend Pet Ranks")
M(HU, "Pet", "Pet Attack or Follow", "Sends your pet at a hostile target, otherwise calls it back.", "/petattack [harm,nodead]\n/petfollow [noharm]", "Pet Atk/Follow")
M(HU, "Pet", "Pet Stance", "Passive with Shift, defensive with Ctrl, otherwise aggressive.",
  "/petpassive [mod:shift]\n/petdefensive [mod:ctrl]\n/petaggressive [nomod]", "Pet Stance")
M(HU, "Pet", "Intimidation + Bestial Wrath", "Intimidation then Bestial Wrath. Needs the Intimidation and Bestial Wrath talents.", "#showtooltip Bestial Wrath\n/cast Intimidation\n/cast Bestial Wrath", "Pet Burst")

----------------------------------------------------------------------
-- Mage
----------------------------------------------------------------------
local MA = "MAGE"
M(MA, "Damage", "Frostbolt Rank Choice", "Plain press casts your top rank, Ctrl casts Rank 1 for cheaper casts.", "#showtooltip Frostbolt\n/cast [mod:ctrl] Frostbolt (Rank 1); Frostbolt", "Frostbolt Ranks")
M(MA, "Damage", "Fireball Rank Choice", "Plain press casts your top rank, Ctrl casts Rank 1.", "#showtooltip Fireball\n/cast [mod:ctrl] Fireball (Rank 1); Fireball", "Fireball Ranks")
M(MA, "Damage", "Presence of Mind Pyroblast", "Presence of Mind, then an instant Pyroblast. Needs the Presence of Mind talent.", "#showtooltip Pyroblast\n/cast Presence of Mind\n/cast Pyroblast", "PoM Pyroblast")
M(MA, "Damage", "Arcane Power + Trinkets", "Trinkets and Arcane Power together. Needs the Arcane Power talent.", "#showtooltip Arcane Power\n/use 13\n/use 14\n/cast Arcane Power", "Arcane Burst")
M(MA, "Damage", "Fire Blast Mouseover", "Fire Blast on your mouseover enemy, else your target.", "#showtooltip Fire Blast\n/cast [@mouseover,harm,nodead][] Fire Blast", "Fire Blast")
M(MA, "Damage", "Scorch or Fireball", "Scorch normally, Fireball while holding Shift.", "#showtooltip Scorch\n/cast [mod:shift] Fireball; Scorch", "Scorch/Fireball")
M(MA, "Damage", "Arcane Missiles", "Arcane Missiles on your mouseover enemy, else your target.", "#showtooltip Arcane Missiles\n/cast [@mouseover,harm,nodead][] Arcane Missiles", "Arcane Missiles")
M(MA, "Control", "Counterspell", "Interrupts your mouseover enemy, else your target.", "#showtooltip Counterspell\n/cast [@mouseover,harm,nodead][] Counterspell", "Counterspell")
M(MA, "Control", "Counterspell (stop own cast)", "Stops your own cast first, then Counterspell.", "#showtooltip Counterspell\n/stopcasting\n/cast [@mouseover,harm,nodead][] Counterspell", "Interrupt")
M(MA, "Control", "Polymorph Mouseover", "Polymorph your mouseover enemy, else your target.", "#showtooltip Polymorph\n/cast [@mouseover,harm,nodead][] Polymorph", "Polymorph")
M(MA, "Control", "Polymorph Focus", "Polymorph your focus, else your target.", "#showtooltip Polymorph\n/cast [@focus,harm,nodead][] Polymorph", "Poly Focus")
M(MA, "Control", "Frost Nova or Blink", "Frost Nova normally, Blink while holding Shift.", "#showtooltip Frost Nova\n/cast [mod:shift] Blink; Frost Nova", "Nova/Blink")
M(MA, "Control", "Cone of Cold + Frost Nova", "Frost Nova, then Cone of Cold.", "#showtooltip Cone of Cold\n/cast Frost Nova\n/cast Cone of Cold", "Nova + Cone")
M(MA, "Defense", "Ice Block (toggle)", "Cancels Ice Block if it is up, otherwise casts it. Needs the Ice Block talent.", "#showtooltip Ice Block\n/cancelaura Ice Block\n/cast Ice Block", "Ice Block")
M(MA, "Defense", "Mana Gem + Evocation", "Uses a mana gem, then Evocation. Replace the gem name.", "#showtooltip Evocation\n/use MANA GEM\n/cast Evocation", "Mana Burst")
M(MA, "Defense", "Armor by Modifier", "Frost Armor, Mage Armor with Ctrl, Ice Armor with Shift.", "#showtooltip\n/cast [mod:shift] Ice Armor; [mod:ctrl] Mage Armor; Frost Armor", "Armor Choice")
M(MA, "Defense", "Mana Shield", "Mana Shield, or Ice Barrier while holding Shift.", "#showtooltip Mana Shield\n/cast [mod:shift] Ice Barrier; Mana Shield", "Shield Choice")
M(MA, "Support", "Remove Lesser Curse Mouseover", "Removes a curse from your mouseover, else target, else you.",
  "#showtooltip Remove Lesser Curse\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Remove Lesser Curse", "Remove Curse")
M(MA, "Support", "Arcane Intellect or Brilliance", "Arcane Intellect, or Arcane Brilliance while holding Shift.",
  "#showtooltip Arcane Intellect\n/cast [mod:shift] Arcane Brilliance; [@mouseover,help,nodead][] Arcane Intellect", "Intellect Buff")
M(MA, "Support", "Conjure Food or Water", "Conjure Water, or Conjure Food while holding Shift.", "#showtooltip Conjure Water\n/cast [mod:shift] Conjure Food; Conjure Water", "Conjure")
M(MA, "Support", "Slow Fall", "Slow Fall on you, whatever you have targeted.", "#showtooltip Slow Fall\n/cast [@player] Slow Fall", "Slow Fall")

----------------------------------------------------------------------
-- Paladin
----------------------------------------------------------------------
local PA = "PALADIN"
M(PA, "Healing", "Holy Light Mouseover", "Holy Light on your mouseover, else target, else you.", "#showtooltip Holy Light\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Holy Light", "Holy Light")
M(PA, "Healing", "Flash of Light Mouseover", "Flash of Light on your mouseover, else target, else you.", "#showtooltip Flash of Light\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Flash of Light", "Flash of Light")
M(PA, "Healing", "Flash of Light Rank Choice", "Plain press casts your top rank, Ctrl casts Rank 1.", "#showtooltip Flash of Light\n/cast [mod:ctrl] Flash of Light (Rank 1); Flash of Light", "FoL Ranks")
M(PA, "Healing", "Holy Light Rank Choice", "Plain press casts your top rank, Shift Rank 1, Ctrl Rank 3.", "#showtooltip Holy Light\n/cast [mod:shift] Holy Light (Rank 1); [mod:ctrl] Holy Light (Rank 3); Holy Light", "HL Ranks")
M(PA, "Healing", "Cleanse Mouseover", "Cleanse on your mouseover, else target, else you.", "#showtooltip Cleanse\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Cleanse", "Cleanse")
M(PA, "Healing", "Purify Mouseover", "Purify on your mouseover, else target, else you.", "#showtooltip Purify\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Purify", "Purify")
M(PA, "Healing", "Lay on Hands Mouseover", "Lay on Hands on your mouseover or target.", "#showtooltip Lay on Hands\n/cast [@mouseover,help,nodead][help,nodead] Lay on Hands", "Lay on Hands")
M(PA, "Healing", "Redemption Mouseover", "Resurrects the dead player under your mouse, or your dead target.", "#showtooltip Redemption\n/cast [@mouseover,help,dead][help,dead] Redemption", "Redemption")
M(PA, "Blessings", "Blessing by Modifier", "Might normally, Wisdom with Shift, Kings with Ctrl.", "#showtooltip\n/cast [mod:shift] Blessing of Wisdom; [mod:ctrl] Blessing of Kings; Blessing of Might", "Blessing Choice")
M(PA, "Blessings", "Blessing of Protection Mouseover", "Protection on your mouseover or target.", "#showtooltip Blessing of Protection\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Protection", "Bless Protection")
M(PA, "Blessings", "Blessing of Freedom Mouseover", "Freedom on your mouseover or target.", "#showtooltip Blessing of Freedom\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Freedom", "Bless Freedom")
M(PA, "Blessings", "Blessing of Sacrifice Mouseover", "Sacrifice on your mouseover or target.", "#showtooltip Blessing of Sacrifice\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Sacrifice", "Bless Sacrifice")
M(PA, "Combat", "Judgement + Attack", "Starts auto-attack and casts Judgement.", "#showtooltip Judgement\n/startattack\n/cast Judgement", "Judgement")
M(PA, "Combat", "Seal by Modifier", "Righteousness, Command with Shift, Crusader with Ctrl.", "#showtooltip\n/cast [mod:shift] Seal of Command; [mod:ctrl] Seal of the Crusader; Seal of Righteousness", "Seal Choice")
M(PA, "Combat", "Aura by Modifier", "Devotion, Retribution with Shift, Concentration with Ctrl.", "#showtooltip\n/cast [mod:shift] Retribution Aura; [mod:ctrl] Concentration Aura; Devotion Aura", "Aura Choice")
M(PA, "Combat", "Hammer of Justice Mouseover", "Stuns your mouseover enemy, else your target.", "#showtooltip Hammer of Justice\n/cast [@mouseover,harm,nodead][] Hammer of Justice", "Hammer Stun")
M(PA, "Combat", "Divine Shield (toggle)", "Cancels Divine Shield if it is up, otherwise casts it.", "#showtooltip Divine Shield\n/cancelaura Divine Shield\n/cast Divine Shield", "Divine Shield")
M(PA, "Combat", "Exorcism or Holy Wrath", "Exorcism normally, Holy Wrath while holding Shift.", "#showtooltip Exorcism\n/cast [mod:shift] Holy Wrath; Exorcism", "Exorcism")

----------------------------------------------------------------------
-- Priest
----------------------------------------------------------------------
local PR = "PRIEST"
M(PR, "Healing", "Flash Heal Mouseover", "Flash Heal on your mouseover, else target, else you.", "#showtooltip Flash Heal\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Flash Heal", "Flash Heal")
M(PR, "Healing", "Greater Heal Mouseover", "Greater Heal on your mouseover, else target, else you.", "#showtooltip Greater Heal\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Greater Heal", "Greater Heal")
M(PR, "Healing", "Heal Mouseover", "Heal on your mouseover, else target, else you.", "#showtooltip Heal\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Heal", "Heal")
M(PR, "Healing", "Greater Heal Rank Choice", "Plain press casts your top rank, Shift Rank 1, Ctrl Rank 3.", "#showtooltip Greater Heal\n/cast [mod:shift] Greater Heal (Rank 1); [mod:ctrl] Greater Heal (Rank 3); Greater Heal", "GH Ranks")
M(PR, "Healing", "Renew Mouseover", "Renew on your mouseover, else target, else you.", "#showtooltip Renew\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Renew", "Renew")
M(PR, "Healing", "Shield Mouseover", "Power Word: Shield on your mouseover, else target, else you.", "#showtooltip Power Word: Shield\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Power Word: Shield", "PW: Shield")
M(PR, "Healing", "Self Shield", "Power Word: Shield on you, whatever you have targeted.", "#showtooltip Power Word: Shield\n/cast [@player] Power Word: Shield", "Self Shield")
M(PR, "Healing", "Prayer of Healing", "Prayer of Healing on your mouseover, else target, else you.", "#showtooltip Prayer of Healing\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Prayer of Healing", "Prayer Heal")
M(PR, "Support", "Dispel Magic Mouseover", "Dispel Magic on your mouseover, else your target.", "#showtooltip Dispel Magic\n/cast [@mouseover,exists,nodead][] Dispel Magic", "Dispel Magic")
M(PR, "Support", "Abolish Disease Mouseover", "Abolish Disease on your mouseover, else target, else you.", "#showtooltip Abolish Disease\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Abolish Disease", "Abolish Disease")
M(PR, "Support", "Fortitude by Modifier", "Power Word: Fortitude, or Prayer of Fortitude while holding Shift.", "#showtooltip Power Word: Fortitude\n/cast [mod:shift] Prayer of Fortitude; [@mouseover,help,nodead][] Power Word: Fortitude", "Fortitude")
M(PR, "Support", "Resurrection Mouseover", "Resurrects the dead player under your mouse, or your dead target.", "#showtooltip Resurrection\n/cast [@mouseover,help,dead][help,dead] Resurrection", "Resurrection")
M(PR, "Support", "Fear Ward Mouseover", "Fear Ward on your mouseover or target.", "#showtooltip Fear Ward\n/cast [@mouseover,help,nodead][help,nodead] Fear Ward", "Fear Ward")
M(PR, "Support", "Power Infusion", "Power Infusion on your mouseover or target, otherwise on you. Needs the Power Infusion talent.", "#showtooltip Power Infusion\n/cast [@mouseover,help,nodead][help,nodead][@player] Power Infusion", "Power Infusion")
M(PR, "Damage", "Shadow Word: Pain Mouseover", "Shadow Word: Pain on your mouseover enemy, else target.", "#showtooltip Shadow Word: Pain\n/cast [@mouseover,harm,nodead][] Shadow Word: Pain", "SW: Pain")
M(PR, "Damage", "Smite or Holy Fire", "Smite normally, Holy Fire while holding Shift.", "#showtooltip Smite\n/cast [mod:shift] Holy Fire; Smite", "Smite/Holy Fire")
M(PR, "Damage", "Mind Blast + Wand", "Mind Blast, then keeps shooting your wand.", "#showtooltip Mind Blast\n/cast Mind Blast\n/cast !Shoot", "Blast + Wand")
M(PR, "Damage", "Fade", "Fade, and stops casting first.", "#showtooltip Fade\n/stopcasting\n/cast Fade", "Fade")
M(PR, "Damage", "Psychic Scream", "Psychic Scream, stopping any cast first.", "#showtooltip Psychic Scream\n/stopcasting\n/cast Psychic Scream", "Psychic Scream")

----------------------------------------------------------------------
-- Rogue
----------------------------------------------------------------------
local RO = "ROGUE"
M(RO, "Openers", "Stealth Opener", "Garrote with Shift, Cheap Shot from stealth, otherwise Sinister Strike.", "#showtooltip\n/startattack\n/cast [stealth,mod:shift] Garrote; [stealth] Cheap Shot; Sinister Strike", "Opener")
M(RO, "Openers", "Backstab or Ambush", "Ambush from stealth, otherwise Backstab.", "#showtooltip\n/startattack\n/cast [stealth] Ambush; Backstab", "Ambush/Backstab")
M(RO, "Openers", "Stealth", "Stealths if you are not already stealthed.", "#showtooltip Stealth\n/cast [nostealth] Stealth", "Stealth")
M(RO, "Openers", "Pick Pocket", "Picks the pocket of your target while stealthed.", "#showtooltip Pick Pocket\n/cast [stealth] Pick Pocket", "Pick Pocket")
M(RO, "Openers", "Sap Mouseover", "Sap your mouseover enemy, else your target.", "#showtooltip Sap\n/cast [@mouseover,harm,nodead][] Sap", "Sap")
M(RO, "Combat", "Kick Mouseover", "Kick your mouseover enemy, else your target.", "#showtooltip Kick\n/cast [@mouseover,harm,nodead][] Kick", "Kick")
M(RO, "Combat", "Kidney Shot or Gouge", "Kidney Shot normally, Gouge while holding Shift.", "#showtooltip Kidney Shot\n/cast [mod:shift] Gouge; Kidney Shot", "Kidney/Gouge")
M(RO, "Combat", "Blind Mouseover", "Blind your mouseover enemy, else your target.", "#showtooltip Blind\n/cast [@mouseover,harm,nodead][] Blind", "Blind")
M(RO, "Combat", "Eviscerate or Rupture", "Eviscerate normally, Rupture while holding Shift.", "#showtooltip Eviscerate\n/cast [mod:shift] Rupture; Eviscerate", "Finisher")
M(RO, "Combat", "Cold Blood Eviscerate", "Cold Blood, then Eviscerate. Needs the Cold Blood talent.", "#showtooltip Eviscerate\n/cast Cold Blood\n/cast Eviscerate", "Cold Blood")
M(RO, "Combat", "Slice and Dice", "Slice and Dice and auto-attack.", "#showtooltip Slice and Dice\n/startattack\n/cast Slice and Dice", "Slice and Dice")
M(RO, "Combat", "Feint", "Feint, to drop threat on your current target.", "#showtooltip Feint\n/cast Feint", "Feint")
M(RO, "Cooldowns", "Adrenaline Rush + Trinkets", "Trinkets and Adrenaline Rush together. Needs the Adrenaline Rush talent.", "#showtooltip Adrenaline Rush\n/use 13\n/use 14\n/cast Adrenaline Rush", "Burst")
M(RO, "Cooldowns", "Vanish", "Stops auto-attack, then Vanish.", "#showtooltip Vanish\n/stopattack\n/cast Vanish", "Vanish")
M(RO, "Cooldowns", "Sprint or Evasion", "Sprint normally, Evasion while holding Shift.", "#showtooltip Sprint\n/cast [mod:shift] Evasion; Sprint", "Sprint/Evasion")
M(RO, "Cooldowns", "Blade Flurry + Attack", "Blade Flurry and auto-attack. Needs the Blade Flurry talent.", "#showtooltip Blade Flurry\n/startattack\n/cast Blade Flurry", "Blade Flurry")

----------------------------------------------------------------------
-- Shaman
----------------------------------------------------------------------
local SH = "SHAMAN"
M(SH, "Healing", "Healing Wave Mouseover", "Healing Wave on your mouseover, else target, else you.", "#showtooltip Healing Wave\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Healing Wave", "Healing Wave")
M(SH, "Healing", "Lesser Healing Wave Mouseover", "Lesser Healing Wave on your mouseover, else target, else you.", "#showtooltip Lesser Healing Wave\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Lesser Healing Wave", "Lesser Heal Wave")
M(SH, "Healing", "Chain Heal Mouseover", "Chain Heal on your mouseover, else target, else you.", "#showtooltip Chain Heal\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Chain Heal", "Chain Heal")
M(SH, "Healing", "Healing Wave Rank Choice", "Plain press casts your top rank, Shift Rank 1, Ctrl Rank 3.", "#showtooltip Healing Wave\n/cast [mod:shift] Healing Wave (Rank 1); [mod:ctrl] Healing Wave (Rank 3); Healing Wave", "HW Ranks")
M(SH, "Healing", "Nature's Swiftness Heal", "Nature's Swiftness, then an instant Healing Wave. Needs the Nature's Swiftness talent.", "#showtooltip Healing Wave\n/cast Nature's Swiftness\n/cast [@mouseover,help,nodead][] Healing Wave", "NS + Heal")
M(SH, "Healing", "Cure Poison Mouseover", "Cure Poison on your mouseover, else target, else you.", "#showtooltip Cure Poison\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Cure Poison", "Cure Poison")
M(SH, "Healing", "Cure Disease Mouseover", "Cure Disease on your mouseover, else target, else you.", "#showtooltip Cure Disease\n/cast [@mouseover,help,nodead][@target,help,nodead][@player] Cure Disease", "Cure Disease")
M(SH, "Healing", "Ancestral Spirit Mouseover", "Resurrects the dead player under your mouse, or your dead target.", "#showtooltip Ancestral Spirit\n/cast [@mouseover,help,dead][help,dead] Ancestral Spirit", "Ancestral Spirit")
M(SH, "Damage", "Earth Shock Interrupt", "Stops your own cast and shocks your mouseover enemy, else target.", "#showtooltip Earth Shock\n/stopcasting\n/cast [@mouseover,harm,nodead][] Earth Shock", "Interrupt Shock")
M(SH, "Damage", "Shock by Modifier", "Earth Shock normally, Frost Shock with Shift, Flame Shock with Ctrl.", "#showtooltip\n/cast [mod:shift] Frost Shock; [mod:ctrl] Flame Shock; Earth Shock", "Shock Choice")
M(SH, "Damage", "Purge Mouseover", "Purge your mouseover enemy, else your target.", "#showtooltip Purge\n/cast [@mouseover,harm,nodead][] Purge", "Purge")
M(SH, "Damage", "Lightning Bolt or Chain Lightning", "Lightning Bolt normally, Chain Lightning while holding Shift.", "#showtooltip Lightning Bolt\n/cast [mod:shift] Chain Lightning; Lightning Bolt", "Bolt/Chain")
M(SH, "Damage", "Stormstrike + Attack", "Starts auto-attack and uses Stormstrike. Needs the Stormstrike talent.", "#showtooltip Stormstrike\n/startattack\n/cast Stormstrike", "Stormstrike")
M(SH, "Totems", "Utility Totems", "Searing Totem normally, Grounding with Shift, Tremor with Ctrl.", "#showtooltip\n/cast [mod:shift] Grounding Totem; [mod:ctrl] Tremor Totem; Searing Totem", "Totem Choice")
M(SH, "Totems", "Ghost Wolf (stay in)", "Ghost Wolf, and does not drop out if pressed again.", "#showtooltip Ghost Wolf\n/cast !Ghost Wolf", "Ghost Wolf")
M(SH, "Totems", "Leave Ghost Wolf", "Takes you out of Ghost Wolf.", "/cancelform", "Leave Wolf")
M(SH, "Totems", "Weapon Imbue by Modifier", "Windfury Weapon normally, Rockbiter with Shift, Flametongue with Ctrl.", "#showtooltip\n/cast [mod:shift] Rockbiter Weapon; [mod:ctrl] Flametongue Weapon; Windfury Weapon", "Weapon Imbue")

----------------------------------------------------------------------
-- Warlock
----------------------------------------------------------------------
local WL = "WARLOCK"
M(WL, "Curses", "Curse by Modifier", "Bane of Agony normally, Weakness with Shift, Recklessness with Ctrl.", "#showtooltip\n/cast [mod:shift] Curse of Weakness; [mod:ctrl] Curse of Recklessness; Bane of Agony", "Curse Choice")
M(WL, "Curses", "Curse of the Elements or Tongues", "Curse of the Elements normally, Tongues with Shift, Weakness with Ctrl.", "#showtooltip\n/cast [mod:shift] Curse of Tongues; [mod:ctrl] Curse of Weakness; Curse of the Elements", "Debuff Curse")
M(WL, "Curses", "Bane of Agony Mouseover", "Bane of Agony on your mouseover enemy, else your target.", "#showtooltip Bane of Agony\n/cast [@mouseover,harm,nodead][] Bane of Agony", "Agony Mouseover")
M(WL, "Curses", "Banish Mouseover", "Banish your mouseover enemy, else your target.", "#showtooltip Banish\n/cast [@mouseover,harm,nodead][] Banish", "Banish")
M(WL, "Curses", "Fear Mouseover", "Fear your mouseover enemy, else your target.", "#showtooltip Fear\n/cast [@mouseover,harm,nodead][] Fear", "Fear")
M(WL, "Damage", "Corruption Mouseover", "Corruption on your mouseover enemy, else your target.", "#showtooltip Corruption\n/cast [@mouseover,harm,nodead][] Corruption", "Corruption")
M(WL, "Damage", "Immolate Mouseover", "Immolate your mouseover enemy, else your target.", "#showtooltip Immolate\n/cast [@mouseover,harm,nodead][] Immolate", "Immolate")
M(WL, "Damage", "Shadow Bolt + Pet Attack", "Sends your pet in and casts Shadow Bolt.", "#showtooltip Shadow Bolt\n/petattack\n/cast Shadow Bolt", "Bolt + Pet")
M(WL, "Damage", "Shadow Bolt Rank Choice", "Plain press casts your top rank, Ctrl casts Rank 1.", "#showtooltip Shadow Bolt\n/cast [mod:ctrl] Shadow Bolt (Rank 1); Shadow Bolt", "Bolt Ranks")
M(WL, "Damage", "Drain Life or Drain Soul", "Drain Soul when holding Shift, otherwise Drain Life.", "#showtooltip Drain Life\n/cast [mod:shift] Drain Soul; Drain Life", "Drain Choice")
M(WL, "Damage", "Searing Pain or Soul Fire", "Searing Pain normally, Soul Fire while holding Shift.", "#showtooltip Searing Pain\n/cast [mod:shift] Soul Fire; Searing Pain", "Pain/Soul Fire")
M(WL, "Pets", "Summon Pet by Modifier", "Imp normally, Voidwalker with Shift, Succubus with Ctrl.", "#showtooltip\n/cast [mod:shift] Summon Voidwalker; [mod:ctrl] Summon Succubus; Summon Imp", "Summon Pet")
M(WL, "Pets", "Felhunter Summon", "Summons your Felhunter.", "#showtooltip Summon Felhunter\n/cast Summon Felhunter", "Felhunter")
M(WL, "Pets", "Health Funnel", "Health Funnel on your pet.", "#showtooltip Health Funnel\n/cast [@pet] Health Funnel", "Health Funnel")
M(WL, "Pets", "Pet Attack or Follow", "Sends your pet at a hostile target, otherwise calls it back.", "/petattack [harm,nodead]\n/petfollow [noharm]", "Pet Atk/Follow")
M(WL, "Survival", "Healthstone", "Uses your Healthstone.", "#showtooltip Healthstone\n/use Healthstone", "Healthstone")
M(WL, "Survival", "Life Tap", "Converts health into mana. Pet-friendly: it does not touch your target.", "#showtooltip Life Tap\n/cast Life Tap", "Life Tap")
M(WL, "Survival", "Death Coil + Fear", "Death Coil, then Fear.", "#showtooltip Death Coil\n/cast Death Coil\n/cast Fear", "Coil + Fear")

----------------------------------------------------------------------
-- Warrior
----------------------------------------------------------------------
local WA = "WARRIOR"
M(WA, "Stances", "Stance by Modifier", "Battle Stance normally, Defensive with Shift, Berserker with Ctrl.", "#showtooltip\n/cast [mod:shift] Defensive Stance; [mod:ctrl] Berserker Stance; Battle Stance", "Stance Choice")
M(WA, "Stances", "Charge or Intercept", "Charge out of combat, Intercept in combat, shifting stance as needed.",
  "#showtooltip\n/cast [nocombat,nostance:1] Battle Stance; [nocombat] Charge; [combat,nostance:3] Berserker Stance; [combat] Intercept", "Charge/Intercept")
M(WA, "Stances", "Overpower", "Shifts to Battle Stance if needed, then Overpower.", "#showtooltip Overpower\n/cast [nostance:1] Battle Stance; Overpower", "Overpower")
M(WA, "Stances", "Revenge", "Shifts to Defensive Stance if needed, then Revenge.", "#showtooltip Revenge\n/cast [nostance:2] Defensive Stance; Revenge", "Revenge")
M(WA, "Combat", "Heroic Strike", "Starts auto-attack and uses Heroic Strike.", "#showtooltip Heroic Strike\n/startattack\n/cast Heroic Strike", "Heroic Strike")
M(WA, "Combat", "Sunder Armor", "Starts auto-attack and uses Sunder Armor.", "#showtooltip Sunder Armor\n/startattack\n/cast Sunder Armor", "Sunder Armor")
M(WA, "Combat", "Execute", "Starts auto-attack and uses Execute.", "#showtooltip Execute\n/startattack\n/cast Execute", "Execute")
M(WA, "Combat", "Bloodthirst or Whirlwind", "Bloodthirst normally, Whirlwind while holding Shift.", "#showtooltip Bloodthirst\n/startattack\n/cast [mod:shift] Whirlwind; Bloodthirst", "Bloodthirst")
M(WA, "Combat", "Hamstring Mouseover", "Hamstring your mouseover enemy, else your target.", "#showtooltip Hamstring\n/cast [@mouseover,harm,nodead][] Hamstring", "Hamstring")
M(WA, "Combat", "Thunder Clap + Demoralizing Shout", "Thunder Clap, or Demoralizing Shout while holding Shift.", "#showtooltip Thunder Clap\n/cast [mod:shift] Demoralizing Shout; Thunder Clap", "Clap/Shout")
M(WA, "Utility", "Pummel or Shield Bash", "Pummel in Berserker Stance, Shield Bash otherwise.", "#showtooltip\n/cast [stance:3] Pummel; Shield Bash", "Interrupt")
M(WA, "Utility", "Taunt Mouseover", "Taunts your mouseover enemy, else your target.", "#showtooltip Taunt\n/cast [@mouseover,harm,nodead][] Taunt", "Taunt")
M(WA, "Utility", "Bloodrage", "Bloodrage for a quick rage boost.", "#showtooltip Bloodrage\n/cast Bloodrage", "Bloodrage")
M(WA, "Utility", "Recklessness + Trinkets", "Trinkets and Recklessness together.", "#showtooltip Recklessness\n/use 13\n/use 14\n/cast Recklessness", "Burst")
M(WA, "Utility", "Shield Wall", "Shield Wall, shifting to Defensive Stance first if needed.", "#showtooltip Shield Wall\n/cast [nostance:2] Defensive Stance; Shield Wall", "Shield Wall")
M(WA, "Utility", "Battle Shout", "Battle Shout, or Intimidating Shout while holding Shift.", "#showtooltip Battle Shout\n/cast [mod:shift] Intimidating Shout; Battle Shout", "Shouts")
