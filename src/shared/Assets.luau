-- Real 3D models from the Roblox Creator Store (https://create.roblox.com/store/category/3d).
--
-- HOW TO USE A MODEL:
--   1. Open the model's page in the Creator Store and click "Get" (with the SAME Roblox
--      account that owns the game, or the game can't load it).
--   2. Copy the number from the page address: create.roblox.com/store/asset/1234567890/... -> 1234567890
--   3. Paste it next to the right name below and save. Leave 0 to keep the built-in placeholder.
--
-- Another way: in Studio, drag a model into ServerStorage, put it inside a Folder called
-- "Models", and rename it to one of the names below (for example "Shark"). Save the place.
--
-- SAFETY: some free models hide scripts that can wreck or hijack your game. The game deletes
-- every script inside these models before using them, but still prefer models with no scripts
-- or from verified creators (blue check mark).
--
-- Creatures and treasure are resized automatically, so any size of model works.

local Assets = {}

Assets.Ids = {
	-- Lake
	Frog = 0,
	Carp = 0,
	Catfish = 0,
	Pike = 0,
	OldBoot = 0,
	LostCoin = 0,
	FishingLure = 0,
	SilverRing = 0,
	GoldWatch = 0,
	-- River
	Trout = 0,
	Crayfish = 0,
	Salmon = 0,
	Sturgeon = 0,
	RiverStone = 0,
	GoldFlake = 0,
	GoldNugget = 0,
	OldLantern = 0,
	GoldPan = 0,
	-- Sea
	Clownfish = 0,
	Crab = 0,
	Seahorse = 0,
	SeaTurtle = 107316882966610,
	Starfish = 103398283852541,
	Pearl = 0,
	NoteBottle = 0,
	CoralGem = 0,
	Compass = 0,
	-- Ocean
	Tuna = 0,
	Octopus = 0,
	Swordfish = 0,
	Shark = 0,
	Doubloon = 0,
	ShipBell = 0,
	Spyglass = 0,
	PirateChest = 0,
	GoldAnchor = 0,
	-- Deep Ocean
	Jellyfish = 0,
	Anglerfish = 0,
	GulperEel = 0,
	GiantSquid = 0,
	GlowCrystal = 0,
	DeepPearl = 0,
	SubPart = 0,
	CrystalCluster = 0,
	AbyssOrb = 0,
	-- Abyss
	LavaEel = 0,
	FireCrab = 0,
	MagmaRay = 0,
	SeaDragon = 0,
	Obsidian = 0,
	MagmaGem = 0,
	FireOpal = 0,
	DragonScale = 0,
	VolcanoHeart = 0,
	-- Lost City
	GoldenSeahorse = 0,
	TempleFish = 0,
	Leviathan = 0,
	Kraken = 0,
	MermaidRelic = 0,
	GoldenStatue = 0,
	Trident = 0,
	RoyalCrown = 0,
	AtlantisOrb = 0,

	-- Scenery (placed on the sea floor / shore of each world)
	Reeds = 0, -- Lake
	Pier = 0, -- Lake (the wooden dock you dive from)
	Rock = 0, -- River
	Waterfall = 0, -- River
	Coral = 0, -- Sea
	Kelp = 0, -- Ocean
	Shipwreck = 0, -- Ocean
	GlowPlant = 0, -- Deep Ocean
	LavaRock = 0, -- Abyss
	TempleRuin = 0, -- Lost City
	Statue = 0, -- Lost City
	PalmTree = 0, -- hub island

	-- Trainers (gear you buy in the shop; models here are optional)
	Bucket = 0,
	Bathtub = 0,
	SwimmingPool = 0,

	-- Player gear (worn while diving)
	ScubaTank = 0,
	Harpoon = 0,
}

-- How big each scenery model should end up (longest side, in studs).
Assets.SceneryLength = {
	Reeds = 6,
	Pier = 40,
	Rock = 14,
	Waterfall = 40,
	Coral = 8,
	Kelp = 30,
	Shipwreck = 60,
	GlowPlant = 8,
	LavaRock = 16,
	TempleRuin = 40,
	Statue = 18,
	PalmTree = 24,
	Bucket = 4,
	Bathtub = 8,
	SwimmingPool = 20,
	ScubaTank = 2.5,
	Harpoon = 5,
}

return Assets
