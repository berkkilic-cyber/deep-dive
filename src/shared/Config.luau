-- Deep Dive tuning knobs. Change numbers here to rebalance the game.
-- Player-facing words live in Config.Text so the theme is easy to rename.

local Config = {}

Config.Text = {
	GameName = "Deep Dive",
	StatName = "Lungs",
}

-- DataStore. Bump the name to wipe everyone's progress during testing.
Config.DATASTORE_NAME = "DeepDive_v1"
Config.AUTOSAVE_SECONDS = 60

----------------------------------------------------------------------------
-- Training (Lungs)
----------------------------------------------------------------------------
-- Lungs per tap = trainer power x rebirth multiplier x training spot bonus x boosts
Config.AUTO_TRAINS_PER_SECOND = 3 -- the Auto Train pass (anywhere, x1)
-- The training area in the hub: stand on a station and you train by yourself.
-- Each station opens at a number of rebirths, or with a game pass (the R$ ones at the end).
Config.STATIONS = {
	{ mult = 1, rebirths = 0 },
	{ mult = 2, rebirths = 2 },
	{ mult = 4, rebirths = 4 },
	{ mult = 8, rebirths = 6 },
	{ mult = 16, rebirths = 8 },
	{ mult = 25, pass = "TrainX25" },
	{ mult = 50, pass = "TrainX50" },
	{ mult = 100, pass = "TrainX100" },
}
Config.STATION_TRAINS_PER_SECOND = 3 -- how fast a station trains you (like tapping 3 times a second)
-- Bonus bubbles pop up while you train: click one for an instant boost.
Config.BUBBLE_EVERY = { 3, 6 } -- seconds between bubbles (random in this range)
Config.BUBBLE_LIFETIME = 5 -- seconds before a bubble pops by itself
Config.BUBBLE_TRAINS = 5 -- a x2 bubble gives 2 x this many station trains, x10 gives 10 x
Config.BUBBLES = { { mult = 2, weight = 60 }, { mult = 4, weight = 30 }, { mult = 10, weight = 10 } }

----------------------------------------------------------------------------
-- Diving
----------------------------------------------------------------------------
Config.WATER_LEVEL = 0 -- Y of the water surface in every world
Config.DIVE_START_DEPTH = 4 -- you count as diving once your body is this far under water
Config.SURFACE_DEPTH = 1.5 -- and as surfaced once you're back above this depth
Config.BASE_AIR = 10 -- seconds of air before the air tank bonus
-- Air drains faster the deeper you are: at the very bottom it drains this many times faster.
Config.DEEP_AIR_DRAIN = 2
Config.WALK_SPEED = 16 -- on land
Config.RUN_SPEED = 28 -- on land with RUN switched on
Config.BASE_SWIM_SPEED = 16 -- studs per second (flippers multiply it)
Config.RISE_SPEED = 9 -- how fast you float up when you let go of DIVE
Config.GRAB_RANGE = 14 -- how close you must be to tap a treasure
Config.AUTO_GRAB_RANGE = 5 -- swim right into treasure and it's grabbed for you
Config.TREASURES_PER_DIVE = 28
Config.CREATURES_PER_DIVE = 14
-- Out of air: you black out and drop this share of the dive's loot.
Config.BLACKOUT_LOSS = 0.5
-- If the Air Refill product is set up, you get this many seconds to buy it before blacking out.
Config.REFILL_OFFER_SECONDS = 7
-- Lungs needed to reach the very bottom of a world = that world's fullDepthLungs (Worlds.luau).
-- With 0 extra Lungs you can still reach this share of the world's depth.
Config.MIN_DEPTH_SHARE = 0.25

----------------------------------------------------------------------------
-- Aquarium
----------------------------------------------------------------------------
Config.AQUARIUM_SLOTS = 12 -- creatures earning cash at once
Config.BIGGER_AQUARIUM_SLOTS = 6 -- extra slots from the Bigger Aquarium pass
-- Aquarium upgrades, bought with cash in the AQUARIUM panel. Kept when you rebirth.
-- slots = extra slots on top of AQUARIUM_SLOTS, income = multiplies what your creatures earn.
Config.AQUARIUM_TIERS = {
	{ name = "Glass Tank", slots = 0, income = 1, cost = 0, frame = Color3.fromRGB(40, 40, 50) },
	{ name = "Big Tank", slots = 3, income = 1.25, cost = 2500, frame = Color3.fromRGB(70, 120, 200) },
	{ name = "Coral Tank", slots = 6, income = 1.5, cost = 60000, frame = Color3.fromRGB(255, 120, 140) },
	{ name = "Reef Tank", slots = 10, income = 2, cost = 1500000, frame = Color3.fromRGB(60, 200, 160) },
	{ name = "Ocean Tank", slots = 15, income = 3, cost = 50000000, frame = Color3.fromRGB(40, 90, 220) },
	{ name = "Royal Tank", slots = 20, income = 4.5, cost = 2000000000, frame = Color3.fromRGB(255, 200, 40) },
	{ name = "Atlantis Tank", slots = 28, income = 7, cost = 100000000000, frame = Color3.fromRGB(200, 120, 255) },
}
-- When the aquarium is full, the weakest creature is sold for this many seconds of its income.
Config.SELL_SECONDS = 60
Config.PAGE_BONUS = 0.1 -- +10% cash forever for every finished collection book page

----------------------------------------------------------------------------
-- Luck
----------------------------------------------------------------------------
Config.FRIEND_LUCK = 0.1 -- +10% luck per friend in the server...
Config.FRIEND_LUCK_MAX = 0.3 -- ...up to +30%
Config.GROUP_LUCK = 0.05 -- +5% luck for members of the game's Roblox group
Config.VIP_LUCK = 0.1 -- +10% luck with VIP
Config.LUCK_POTION = 3 -- x3 luck while a Luck Potion is running
Config.LUCK_POTION_MINUTES = 30
Config.BOOST_LUCK = 2 -- personal x2 Luck boost (daily rewards, codes)
Config.BOOST_MONEY = 2 -- personal x2 Money boost
-- Catches this rare (or any mutation) are announced to the whole server.
Config.ANNOUNCE_RARITY = "Legendary"

----------------------------------------------------------------------------
-- Coming back
----------------------------------------------------------------------------
-- Offline earnings: when you come back you get this share of your $/s for the time you were away.
Config.OFFLINE_RATE = 0.5
Config.OFFLINE_MAX_HOURS = 8

-- Daily rewards: a 7 day streak. Miss a day and it starts over at day 1.
-- cashMinutes: worth this many minutes of your $/s (never less than minCash)
-- boost: a timed boost ("Money" = x2 cash, "Luck" = x2 luck) for boostMinutes
-- potions: Luck Potions added to your bag (use them any time)
Config.DAILY_REWARDS = {
	{ cashMinutes = 5, minCash = 100 },
	{ cashMinutes = 10, minCash = 250 },
	{ boost = "Money", boostMinutes = 15 },
	{ cashMinutes = 20, minCash = 600 },
	{ boost = "Luck", boostMinutes = 15 },
	{ cashMinutes = 30, minCash = 1500 },
	{ cashMinutes = 60, minCash = 5000, potions = 1 },
}

-- Treasure Tide: every EVENT_EVERY_MINUTES the whole server gets x2 luck for EVENT_MINUTES.
Config.EVENT_EVERY_MINUTES = 60
Config.EVENT_MINUTES = 5
Config.EVENT_LUCK = 2

-- Codes players can type in the CODES box. Each works once per player.
-- Change or add codes here and share them on social media / in update notes.
-- cash, lungs, potions, boost ("Money"/"Luck") + boostMinutes
Config.Codes = {
	DEEPDIVE = { cash = 500, text = "+$500!" },
	BUBBLES = { boost = "Luck", boostMinutes = 15, text = "x2 LUCK for 15 min!" },
	LOSTCITY = { potions = 1, text = "+1 Luck Potion!" },
}

----------------------------------------------------------------------------
-- Rebirth (see Formulas.rebirthMultiplier / lungLimit for the table)
----------------------------------------------------------------------------
Config.MAX_REBIRTHS = 10
-- The rebirth icon. Leave as "" to use the built-in drawn arrow, or paste an image id
-- like "rbxassetid://123456" from the Creator Store to use your own picture.
Config.REBIRTH_ICON = ""

----------------------------------------------------------------------------
-- Paid items. Create them on create.roblox.com (see README "Selling items"),
-- then paste the numbers here. Anything left at 0 stays hidden in the game.
----------------------------------------------------------------------------
Config.GamePasses = {
	DoubleLuck = 0, -- x2 luck forever (199 R$ suggested)
	AutoTrain = 0, -- trains for you while you dive or are idle (149 R$)
	DoubleCash = 0, -- x2 cash forever (299 R$)
	BiggerAquarium = 0, -- +6 aquarium slots (99 R$)
	VIP = 0, -- chat tag, VIP lounge, +10% luck (249 R$)
	TrainX25 = 0, -- opens the x25 training station (149 R$)
	TrainX50 = 0, -- opens the x50 training station (299 R$)
	TrainX100 = 0, -- opens the x100 training station (599 R$)
}
Config.GamePassText = {
	DoubleLuck = "2x LUCK",
	AutoTrain = "AUTO TRAIN",
	DoubleCash = "2x CASH",
	BiggerAquarium = "BIGGER AQUARIUM",
	VIP = "VIP",
	TrainX25 = "x25 STATION",
	TrainX50 = "x50 STATION",
	TrainX100 = "x100 STATION",
}
Config.GamePassInfo = {
	DoubleLuck = "Doubles your luck forever. More rare and mutated catches!",
	AutoTrain = "Trains your Lungs anywhere, even while you dive.",
	DoubleCash = "Doubles all cash you earn. Forever.",
	BiggerAquarium = "+6 aquarium slots, so more creatures earn at once.",
	VIP = "VIP chat tag, the VIP lounge and +10% luck.",
	TrainX25 = "Opens the x25 training station forever.",
	TrainX50 = "Opens the x50 training station forever.",
	TrainX100 = "Opens the x100 training station forever. The strongest!",
}
Config.PASS_ORDER = { "DoubleLuck", "DoubleCash", "AutoTrain", "TrainX25", "TrainX50", "TrainX100", "BiggerAquarium", "VIP" }

-- Developer products (can be bought again, except the Starter Pack).
Config.Products = {
	LuckPotion = { id = 0, text = "LUCK POTION", info = "x3 luck for 30 minutes (49 R$)" },
	AirRefill = { id = 0, text = "AIR REFILL", info = "Refill your air mid-dive and keep your loot (25 R$)" },
	StarterPack = { id = 0, text = "STARTER PACK", info = "Better air tank, $2,500 and a Luck Potion. One time only! (99 R$)", once = true },
}
Config.PRODUCT_ORDER = { "StarterPack", "LuckPotion", "AirRefill" }
Config.STARTER_PACK = { tank = 3, cash = 2500, potions = 1 }

-- Free Lungs every few minutes for members of your Roblox group (0 = turned off).
-- Members also get +5% luck (GROUP_LUCK).
Config.GROUP_ID = 0
Config.GROUP_REWARD_MINUTES = 10
Config.GROUP_REWARD_TRAINS = 150 -- worth this many taps with your current trainer

----------------------------------------------------------------------------
-- World layout (studs)
----------------------------------------------------------------------------
Config.HUB_SIZE = 260 -- the hub island is a square this wide, centered at 0,0,0
Config.WORLD_SPACING = 520 -- worlds sit in a row along +X, this far apart
Config.BASIN_SIZE = 240 -- each world's water is a square this wide
Config.MAX_PLAYERS = 8 -- plots in the hub (set the same max players in Game Settings)

return Config
