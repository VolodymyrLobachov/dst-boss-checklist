--[[
Boss Checklist - holiday definitions: the game's seasonal special events. The host turns them on
in the world settings; the book shows which ones run in this world and what to do in them.
Nothing is tracked or saved for them.

Fields:
  id             unique key
  kind           always "holiday"
  special_event  the game's SPECIAL_EVENTS value (constants.lua), checked with IsSpecialEventActive
  title          English name, used when STRINGS.UI.SPECIAL_EVENT_NAMES has no entry for it
                 (the game has none for the Depths Worm and the Clockwork Knight)
  icon           prefab whose inventory image is the holiday's picture
  summary        one or two sentences about the holiday
  todo           what to do, one short line each
  tips           optional

Facts were checked against the game's Lua scripts (build 762172; Winter's Feast: build
768999, prefabs/wintersfeastcandle.lua). Every "Year of the..." shrine
costs 4 Gold Nuggets and 2 Boards and only unlocks its recipes after an offering (recipes.lua,
prefabs/*shrine.lua).
]]

local HOLIDAYS =
{
    {
        id = "hallowed_nights",
        kind = "holiday",
        special_event = "hallowed_nights",
        title = "Hallowed Nights",
        icon = "pumpkin_lantern",
        summary = "A spooky autumn festival of candy, graves and pumpkins.",
        todo =
        {
            "Give the Pig King trinkets for Halloween candy. Wearing a costume gets you more.",
            "Dig up graves for pumpkin carving tools and spooky decorations. Bats may fly out.",
            "Carve pumpkins with the carving tools.",
        },
        tips = "Pumpkin Lanterns barely rot while the festival is on.",
    },
    {
        id = "winters_feast",
        kind = "holiday",
        special_event = "winters_feast",
        title = "Winter's Feast",
        icon = "winter_treestand",
        summary = "A festival of decorated trees, gifts and shared meals.",
        todo =
        {
            "Decorate a tree in a Festive Tree Planter and sleep near it to get gifts.",
            "Collect ornaments and festive food from creatures and bosses.",
            "Cook in a Masonry Oven and share the dishes at a Winter's Feast Table.",
            "Break Gingerbread Pig Houses for Holiday Cheer.",
            "Defend a Winter's Feast Candle from Bell Hum Bugs for six nights to earn rewards.",
        },
        tips = "Stay near the candle, or it goes out. Klaus's Loot Stash holds extra festive loot.",
    },
    {
        id = "crow_carnival",
        kind = "holiday",
        special_event = "crow_carnival",
        title = "Midsummer Cawnival",
        icon = "carnival_plaza_kit",
        summary = "A summer fair of games and prizes, run by Corvus Goodfeather.",
        todo =
        {
            "Corvus Goodfeather lands near the spawn portal. Get a Cawnival Sapling from him for Gold Nuggets and Seeds, and plant it.",
            "At the Cawnival Tree he sells game kits, Cawnival Tokens and the Prize Booth.",
            "Play the games for Prize Tickets and spend them at the Prize Booth.",
        },
    },
    {
        id = "year_of_the_gobbler",
        kind = "holiday",
        special_event = "year_of_the_gobbler",
        title = "Year of the Gobbler",
        icon = "perdshrine",
        summary = "A lunar new year festival honouring the Gobbler.",
        todo =
        {
            "Build a Gobbler Shrine and offer it a dug-up Berry Bush.",
            "Craft red lanterns, firecrackers and the dragon dance costume.",
        },
        tips = "Gobblers come out of berry bushes much more often.",
    },
    {
        id = "year_of_the_varg",
        kind = "holiday",
        special_event = "year_of_the_varg",
        title = "Year of the Varg",
        icon = "wargshrine",
        summary = "A lunar new year festival honouring the Varg.",
        todo =
        {
            "Build a Varg Shrine and offer it a Torch.",
            "While a Varg Shrine is lit, animal tracks may lead to a Clay Varg.",
            "Craft the Hound Whistle and the clay figure sketches.",
        },
    },
    {
        id = "year_of_the_pig",
        kind = "holiday",
        special_event = "year_of_the_pig",
        title = "Year of the Pig King",
        icon = "pigshrine",
        summary = "A lunar new year festival honouring the Pig King.",
        todo =
        {
            "Build a Pig Shrine and offer it meat.",
            "Give the Pig King a Golden Belt to start his game with the Pig Elites.",
            "Cook the festive dishes the shrine unlocks.",
        },
    },
    {
        id = "year_of_the_carrat",
        kind = "holiday",
        special_event = "year_of_the_carrat",
        title = "Year of the Carrat",
        icon = "yotc_carratshrine",
        summary = "A lunar new year festival of carrat racing.",
        todo =
        {
            "Build a Carrat Shrine and offer it a Carrot or seeds.",
            "Get a carrat from the shrine and train it at the gyms.",
            "Lay out a track with a Starting Point, checkpoints and a finish line, and race.",
        },
    },
    {
        id = "year_of_the_beefalo",
        kind = "holiday",
        special_event = "year_of_the_beefalo",
        title = "Year of the Beefalo",
        icon = "yotb_beefaloshrine",
        summary = "A lunar new year festival with a beefalo beauty contest.",
        todo =
        {
            "Build a Beefalo Shrine and offer it Beefalo Wool.",
            "Sew costumes for your beefalo on the Sewing Machine.",
            "Put your beefalo on a Beefalo Stage and let the Judge's Booth judge the contest.",
        },
    },
    {
        id = "year_of_the_catcoon",
        kind = "holiday",
        special_event = "year_of_the_catcoon",
        title = "Year of the Catcoon",
        icon = "yot_catcoonshrine",
        summary = "A lunar new year festival of kitcoons.",
        todo =
        {
            "Build a Catcoon Shrine and offer it a feather.",
            "Kitcoons hide around the world: find them in a game of hide and seek.",
            "Build a Kitcoon Nursery to give them a home.",
        },
    },
    {
        id = "year_of_the_bunnyman",
        kind = "holiday",
        special_event = "year_of_the_bunnyman",
        title = "Year of the Bunnyman",
        icon = "yotr_rabbitshrine",
        summary = "A lunar new year festival of pillow fights.",
        todo =
        {
            "Build a Bunnyman Shrine and offer it a Carrot.",
            "Craft pillows and build a Pillow Fight Pit to fight in.",
        },
    },
    {
        id = "year_of_the_dragonfly",
        kind = "holiday",
        special_event = "year_of_the_dragonfly",
        title = "Year of the Dragonfly",
        icon = "yotd_dragonshrine",
        summary = "A lunar new year festival of dragon boat races.",
        todo =
        {
            "Build a Dragonfly Shrine and offer it Charcoal.",
            "Build a Dragonfly Boat and race it from a Start Tower around the checkpoints.",
        },
    },
    {
        id = "year_of_the_snake",
        kind = "holiday",
        special_event = "year_of_the_snake",
        title = "Year of the Depths Worm",
        icon = "yots_snakeshrine",
        summary = "A lunar new year festival honouring the Depths Worm.",
        todo =
        {
            "Build a Depths Worm Shrine and offer it Monster Meat.",
            "While the shrine is active, animal tracks may lead to a Gilded Depths Worm.",
            "Light up your base with Jubilantern Posts.",
        },
        tips = "The Great Depths Worm can drop Lucky Gold Nuggets during the festival.",
    },
    {
        id = "year_of_the_knight",
        kind = "holiday",
        special_event = "year_of_the_knight",
        title = "Year of the Clockwork Knight",
        icon = "yoth_knightshrine",
        summary = "A lunar new year festival honouring the Clockwork Knight.",
        todo =
        {
            "Build a Clockwork Knight Shrine and offer it Gears, an Electrical Doodad, Frazzled Wires or Scrap.",
            "While the shrine is active, Charlie's stage offers the play My Knights Four and I.",
            "Craft the Shtick Horse the shrine unlocks.",
        },
    },
}

return HOLIDAYS
