-- The worlds, in order. Each has its own water, look, creatures and treasure.
-- A world opens when you have `rebirths` rebirths AND `lungs` Lungs.
-- fullDepthLungs: Lungs needed to reach the very bottom (less Lungs = you stop higher up).
-- lootMult: how much more everything is worth here than in the Lake.
-- trainMult: not used any more (training happens at the stations in the hub, see Config.STATIONS).
--
-- Creatures (go in your aquarium, earn $/s):
--   income = base $/s, toughness = harpoon taps needed with the first harpoon,
--   minDepth = 0..1, how deep (share of the world's depth) it starts to show up,
--   shape = which placeholder model to build, length = size in studs, color,
--   optional accent (fin color) and pattern ("stripes" or "spots").
--   rare = true: a special creature that only shows up once in a while near the bottom.
-- Treasure (instant cash when you get back up):
--   value = base cash, minDepth like above, shape, color.

local Worlds = {}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Worlds.list = {
	{
		id = "Lake",
		name = "Lake",
		rebirths = 0,
		lungs = 0,
		fullDepthLungs = 1000,
		depth = 75,
		lootMult = 1,
		trainMult = 1,
		baseMeters = 0,
		waterColor = c(70, 140, 90),
		waterTransparency = 0.6,
		floor = Enum.Material.Mud,
		wall = Enum.Material.Ground,
		shore = Enum.Material.Grass,
		decor = "Lake",
		creatures = {
			{ id = "Frog", name = "Frog", income = 10, toughness = 1, minDepth = 0, shape = "frog", length = 2.5, color = c(90, 180, 70) },
			{ id = "Carp", name = "Carp", income = 20, toughness = 2, minDepth = 0.2, shape = "fish", length = 4, color = c(255, 170, 60), accent = c(255, 110, 50) },
			{ id = "Catfish", name = "Catfish", income = 40, toughness = 3, minDepth = 0.45, shape = "fish", length = 5, color = c(150, 130, 110), pattern = "spots" },
			{ id = "Pike", name = "Pike", income = 80, toughness = 5, minDepth = 0.7, shape = "eel", length = 6, color = c(120, 150, 80) },
			{ id = "Minnow", name = "Minnow", income = 10, toughness = 1, minDepth = 0, shape = "fish", length = 2, color = c(200, 215, 230) },
			{ id = "Goldfish", name = "Goldfish", income = 15, toughness = 2, minDepth = 0, shape = "fish", length = 2.5, color = c(255, 150, 30), accent = c(255, 210, 90) },
			{ id = "Bluegill", name = "Bluegill", income = 20, toughness = 2, minDepth = 0.08, shape = "fish", length = 3, color = c(70, 140, 210), accent = c(255, 170, 60), pattern = "stripes" },
			{ id = "Perch", name = "Perch", income = 30, toughness = 2, minDepth = 0.3, shape = "fish", length = 4, color = c(170, 200, 80), accent = c(240, 90, 50), pattern = "stripes" },
			{ id = "PondTurtle", name = "Pond Turtle", income = 50, toughness = 4, minDepth = 0.5, shape = "turtle", length = 4, color = c(110, 150, 70) },
			{ id = "WaterSnake", name = "Water Snake", income = 60, toughness = 4, minDepth = 0.6, shape = "eel", length = 6, color = c(70, 110, 60) },
		},
		treasures = {
			{ id = "OldBoot", name = "Old Boot", value = 50, minDepth = 0, shape = "boot", color = c(110, 80, 50) },
			{ id = "LostCoin", name = "Lost Coin", value = 100, minDepth = 0, shape = "coin", color = c(255, 200, 60) },
			{ id = "FishingLure", name = "Fishing Lure", value = 200, minDepth = 0.3, shape = "gem", color = c(255, 90, 90) },
			{ id = "SilverRing", name = "Silver Ring", value = 400, minDepth = 0.55, shape = "ring", color = c(220, 220, 235) },
			{ id = "GoldWatch", name = "Gold Watch", value = 800, minDepth = 0.8, shape = "coin", color = c(255, 215, 90) },
		},
	},
	{
		id = "River",
		name = "River",
		rebirths = 1,
		lungs = 1500,
		fullDepthLungs = 2500,
		depth = 100,
		lootMult = 20,
		trainMult = 1.5,
		baseMeters = 75,
		waterColor = c(50, 120, 190),
		waterTransparency = 0.55,
		floor = Enum.Material.Pebble,
		wall = Enum.Material.Slate,
		shore = Enum.Material.LeafyGrass,
		decor = "River",
		creatures = {
			{ id = "Trout", name = "Trout", income = 10, toughness = 2, minDepth = 0, shape = "fish", length = 3.5, color = c(190, 150, 200), pattern = "spots", accent = c(255, 140, 170) },
			{ id = "Crayfish", name = "Crayfish", income = 20, toughness = 4, minDepth = 0.2, shape = "crab", length = 3, color = c(200, 70, 50) },
			{ id = "Salmon", name = "Salmon", income = 40, toughness = 7, minDepth = 0.45, shape = "fish", length = 5, color = c(250, 130, 110), accent = c(255, 90, 90) },
			{ id = "Sturgeon", name = "Sturgeon", income = 80, toughness = 11, minDepth = 0.7, shape = "shark", length = 8, color = c(90, 100, 110) },
			{ id = "Crocodile", name = "Nile Crocodile", income = 120, toughness = 16, minDepth = 0.85, shape = "eel", length = 9, color = c(90, 120, 60), rare = true },
			{ id = "Stickleback", name = "Stickleback", income = 10, toughness = 2, minDepth = 0, shape = "fish", length = 2, color = c(150, 190, 170), accent = c(90, 200, 220) },
			{ id = "RainbowTrout", name = "Rainbow Trout", income = 15, toughness = 3, minDepth = 0.05, shape = "fish", length = 4, color = c(120, 200, 170), accent = c(255, 110, 160), pattern = "stripes" },
			{ id = "RiverCrab", name = "River Crab", income = 20, toughness = 4, minDepth = 0.1, shape = "crab", length = 2.5, color = c(150, 110, 70) },
			{ id = "Bass", name = "Bass", income = 30, toughness = 6, minDepth = 0.3, shape = "fish", length = 5, color = c(90, 150, 80), accent = c(50, 90, 50), pattern = "stripes" },
			{ id = "RiverEel", name = "River Eel", income = 50, toughness = 8, minDepth = 0.5, shape = "eel", length = 7, color = c(90, 90, 70) },
			{ id = "Piranha", name = "Piranha", income = 60, toughness = 9, minDepth = 0.6, shape = "fish", length = 3.5, color = c(110, 120, 135), accent = c(230, 50, 40), pattern = "spots" },
		},
		treasures = {
			{ id = "RiverStone", name = "Shiny Stone", value = 50, minDepth = 0, shape = "gem", color = c(150, 200, 220) },
			{ id = "GoldFlake", name = "Gold Flake", value = 100, minDepth = 0, shape = "nugget", color = c(255, 210, 70) },
			{ id = "GoldNugget", name = "Gold Nugget", value = 200, minDepth = 0.3, shape = "nugget", color = c(255, 190, 40) },
			{ id = "OldLantern", name = "Old Lantern", value = 400, minDepth = 0.55, shape = "bottle", color = c(240, 180, 80) },
			{ id = "GoldPan", name = "Prospector's Pan", value = 800, minDepth = 0.8, shape = "coin", color = c(230, 190, 90) },
		},
	},
	{
		id = "Sea",
		name = "Sea",
		rebirths = 2,
		lungs = 5000,
		fullDepthLungs = 15000,
		depth = 140,
		lootMult = 400,
		trainMult = 2,
		baseMeters = 175,
		waterColor = c(40, 170, 200),
		waterTransparency = 0.7,
		floor = Enum.Material.Sand,
		wall = Enum.Material.Sandstone,
		shore = Enum.Material.Sand,
		decor = "Sea",
		creatures = {
			{ id = "Clownfish", name = "Clownfish", income = 10, toughness = 5, minDepth = 0, shape = "fish", length = 2.5, color = c(255, 130, 30), pattern = "stripes", accent = c(255, 100, 20) },
			{ id = "Crab", name = "Crab", income = 20, toughness = 9, minDepth = 0.2, shape = "crab", length = 3, color = c(230, 70, 50) },
			{ id = "Seahorse", name = "Seahorse", income = 40, toughness = 14, minDepth = 0.45, shape = "seahorse", length = 3, color = c(255, 200, 80) },
			{ id = "SeaTurtle", name = "Sea Turtle", income = 80, toughness = 24, minDepth = 0.7, shape = "turtle", length = 6, color = c(80, 160, 90) },
			{ id = "Lobster", name = "Lobster", income = 120, toughness = 30, minDepth = 0.85, shape = "crab", length = 4, color = c(220, 50, 40), rare = true },
			{ id = "BlueTang", name = "Blue Tang", income = 10, toughness = 5, minDepth = 0, shape = "fish", length = 2.5, color = c(40, 110, 240), accent = c(255, 220, 50) },
			{ id = "Angelfish", name = "Angelfish", income = 15, toughness = 7, minDepth = 0.05, shape = "fish", length = 3, color = c(255, 225, 70), accent = c(60, 90, 220), pattern = "stripes" },
			{ id = "MoonJelly", name = "Moon Jelly", income = 20, toughness = 9, minDepth = 0.15, shape = "jelly", length = 3, color = c(230, 200, 255) },
			{ id = "Pufferfish", name = "Pufferfish", income = 30, toughness = 12, minDepth = 0.3, shape = "fish", length = 3, color = c(250, 220, 110), accent = c(160, 110, 50), pattern = "spots" },
			{ id = "Stingray", name = "Stingray", income = 50, toughness = 17, minDepth = 0.5, shape = "ray", length = 6, color = c(150, 140, 170) },
			{ id = "Squid", name = "Squid", income = 60, toughness = 19, minDepth = 0.6, shape = "squid", length = 5, color = c(255, 140, 170) },
			{ id = "ReefShark", name = "Reef Shark", income = 100, toughness = 30, minDepth = 0.8, shape = "shark", length = 8, color = c(140, 160, 175) },
		},
		treasures = {
			{ id = "Starfish", name = "Starfish", value = 50, minDepth = 0, shape = "star", color = c(255, 140, 90) },
			{ id = "Pearl", name = "Pearl", value = 100, minDepth = 0, shape = "pearl", color = c(245, 245, 255) },
			{ id = "NoteBottle", name = "Bottle with a Note", value = 200, minDepth = 0.3, shape = "bottle", color = c(120, 220, 160) },
			{ id = "CoralGem", name = "Coral Gem", value = 400, minDepth = 0.55, shape = "gem", color = c(255, 110, 160) },
			{ id = "Compass", name = "Sunken Compass", value = 800, minDepth = 0.8, shape = "coin", color = c(210, 170, 90) },
		},
	},
	{
		id = "Ocean",
		name = "Ocean",
		rebirths = 4,
		lungs = 30000,
		fullDepthLungs = 100000,
		depth = 190,
		lootMult = 8000,
		trainMult = 4,
		baseMeters = 315,
		waterColor = c(20, 90, 170),
		waterTransparency = 0.6,
		floor = Enum.Material.Sand,
		wall = Enum.Material.Rock,
		shore = Enum.Material.Sand,
		decor = "Ocean",
		creatures = {
			{ id = "Tuna", name = "Tuna", income = 10, toughness = 11, minDepth = 0, shape = "fish", length = 5, color = c(70, 110, 190), accent = c(255, 220, 60) },
			{ id = "Octopus", name = "Octopus", income = 20, toughness = 21, minDepth = 0.2, shape = "octopus", length = 4, color = c(200, 80, 120) },
			{ id = "Swordfish", name = "Swordfish", income = 40, toughness = 32, minDepth = 0.45, shape = "swordfish", length = 7, color = c(90, 120, 170) },
			{ id = "Shark", name = "Shark", income = 80, toughness = 53, minDepth = 0.7, shape = "shark", length = 10, color = c(120, 130, 145) },
			{ id = "WhaleShark", name = "Whale Shark", income = 120, toughness = 70, minDepth = 0.8, shape = "shark", length = 14, color = c(70, 100, 140), pattern = "spots", rare = true },
			{ id = "Orca", name = "Orca", income = 160, toughness = 85, minDepth = 0.85, shape = "shark", length = 14, color = c(30, 30, 40), rare = true },
			{ id = "BlueWhale", name = "Blue Whale", income = 240, toughness = 110, minDepth = 0.92, shape = "shark", length = 20, color = c(80, 120, 190), rare = true },
			{ id = "Mackerel", name = "Mackerel", income = 10, toughness = 11, minDepth = 0, shape = "fish", length = 3.5, color = c(90, 170, 190), accent = c(40, 90, 120), pattern = "stripes" },
			{ id = "FlyingFish", name = "Flying Fish", income = 15, toughness = 16, minDepth = 0.05, shape = "fish", length = 3.5, color = c(110, 170, 255), accent = c(230, 240, 255) },
			{ id = "Leatherback", name = "Leatherback Turtle", income = 30, toughness = 26, minDepth = 0.3, shape = "turtle", length = 7, color = c(60, 80, 100) },
			{ id = "MantaRay", name = "Manta Ray", income = 50, toughness = 38, minDepth = 0.5, shape = "ray", length = 11, color = c(50, 60, 90) },
			{ id = "Marlin", name = "Blue Marlin", income = 60, toughness = 42, minDepth = 0.6, shape = "swordfish", length = 9, color = c(40, 90, 200) },
			{ id = "Hammerhead", name = "Hammerhead Shark", income = 100, toughness = 66, minDepth = 0.78, shape = "shark", length = 11, color = c(150, 150, 140) },
		},
		treasures = {
			{ id = "Doubloon", name = "Doubloon", value = 50, minDepth = 0, shape = "coin", color = c(255, 205, 50) },
			{ id = "ShipBell", name = "Ship's Bell", value = 100, minDepth = 0, shape = "bell", color = c(220, 170, 70) },
			{ id = "Spyglass", name = "Spyglass", value = 200, minDepth = 0.3, shape = "bottle", color = c(160, 120, 70) },
			{ id = "PirateChest", name = "Pirate Chest", value = 400, minDepth = 0.55, shape = "chest", color = c(140, 90, 40) },
			{ id = "GoldAnchor", name = "Golden Anchor", value = 800, minDepth = 0.8, shape = "anchor", color = c(255, 215, 60) },
		},
	},
	{
		id = "DeepOcean",
		name = "Deep Ocean",
		rebirths = 6,
		lungs = 200000,
		fullDepthLungs = 600000,
		depth = 240,
		lootMult = 160000,
		trainMult = 6,
		baseMeters = 700,
		waterColor = c(10, 30, 70),
		waterTransparency = 0.5,
		floor = Enum.Material.Basalt,
		wall = Enum.Material.Basalt,
		shore = Enum.Material.Rock,
		decor = "DeepOcean",
		creatures = {
			{ id = "Jellyfish", name = "Glow Jellyfish", income = 10, toughness = 24, minDepth = 0, shape = "jelly", length = 3, color = c(120, 220, 255), glow = true },
			{ id = "Anglerfish", name = "Anglerfish", income = 20, toughness = 46, minDepth = 0.2, shape = "angler", length = 4, color = c(60, 50, 70), glow = true },
			{ id = "GulperEel", name = "Gulper Eel", income = 40, toughness = 70, minDepth = 0.45, shape = "eel", length = 8, color = c(40, 40, 60) },
			{ id = "GiantSquid", name = "Giant Squid", income = 80, toughness = 117, minDepth = 0.7, shape = "squid", length = 12, color = c(190, 60, 60) },
			{ id = "SpermWhale", name = "Sperm Whale", income = 160, toughness = 160, minDepth = 0.88, shape = "shark", length = 18, color = c(110, 110, 125), rare = true },
			{ id = "Lanternfish", name = "Lanternfish", income = 10, toughness = 24, minDepth = 0, shape = "fish", length = 2.5, color = c(90, 120, 200), accent = c(160, 255, 230), glow = true },
			{ id = "CombJelly", name = "Comb Jelly", income = 15, toughness = 35, minDepth = 0.05, shape = "jelly", length = 2.5, color = c(255, 150, 230), glow = true },
			{ id = "Viperfish", name = "Viperfish", income = 30, toughness = 58, minDepth = 0.3, shape = "eel", length = 5, color = c(40, 70, 90) },
			{ id = "VampireSquid", name = "Vampire Squid", income = 50, toughness = 84, minDepth = 0.5, shape = "squid", length = 6, color = c(120, 30, 50) },
			{ id = "DumboOctopus", name = "Dumbo Octopus", income = 60, toughness = 94, minDepth = 0.6, shape = "octopus", length = 4, color = c(255, 170, 130) },
			{ id = "GoblinShark", name = "Goblin Shark", income = 100, toughness = 146, minDepth = 0.8, shape = "shark", length = 11, color = c(220, 170, 180) },
		},
		treasures = {
			{ id = "GlowCrystal", name = "Glow Crystal", value = 50, minDepth = 0, shape = "crystal", color = c(110, 230, 255) },
			{ id = "DeepPearl", name = "Black Pearl", value = 100, minDepth = 0, shape = "pearl", color = c(60, 50, 80) },
			{ id = "SubPart", name = "Lost Sub Part", value = 200, minDepth = 0.3, shape = "bottle", color = c(240, 200, 60) },
			{ id = "CrystalCluster", name = "Crystal Cluster", value = 400, minDepth = 0.55, shape = "crystal", color = c(170, 120, 255) },
			{ id = "AbyssOrb", name = "Abyssal Orb", value = 800, minDepth = 0.8, shape = "pearl", color = c(80, 255, 200) },
		},
	},
	{
		id = "Abyss",
		name = "Abyss",
		rebirths = 8,
		lungs = 1000000,
		fullDepthLungs = 4000000,
		depth = 290,
		lootMult = 3200000,
		trainMult = 8,
		baseMeters = 1500,
		waterColor = c(40, 10, 10),
		waterTransparency = 0.45,
		floor = Enum.Material.CrackedLava,
		wall = Enum.Material.Basalt,
		shore = Enum.Material.Basalt,
		decor = "Abyss",
		creatures = {
			{ id = "LavaEel", name = "Lava Eel", income = 10, toughness = 53, minDepth = 0, shape = "eel", length = 7, color = c(255, 90, 20), glow = true },
			{ id = "FireCrab", name = "Fire Crab", income = 20, toughness = 101, minDepth = 0.2, shape = "crab", length = 4, color = c(255, 60, 30), glow = true },
			{ id = "MagmaRay", name = "Magma Ray", income = 40, toughness = 155, minDepth = 0.45, shape = "ray", length = 8, color = c(120, 30, 20), glow = true },
			{ id = "SeaDragon", name = "Sea Dragon", income = 80, toughness = 258, minDepth = 0.7, shape = "dragon", length = 14, color = c(200, 40, 40), glow = true },
			{ id = "EmberFish", name = "Ember Fish", income = 10, toughness = 53, minDepth = 0, shape = "fish", length = 3, color = c(255, 150, 40), accent = c(255, 230, 90), glow = true },
			{ id = "CinderJelly", name = "Cinder Jelly", income = 15, toughness = 77, minDepth = 0.05, shape = "jelly", length = 3, color = c(255, 110, 60), glow = true },
			{ id = "LavaTurtle", name = "Lava Turtle", income = 30, toughness = 128, minDepth = 0.3, shape = "turtle", length = 6, color = c(90, 40, 30) },
			{ id = "AshShark", name = "Ash Shark", income = 50, toughness = 186, minDepth = 0.55, shape = "shark", length = 10, color = c(70, 60, 65) },
			{ id = "InfernoSquid", name = "Inferno Squid", income = 60, toughness = 206, minDepth = 0.6, shape = "squid", length = 9, color = c(255, 80, 30) },
			{ id = "MagmaOctopus", name = "Magma Octopus", income = 100, toughness = 322, minDepth = 0.8, shape = "octopus", length = 7, color = c(200, 50, 20) },
		},
		treasures = {
			{ id = "Obsidian", name = "Obsidian", value = 50, minDepth = 0, shape = "crystal", color = c(30, 25, 35) },
			{ id = "MagmaGem", name = "Magma Gem", value = 100, minDepth = 0, shape = "gem", color = c(255, 80, 20) },
			{ id = "FireOpal", name = "Fire Opal", value = 200, minDepth = 0.3, shape = "pearl", color = c(255, 140, 60) },
			{ id = "DragonScale", name = "Dragon Scale", value = 400, minDepth = 0.55, shape = "shell", color = c(220, 40, 40) },
			{ id = "VolcanoHeart", name = "Volcano Heart", value = 800, minDepth = 0.8, shape = "crystal", color = c(255, 50, 0) },
		},
	},
	{
		id = "LostCity",
		name = "Lost City",
		rebirths = 10,
		lungs = 5000000,
		fullDepthLungs = 25000000,
		depth = 330,
		lootMult = 64000000,
		trainMult = 10,
		baseMeters = 3000,
		waterColor = c(30, 160, 150),
		waterTransparency = 0.65,
		floor = Enum.Material.Limestone,
		wall = Enum.Material.Sandstone,
		shore = Enum.Material.Pavement,
		decor = "LostCity",
		creatures = {
			{ id = "GoldenSeahorse", name = "Golden Seahorse", income = 10, toughness = 117, minDepth = 0, shape = "seahorse", length = 3.5, color = c(255, 210, 60), glow = true },
			{ id = "TempleFish", name = "Temple Fish", income = 20, toughness = 222, minDepth = 0.2, shape = "fish", length = 5, color = c(60, 220, 200), pattern = "spots", accent = c(255, 210, 60) },
			{ id = "Leviathan", name = "Leviathan", income = 40, toughness = 340, minDepth = 0.45, shape = "dragon", length = 16, color = c(40, 120, 160) },
			{ id = "Kraken", name = "Kraken", income = 80, toughness = 566, minDepth = 0.7, shape = "squid", length = 18, color = c(120, 40, 140) },
			{ id = "PearlFish", name = "Pearl Fish", income = 10, toughness = 117, minDepth = 0, shape = "fish", length = 3, color = c(240, 240, 255), accent = c(255, 180, 220), glow = true },
			{ id = "CrystalJelly", name = "Crystal Jelly", income = 15, toughness = 170, minDepth = 0.05, shape = "jelly", length = 3, color = c(140, 255, 240), glow = true },
			{ id = "RoyalTurtle", name = "Royal Turtle", income = 30, toughness = 281, minDepth = 0.3, shape = "turtle", length = 7, color = c(60, 170, 150) },
			{ id = "GuardianRay", name = "Guardian Ray", income = 50, toughness = 408, minDepth = 0.5, shape = "ray", length = 10, color = c(90, 120, 220) },
			{ id = "TridentFish", name = "Trident Fish", income = 60, toughness = 453, minDepth = 0.6, shape = "swordfish", length = 9, color = c(255, 210, 90) },
			{ id = "GoldenShark", name = "Golden Shark", income = 100, toughness = 708, minDepth = 0.8, shape = "shark", length = 12, color = c(255, 200, 50) },
		},
		treasures = {
			{ id = "MermaidRelic", name = "Mermaid Relic", value = 50, minDepth = 0, shape = "shell", color = c(130, 255, 220) },
			{ id = "GoldenStatue", name = "Golden Statue", value = 100, minDepth = 0, shape = "statue", color = c(255, 205, 60) },
			{ id = "Trident", name = "Trident", value = 200, minDepth = 0.3, shape = "trident", color = c(255, 220, 100) },
			{ id = "RoyalCrown", name = "Royal Crown", value = 400, minDepth = 0.55, shape = "crown", color = c(255, 200, 40) },
			{ id = "AtlantisOrb", name = "Atlantis Orb", value = 800, minDepth = 0.8, shape = "pearl", color = c(90, 255, 255) },
		},
	},
}

Worlds.byId = {}
for index, world in Worlds.list do
	world.index = index
	Worlds.byId[world.id] = world
	for _, creature in world.creatures do
		creature.world = world.id
	end
	for _, treasure in world.treasures do
		treasure.world = world.id
	end
end

-- Every creature by id (for the aquarium and the collection book).
Worlds.creatures = {}
Worlds.treasures = {}
for _, world in Worlds.list do
	for _, creature in world.creatures do
		Worlds.creatures[creature.id] = creature
	end
	for _, treasure in world.treasures do
		Worlds.treasures[treasure.id] = treasure
	end
end

function Worlds.get(id: string)
	return Worlds.byId[id]
end

-- Where a world sits on the map (its water is centered here, the surface at WATER_LEVEL).
function Worlds.center(world, config): Vector3
	return Vector3.new(world.index * config.WORLD_SPACING, config.WATER_LEVEL, 0)
end

-- Can a player with these stats go to this world?
function Worlds.canEnter(world, rebirths: number, lungs: number, highestLungs: number?): boolean
	if rebirths < world.rebirths then
		return false
	end
	-- once you've had enough Lungs for a world in this rebirth, it stays open
	return math.max(lungs, highestLungs or 0) >= world.lungs
end

return Worlds
