--[[
Boss Checklist - event definitions: things to do once in a world (a ritual, a quest, a stage play).
They are stored, synced and marked exactly like defeated bosses, and use the same fields for
the book (title_prefab / title, scrapbook, extra_drops, drops_note, location, when, summon, tips;
see bosschecklist/bosses). Fields of their own:

  kind      always "event"
  category  shown next to the location ("Event", "Stage Play")
  detect    how the server notices the event (read by main/events.lua):
              prefab  the prefab to watch; "forest" / "cave" is the surface / cave world itself
              player  true instead of prefab: watch every player character
              event   the game event to listen for on it; without `event`, the prefab appearing
                      in the world is the event (e.g. Pearl's Pearl, which only Pearl gives)
              check   optional fn(inst, data): the event only counts when it returns true
  pearl_tasks  optional, true: the page also shows Pearl's task checklist (main/pearl.lua)

Every `check` reads game objects defensively: anything missing means "not this time", never an
error, because these are game internals that an update may change.
Facts were checked against the game's Lua scripts (build 762172); the file names are in the
comments. Never rename an existing id: ids are stored in world saves.
]]

-- JIMBO ranks a finished game from 1 to 8 (BALATRO_UTIL.MAX_SCORE in prefabs/balatro_util.lua).
-- Leaving mid-game gives rank 9, the "ran away" prize, which does not count.
local BALATRO_MAX_RANK = 8

-- The name of the stage play script that was just performed (components/stageactingprop.lua
-- keeps it in `script` until the performance ends, after "play_performed").
local function performed_script(stage, data)
    local prop = stage.components ~= nil and stage.components.stageactingprop or nil
    if prop == nil or data == nil or data.error ~= nil then
        return nil
    end
    return prop.script
end

local function performed(script)
    return function(stage, data)
        return performed_script(stage, data) == script
    end
end

-- A rift of this prefab was added to the world's rift pool (components/riftspawner.lua). The game
-- also sends this when it loads rifts from a save, so a world that already has one counts too.
local function rift_added(rift_prefab)
    return function(_, data)
        return data ~= nil and data.rift ~= nil and data.rift.prefab == rift_prefab
    end
end

local EVENTS =
{
    {
        id = "moonbase",
        kind = "event",
        title_prefab = "moonbase",
        scrapbook = "moonbase",
        extra_drops = { { prefab = "opalstaff" } },
        drops_note = "The Star Caller's Staff in the Moon Stone turns into a Moon Caller's Staff.",
        category = "Event",
        location = "Surface: Moon Stone",
        when = "Full Moon",
        summon = "If the Moon Stone is cracked, repair it with Moon Rocks. Put a Star Caller's Staff in it: on a Full Moon it starts to charge, and the Suspicious Moonrock statues around it come alive and attack.",
        tips = "Keep the attackers away until the charge ends, in under a minute. Taking the staff out stops the charge.",
        -- prefabs/moonbase.lua OnTimerDone: when "mooncharge" ends, the staff becomes an opalstaff.
        detect =
        {
            prefab = "moonbase",
            event = "timerdone",
            check = function(inst, data)
                local pickable = inst.components ~= nil and inst.components.pickable or nil
                return data ~= nil and data.name == "mooncharge"
                    and pickable ~= nil and pickable.product == "opalstaff"
            end,
        },
    },
    {
        id = "balatro",
        kind = "event",
        title_prefab = "balatro_machine",
        scrapbook = "balatro_machine",
        drops_note = "The prize depends on the score: from bees, hounds or spiders at the lowest, through grass, stone, bananas and gold, up to three gems and 12 Gold Nuggets at the top. Good scores also give Playing Cards, the best ones a Record.",
        category = "Event",
        location = "Surface: a forest",
        when = "Any time",
        summon = "JIMBO is a card machine standing in a forest. Choose one of three Jokers, then play a hand of poker: you may swap cards twice. Your chips times your multiplier is your score.",
        tips = "Only a finished game counts. Leaving in the middle of one sets bees, hounds or spiders on you.",
        -- prefabs/balatro_machine.lua EndInteraction: the player gets "ms_endplayingbalatro" while the
        -- machine still holds the score, and while the player's state still points at the machine.
        detect =
        {
            player = true,
            event = "ms_endplayingbalatro",
            check = function(player)
                local statemem = player.sg ~= nil and player.sg.statemem or nil
                local machine = statemem ~= nil and statemem.target or nil
                local game = machine ~= nil and machine._currentgame or nil
                local score = game ~= nil and game.score or nil
                return type(score) == "number" and score >= 1 and score <= BALATRO_MAX_RANK
            end,
        },
    },
    {
        id = "play_the_doll",
        kind = "event",
        title = "The Enchanted Doll",
        scrapbook = "playbill_the_doll",
        category = "Stage Play",
        location = "Surface: Charlie's stage",
        when = "Any time",
        summon = "The stage comes with the playbill of The Enchanted Doll on its lectern. Wear the masks and costumes of the cast named on the lectern, then perform on the stage to play the next scene. The play has nine scenes; finishing the last one counts.",
        tips = "Costume pieces are dropped by Briar Wolves, which jump out of the hedges around the Overgrown Statue.",
        detect = { prefab = "charlie_stage_post", event = "play_performed", check = performed("ACT3_SCENE9") },
    },
    {
        id = "hermit_pearl",
        kind = "event",
        title_prefab = "hermit_pearl",
        scrapbook = "hermitcrab",
        extra_drops = { { prefab = "hermit_pearl" } },
        category = "Event",
        location = "Ocean: Pearl's island",
        when = "Any time",
        summon = "Pearl, the Crabby Hermit, lives on an island in the ocean. Each of her tasks done for the first time raises her friendship by one level. At level 10, with her house fully fixed, she gives you her Pearl.",
        tips = "Her Pearl is what starts the fight with the Crab King.",
        -- prefabs/hermitcrab.lua: she spawns "hermit_pearl" once (inst.pearlgiven); nothing else makes one.
        detect = { prefab = "hermit_pearl" },
        pearl_tasks = true, -- the page shows her task checklist (bosschecklist/pearl_tasks)
    },
    {
        id = "archive",
        kind = "event",
        title = "Ancient Archive",
        scrapbook = "archive_orchestrina_main",
        category = "Event",
        location = "Caves: Ancient Archive",
        when = "Any time",
        summon = "Put an Iridescent Gem in each of the three Ornate Pedestals in the Ancient Archive to bring its power back.",
        tips = "The power lights up the Archive and wakes its machines, which lead on to the Ancient Vault.",
        -- components/archivemanager.lua SwitchPowerOn: the cave world gets "arhivepoweron" (sic).
        detect = { prefab = "cave", event = "arhivepoweron" },
    },
    {
        id = "moonstorm_experiment",
        kind = "event",
        title = "Wagstaff's Experiment",
        scrapbook = "moonstorm_static",
        extra_drops = { { prefab = "moonstorm_static_item" } },
        category = "Event",
        location = "Surface: Moon Storm",
        when = "After the Celestial Champion's altars are linked",
        summon = "Inside a Moon Storm, help Wagstaff catch and contain Energetic Static: guard it from the Gestalts and bring him the tools he asks for until the experiment is done.",
        tips = "Later storms can be done without Wagstaff: catch the static that roams the storm yourself.",
        -- components/moonstormmanager.lua EndExperiment: with or without Wagstaff, a successful
        -- experiment turns the static into "moonstorm_static_item" (prefabs/moonstorm_static.lua).
        detect = { prefab = "moonstorm_static_item" },
    },
    {
        id = "lunar_rift",
        kind = "event",
        title = "Lunar Rift",
        scrapbook = "lunarrift_portal",
        category = "Event",
        location = "Surface",
        when = "After the Celestial Champion",
        summon = "After the Celestial Champion is defeated, give Wagstaff an Enlightened Shard. Lunar Rifts then start to open on the surface.",
        tips = "Counts when the first Lunar Rift appears.",
        -- prefabs/wagstaff_npc.lua ConstructionSite_OnConstructed opens the rifts.
        detect = { prefab = "forest", event = "ms_riftaddedtopool", check = rift_added("lunarrift_portal") },
    },
    {
        id = "shadow_rift",
        kind = "event",
        title = "Shadow Rift",
        scrapbook = "shadowrift_portal",
        category = "Event",
        location = "Caves",
        when = "After the Ancient Fuelweaver",
        summon = "After the Ancient Fuelweaver is defeated, a hand reaches out next to the Ancient Gateway. Give it 5 Dreadstone: the gateway is repaired and Shadow Rifts start to open in the Caves.",
        tips = "Counts when the first Shadow Rift appears.",
        -- prefabs/atrium_gate.lua spawns the hand; components/charliecutscene.lua opens the rifts.
        detect = { prefab = "cave", event = "ms_riftaddedtopool", check = rift_added("shadowrift_portal") },
    },
    {
        id = "play_the_veil",
        kind = "event",
        title = "The Pall",
        scrapbook = "playbill_the_veil",
        category = "Stage Play",
        location = "Surface: Charlie's stage",
        when = "After a Shadow Rift opens",
        summon = "Come to Charlie's stage wearing the Sage's, Toady's or Halfwit's Masque and the playbill of The Pall appears. Put it on the lectern, then perform the play with all three Masques.",
        tips = "The Masques can drop from creatures taken over by a Void Masque, which only appear once a Shadow Rift is open.",
        detect = { prefab = "charlie_stage_post", event = "play_performed", check = performed("THEVEIL") },
    },
    {
        id = "play_the_vault",
        kind = "event",
        title = "A Task Complete",
        scrapbook = "playbill_the_vault",
        category = "Stage Play",
        location = "Surface: Charlie's stage",
        when = "After the Ancient Vault",
        summon = "Its playbill and the three masks it needs (Artificer's, Visionist's and Elytra's Mask) are found in the Ancient Vault. Put the playbill on the lectern of Charlie's stage and perform it with all three masks.",
        tips = "A short confession rather than a full play.",
        detect = { prefab = "charlie_stage_post", event = "play_performed", check = performed("THEVAULT") },
    },
}

return EVENTS
