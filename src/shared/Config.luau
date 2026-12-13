-- Deep Dive tuning knobs. Change numbers here to rebalance the game.
-- Player-facing words live in Config.Text so the theme is easy to rename.

local Config = {}

Config.Text = {
	GameName = "Deep Dive",
	StatName = "Lungs",
}

-- Shown small in the bottom right corner of the screen, so you can tell which build you
-- are playing. Bumped with every update.
Config.VERSION = "v22"

-- DataStore. Bump the name to wipe everyone's progress during testing.
Config.DATASTORE_NAME = "DeepDive_v1"
Config.AUTOSAVE_SECONDS = 60

----------------------------------------------------------------------------
-- Training (Lungs)
----------------------------------------------------------------------------
-- Lungs per tap = trainer power x rebirth multiplier x training spot bonus x boosts
Config.AUTO_TRAINS_PER_SECOND = 1 -- the Auto Train pass (anywhere, x1)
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
Config.STATION_TRAINS_PER_SECOND = 1 -- how fast a station trains you (trains per second). Higher = faster rebirths
-- Bonus bubbles pop up while you train: click one for an instant boost.
Config.BUBBLE_EVERY = { 3, 6 } -- seconds between bubbles (random in this range)
Config.BUBBLE_LIFETIME = 5 -- seconds before a bubble pops by itself
Config.BUBBLE_TRAINS = 3 -- a x2 bubble gives 2 x this many station trains, x10 gives 10 x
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
Config.RISE_SPEED = 11 -- how fast you float up when you let go of DIVE
Config.GRAB_RANGE = 14 -- how close you must be to tap a treasure
Config.AUTO_GRAB_RANGE = 5 -- swim right into treasure and it's grabbed for you
-- Where a dive's loot appears: this share within the depth your Lungs reach, and this
-- share within LOOT_NEAR_RANGE studs (sideways) of where you jumped in.
Config.LOOT_REACHABLE_SHARE = 0.75
Config.LOOT_NEAR_SHARE = 0.45
Config.LOOT_NEAR_RANGE = 45
Config.TREASURES_PER_DIVE = 28
Config.CREATURES_PER_DIVE = 20
-- Catching. Common fish should be a sure thing; deep and rare ones ask for skill and gear.
-- Every dive puts this many easy creatures right beside where you jumped in, within reach
-- of even the first harpoon (more on your first few dives, so the first catch is quick).
Config.STARTER_CREATURES = 2
Config.FIRST_DIVE_STARTERS = 4
Config.FIRST_DIVES = 3 -- how many dives count as "first dives"
Config.STARTER_RANGE = 16 -- studs sideways from where you jumped in
-- A creature never needs more taps than this, however weak your harpoon.
Config.MAX_TAPS = 30
-- When a creature needs this many taps or more, you get a tip to buy a better harpoon.
Config.HARPOON_TIP_TAPS = 8
-- You can tap a creature this often (seconds between taps), so fast tapping all counts.
Config.TAP_GAP = 0.12
-- How fast creatures swim: deep kinds swim up to (1 + this) times faster than shallow ones,
-- and rare ones (whales, crocodile...) another (1 + this) on top. Shallow fish stay slow.
Config.CREATURE_SPEED_DEEP = 0.7
Config.CREATURE_SPEED_RARE = 0.4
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
-- Creatures you catch go in your net. They only start earning once you carry them
-- to your own aquarium in the hub (walk up to your tank).
Config.CARRY_LIMIT = 6 -- creatures your net holds
Config.BIG_NET_LIMIT = 18 -- with the Big Net pass
Config.DEPOSIT_RANGE = 20 -- how close to your tank (studs) counts as "there"
Config.AQUARIUM_SLOTS = 12 -- creatures earning cash at once
Config.BIGGER_AQUARIUM_SLOTS = 6 -- extra slots from the Bigger Aquarium pass
-- Aquarium upgrades, bought with cash in the AQUARIUM panel. Kept when you rebirth.
-- slots = extra slots on top of AQUARIUM_SLOTS, income = multiplies what your creatures earn.
Config.AQUARIUM_TIERS = {
	{ name = "Glass Tank", slots = 0, income = 1, cost = 0, frame = Color3.fromRGB(40, 40, 50) },
	{ name = "Big Tank", slots = 3, income = 2, cost = 25000, frame = Color3.fromRGB(70, 120, 200) },
	{ name = "Coral Tank", slots = 6, income = 4, cost = 1500000, frame = Color3.fromRGB(255, 120, 140) },
	{ name = "Reef Tank", slots = 10, income = 8, cost = 75000000, frame = Color3.fromRGB(60, 200, 160) },
	{ name = "Ocean Tank", slots = 15, income = 16, cost = 4000000000, frame = Color3.fromRGB(40, 90, 220) },
	{ name = "Royal Tank", slots = 20, income = 32, cost = 250000000000, frame = Color3.fromRGB(255, 200, 40) },
	{ name = "Atlantis Tank", slots = 28, income = 64, cost = 20000000000000, frame = Color3.fromRGB(200, 120, 255) },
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
	{ cashMinutes = 5, minCash = 1000 },
	{ cashMinutes = 10, minCash = 2500 },
	{ boost = "Money", boostMinutes = 15 },
	{ cashMinutes = 20, minCash = 6000 },
	{ boost = "Luck", boostMinutes = 15 },
	{ cashMinutes = 30, minCash = 15000 },
	{ cashMinutes = 60, minCash = 50000, potions = 1 },
}

-- Treasure Tide: every EVENT_EVERY_MINUTES the whole server gets x2 luck for EVENT_MINUTES.
Config.EVENT_EVERY_MINUTES = 60
Config.EVENT_MINUTES = 5
Config.EVENT_LUCK = 2

-- Codes players can type in the CODES box. Each works once per player.
-- Change or add codes here and share them on social media / in update notes.
-- cash, lungs, potions, boost ("Money"/"Luck") + boostMinutes
Config.Codes = {
	DEEPDIVE = { cash = 5000, text = "+$5K!" },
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
-- Paid items (Robux). Create them on create.roblox.com (see README "Selling items"),
-- then paste the numbers here. Anything left at 0 shows as "SOON" in the SHOP and
-- can't be bought. The prices are set on the Roblox website, not here.
----------------------------------------------------------------------------
Config.GamePasses = {
	DoubleCash = 2121834439, -- x2 cash forever (299 R$ suggested)
	DoubleLuck = 2122050210, -- x2 luck forever (199 R$)
	DoubleLungs = 2120550336, -- x2 Lungs from all training forever (249 R$)
	AutoTrain = 2120838041, -- trains for you while you dive or are idle (149 R$)
	BigNet = 2120814343, -- carry 18 creatures instead of 6 (99 R$)
	BiggerAquarium = 2121402427, -- +6 aquarium slots (99 R$)
	VIP = 2122062272, -- chat tag, VIP lounge, +10% luck (249 R$)
	TrainX25 = 2120849822, -- opens the x25 training station (149 R$)
	TrainX50 = 2121030256, -- opens the x50 training station (299 R$)
	TrainX100 = 2120448117, -- opens the x100 training station (599 R$)
}
Config.GamePassText = {
	DoubleCash = "2x CASH",
	DoubleLuck = "2x LUCK",
	DoubleLungs = "2x LUNGS",
	AutoTrain = "AUTO TRAIN",
	BigNet = "BIG NET",
	BiggerAquarium = "BIGGER AQUARIUM",
	VIP = "VIP",
	TrainX25 = "x25 STATION",
	TrainX50 = "x50 STATION",
	TrainX100 = "x100 STATION",
}
Config.GamePassInfo = {
	DoubleCash = "Doubles all cash you earn. Forever.",
	DoubleLuck = "Doubles your luck forever. More rare catches!",
	DoubleLungs = "Doubles the Lungs you get from training. Forever.",
	AutoTrain = "Trains your Lungs anywhere, even while you dive.",
	BigNet = "Carry 18 creatures at once instead of 6.",
	BiggerAquarium = "+6 aquarium slots, so more creatures earn.",
	VIP = "VIP chat tag, the VIP lounge and +10% luck.",
	TrainX25 = "Opens the x25 training station forever.",
	TrainX50 = "Opens the x50 training station forever.",
	TrainX100 = "Opens the x100 station forever. The strongest!",
}
Config.GamePassIcon = {
	DoubleCash = "💰", DoubleLuck = "🍀", DoubleLungs = "🫁", AutoTrain = "🤖", BigNet = "🥅",
	BiggerAquarium = "🐠", VIP = "👑", TrainX25 = "🏋", TrainX50 = "🏋", TrainX100 = "🏋",
}
Config.PASS_ORDER = { "DoubleCash", "DoubleLuck", "DoubleLungs", "AutoTrain", "BigNet", "BiggerAquarium", "VIP", "TrainX25", "TrainX50", "TrainX100" }

-- Developer products (can be bought again and again, except the Starter Pack).
-- Cash packs grow with the player: they're worth `minutes` of the player's own cash per
-- second, and never less than `minCash` x the loot multiplier of their best world.
Config.Products = {
	StarterPack = { id = 3745234120, icon = "🎁", text = "STARTER PACK", info = "Better air tank, $25K and a Luck Potion. One time only!", once = true }, -- 99 R$
	CashSmall = { id = 3745234723, icon = "💵", text = "HANDFUL OF CASH", info = "A quick boost of cash.", minutes = 15, minCash = 25000 }, -- 49 R$
	CashMedium = { id = 3745234789, icon = "💰", text = "BAG OF CASH", info = "A big bag of cash.", minutes = 60, minCash = 120000 }, -- 129 R$
	CashHuge = { id = 3745234871, icon = "🏦", text = "TREASURE VAULT", info = "A huge pile of cash. Best value!", minutes = 300, minCash = 750000 }, -- 399 R$
	LuckPotion = { id = 3745235011, icon = "🧪", text = "LUCK POTION", info = "x3 luck for 30 minutes." }, -- 49 R$
	MoneyBoost = { id = 3745234937, icon = "⏱", text = "2x CASH BOOST", info = "x2 cash for 30 minutes." }, -- 39 R$
	SkipRebirth = { id = 3745235102, icon = "⏩", text = "SKIP REBIRTH", info = "Rebirth right now, without filling your Lungs." }, -- 149 R$
	AirRefill = { id = 3745235179, icon = "🫧", text = "AIR REFILL", info = "Refill your air mid-dive and keep your loot." }, -- 25 R$
}
Config.PRODUCT_ORDER = { "StarterPack", "CashSmall", "CashMedium", "CashHuge", "MoneyBoost", "LuckPotion", "SkipRebirth", "AirRefill" }
Config.STARTER_PACK = { tank = 3, cash = 25000, potions = 1 }
Config.MONEY_BOOST_MINUTES = 30

----------------------------------------------------------------------------
-- Test codes: for trying the later worlds without grinding. They work ONLY for the
-- game's owner and inside Roblox Studio, never for normal players.
-- Set TEST_CODES_ENABLED = false to switch them off completely.
-- TESTRIVER, TESTSEA, TESTOCEAN, TESTDEEP, TESTABYSS, TESTCITY: enough rebirths, Lungs
--   and cash for that world. TESTCASH: lots of cash. TESTLUNGS: fill your Lungs.
--   TESTREBIRTH: +1 rebirth. TESTGEAR: best gear. TESTRESET: start over from zero.
----------------------------------------------------------------------------
Config.TEST_CODES_ENABLED = true
Config.TEST_WORLD_CODES = {
	TESTRIVER = "River",
	TESTSEA = "Sea",
	TESTOCEAN = "Ocean",
	TESTDEEP = "DeepOcean",
	TESTABYSS = "Abyss",
	TESTCITY = "LostCity",
}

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
