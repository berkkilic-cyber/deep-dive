-- Builds the whole map from code, so the game runs in a brand new empty place:
--   * the hub island: spawn, aquarium plots, shop, training area, portals to every world,
--     leaderboards, the VIP lounge and the aquarium gallery
--   * every world: a big basin of Roblox Terrain water with a shore, a dock to dive from,
--     decorations (see Decor.luau)
-- Real models from Shared/Assets.luau are used where they're set up; otherwise placeholders.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Format = require(ReplicatedStorage.Shared.Format)
local Build = require(script.Parent.Build)
local Decor = require(script.Parent.Decor)

local WorldBuilder = {}

local HUB_TOP = 2 -- the hub's ground surface height
local SHORE_TOP = 2

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- The training area: 8 stations side by side (see Config.STATIONS). Stand on one to train.
local function trainingArea(parent: Instance, result)
	local area = folder("TrainingArea", parent)
	-- right next to the spawn: the free x1 station is the closest one, the rest go west
	local z = 66
	local spacing = 13
	local firstX = 14
	local midX = firstX - (#Config.STATIONS - 1) * spacing / 2
	result.stations = {}
	Build.sign(area, "🏋 TRAINING AREA 🏋", CFrame.new(midX, HUB_TOP + 22, z + 10) * CFrame.Angles(0, 0, 0), Vector2.new(44, 8), Color3.fromRGB(20, 90, 160), Color3.fromRGB(255, 230, 90))
	-- a landmark you can see from anywhere in the hub: floating name + two light beams
	local beacon = Build.part({ Name = "Beacon", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(midX, HUB_TOP + 34, z + 6), Transparency = 1, CanCollide = false, Parent = area })
	Build.label(beacon, "🏋 TRAINING 🏋", { offsetY = 0, size = UDim2.fromOffset(340, 70), color = Color3.fromRGB(255, 230, 90), maxDistance = 600 })
	for _, side in { -1, 1 } do
		Build.part({ Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(90, 2.5, 2.5), CFrame = CFrame.new(midX + side * (#Config.STATIONS / 2 * spacing + 4), HUB_TOP + 45, z + 6) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(90, 220, 255), Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false, CastShadow = false, Parent = area })
	end
	-- a bright path from the spawn to the stations
	-- (it leads to the FREE x1 station at the left end of the row, not to the locked ones)
	local from, to = Vector3.new(36, HUB_TOP + 0.1, 48), Vector3.new(firstX, HUB_TOP + 0.1, z - 8)
	local steps = 5
	for i = 0, steps do
		local p = from:Lerp(to, i / steps)
		Build.part({ Name = "Path", Size = Vector3.new(6, 0.2, 3.4), CFrame = CFrame.lookAt(p, p + (to - from)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(255, 230, 90), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Parent = area })
	end
	local startHere = Build.part({ Name = "StartHere", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(firstX, HUB_TOP + 17, z), Transparency = 1, CanCollide = false, Parent = area })
	Build.label(startHere, "⬇ START HERE ⬇", { offsetY = 0, size = UDim2.fromOffset(260, 60), color = Color3.fromRGB(140, 255, 180), maxDistance = 250 })
	local tiers = {
		Color3.fromRGB(90, 200, 255), Color3.fromRGB(90, 230, 140), Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 150, 60),
		Color3.fromRGB(255, 90, 120), Color3.fromRGB(200, 100, 255), Color3.fromRGB(120, 90, 255), Color3.fromRGB(255, 215, 0),
	}
	for i, station in Config.STATIONS do
		local x = firstX - (i - 1) * spacing
		local color = tiers[i] or Color3.new(1, 1, 1)
		local model = Instance.new("Model")
		model.Name = "Station" .. i
		local base = Build.part({ Name = "Base", Size = Vector3.new(12, 1, 12), CFrame = CFrame.new(x, HUB_TOP + 0.5, z), Color = Color3.fromRGB(40, 45, 60), Material = Enum.Material.Metal, Parent = model })
		local pad = Build.part({ Name = "Pad", Size = Vector3.new(9, 0.3, 9), CFrame = CFrame.new(x, HUB_TOP + 1.15, z), Color = color, Material = Enum.Material.Neon, Parent = model })
		model.PrimaryPart = pad
		for _, side in { -1, 1 } do
			Build.part({ Size = Vector3.new(1, 13, 1), CFrame = CFrame.new(x + side * 5.5, HUB_TOP + 7, z + 5.5), Color = Color3.fromRGB(60, 60, 75), Material = Enum.Material.Metal, Parent = model })
		end
		local need = if station.pass then "R$ PASS" elseif station.rebirths > 0 then ("%d Rebirths"):format(station.rebirths) else "FREE"
		Build.sign(model, ("x%d\n%s"):format(station.mult, need), CFrame.new(x, HUB_TOP + 11, z + 5.5), Vector2.new(12, 5), Color3.fromRGB(20, 30, 50), color)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Parent = pad
		model:SetAttribute("Mult", station.mult)
		model:SetAttribute("Rebirths", station.rebirths or 0)
		model:SetAttribute("Pass", station.pass or "")
		model:SetAttribute("Index", i)
		model.Parent = area
		local _ = base
		table.insert(result.stations, { index = i, position = pad.Position, mult = station.mult, rebirths = station.rebirths or 0, pass = station.pass })
	end
end

local function portal(parent: Instance, cframe: CFrame, text: string, color: Color3, target: string)
	local model = Instance.new("Model")
	model.Name = "Portal_" .. target
	for _, side in { -1, 1 } do
		Build.part({ Size = Vector3.new(2, 14, 2), CFrame = cframe * CFrame.new(side * 6, 7, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Slate, Parent = model })
	end
	Build.part({ Size = Vector3.new(14, 2, 2), CFrame = cframe * CFrame.new(0, 14, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Slate, Parent = model })
	local field = Build.part({
		Name = "Field",
		Size = Vector3.new(10, 12, 0.6),
		CFrame = cframe * CFrame.new(0, 7, 0),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
		Parent = model,
	})
	field:SetAttribute("Target", target)
	model.PrimaryPart = field
	-- a solid sign on top (not a floating label, so neighbouring portals never overlap), readable from both sides
	local sign = Build.sign(model, text, cframe * CFrame.new(0, 18.5, 0), Vector2.new(16, 7), Color3.fromRGB(20, 30, 50), color:Lerp(Color3.new(1, 1, 1), 0.5))
	sign.Name = "PortalSign"
	local front = sign:FindFirstChildOfClass("SurfaceGui")
	if front then
		local back = front:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = sign
	end
	model.Parent = parent
	return field
end

----------------------------------------------------------------------------
-- The hub island
----------------------------------------------------------------------------
local function buildHub(root: Folder, result)
	local hub = folder("Hub", root)
	local size = Config.HUB_SIZE
	local terrain = workspace.Terrain

	-- the sea around the island (just for looks; diving only counts in the worlds)
	terrain:FillBlock(CFrame.new(0, -9, 0), Vector3.new(size + 300, 18, size + 300), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(0, -22, 0), Vector3.new(size + 320, 8, size + 320), Enum.Material.Sand)

	Build.part({
		Name = "Ground",
		Size = Vector3.new(size, 10, size),
		CFrame = CFrame.new(0, HUB_TOP - 5, 0),
		Color = Color3.fromRGB(110, 190, 90),
		Material = Enum.Material.Grass,
		Parent = hub,
	})
	Build.part({
		Name = "Beach",
		Size = Vector3.new(size + 16, 9, size + 16),
		CFrame = CFrame.new(0, HUB_TOP - 5.6, 0),
		Color = Color3.fromRGB(240, 220, 160),
		Material = Enum.Material.Sand,
		Parent = hub,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(40, HUB_TOP + 0.5, 40)
	spawn.Color = Color3.fromRGB(80, 200, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.3
	spawn.Duration = 0
	spawn.Parent = hub
	result.hubSpawn = CFrame.new(40, HUB_TOP + 4, 40)

	Build.sign(hub, Config.Text.GameName:upper(), CFrame.new(0, HUB_TOP + 30, -72) * CFrame.Angles(0, math.pi, 0), Vector2.new(40, 10), Color3.fromRGB(20, 90, 160), Color3.fromRGB(255, 230, 90))

	-- aquarium plots, side by side along the north edge
	local plots = folder("Plots", hub)
	result.plots = {}
	local count = Config.MAX_PLAYERS
	local spacing = 29
	for i = 1, count do
		local x = (i - (count + 1) / 2) * spacing
		local base = CFrame.new(x, HUB_TOP, -50)
		local model = Instance.new("Model")
		model.Name = "Plot" .. i
		local floor = Build.part({ Name = "Base", Size = Vector3.new(28, 1, 26), CFrame = base * CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(70, 90, 120), Material = Enum.Material.WoodPlanks, Parent = model })
		model.PrimaryPart = floor
		local tankCenter = base * CFrame.new(0, 8, -2)
		local tankSize = Vector3.new(24, 13, 16)
		-- glass walls, a sandy bottom and a frame
		Build.part({ Name = "Sand", Size = Vector3.new(tankSize.X, 1, tankSize.Z), CFrame = tankCenter * CFrame.new(0, -tankSize.Y / 2 + 0.5, 0), Color = Color3.fromRGB(240, 220, 160), Material = Enum.Material.Sand, Parent = model })
		Build.part({ Name = "Stand", Size = Vector3.new(tankSize.X + 1, 1.5, tankSize.Z + 1), CFrame = tankCenter * CFrame.new(0, -tankSize.Y / 2 - 0.25, 0), Color = Color3.fromRGB(40, 40, 50), Parent = model })
		Build.part({
			Name = "Glass",
			Size = tankSize,
			CFrame = tankCenter,
			Color = Color3.fromRGB(120, 200, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.7,
			Reflectance = 0.1,
			CanCollide = true,
			CastShadow = false,
			Parent = model,
		})
		Build.part({ Name = "Lid", Size = Vector3.new(tankSize.X + 1, 0.6, tankSize.Z + 1), CFrame = tankCenter * CFrame.new(0, tankSize.Y / 2 + 0.3, 0), Color = Color3.fromRGB(40, 40, 50), Parent = model })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(120, 220, 255)
		light.Range = 20
		light.Parent = floor
		-- blue water inside, and a chunky frame on every edge, so it reads as a tank from far away
		Build.part({ Name = "Water", Size = tankSize - Vector3.new(0.6, 1.4, 0.6), CFrame = tankCenter * CFrame.new(0, -0.4, 0), Color = Color3.fromRGB(60, 160, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0.78, CanCollide = false, CanQuery = false, CastShadow = false, Parent = model })
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				Build.part({ Name = "Stand", Size = Vector3.new(1, tankSize.Y, 1), CFrame = tankCenter * CFrame.new(sx * tankSize.X / 2, 0, sz * tankSize.Z / 2), Color = Color3.fromRGB(40, 40, 50), Parent = model })
			end
		end
		local signPost = Build.part({ Name = "SignPost", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = tankCenter * CFrame.new(0, tankSize.Y / 2 + 1, 0), Parent = model })
		model:SetAttribute("OwnerUserId", 0)
		model.Parent = plots
		table.insert(result.plots, {
			model = model,
			tankCenter = tankCenter,
			tankSize = tankSize - Vector3.new(3, 3, 3),
			signPost = signPost,
			index = i,
		})
	end

	-- the training area and the shop
	trainingArea(hub, result)

	local shop = Build.part({ Name = "ShopStall", Size = Vector3.new(18, 1, 12), CFrame = CFrame.new(45, HUB_TOP + 0.5, 20), Color = Color3.fromRGB(240, 200, 90), Material = Enum.Material.WoodPlanks, Parent = hub })
	Build.part({ Size = Vector3.new(20, 1, 14), CFrame = CFrame.new(45, HUB_TOP + 12, 20), Color = Color3.fromRGB(230, 80, 80), Parent = hub })
	for _, x in { -8, 8 } do
		for _, z in { -5, 5 } do
			Build.part({ Size = Vector3.new(1, 11, 1), CFrame = CFrame.new(45 + x, HUB_TOP + 6, 20 + z), Color = Color3.fromRGB(150, 100, 60), Parent = hub })
		end
	end
	Build.sign(hub, "DIVE SHOP", CFrame.new(45, HUB_TOP + 14, 27.2) * CFrame.Angles(0, math.pi, 0), Vector2.new(16, 4), Color3.fromRGB(230, 80, 80))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = "Open shop"
	prompt.ObjectText = "Dive Shop"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = shop
	shop:SetAttribute("Opens", "Shop")

	-- portals to every world along the east edge
	local portals = folder("Portals", hub)
	for i, world in Worlds.list do
		-- the Lake (the first world) is the closest portal to the spawn
		local z = 20 + (i - 1) * 16
		local cf = CFrame.new(size / 2 - 30, HUB_TOP, z) * CFrame.Angles(0, math.pi / 2, 0)
		local need = if world.rebirths == 0 and world.lungs == 0
			then "START HERE!"
			else ("%d Rebirth%s\n%s Lungs"):format(world.rebirths, if world.rebirths == 1 then "" else "s", Format.number(world.lungs))
		portal(portals, cf, ("%s\n%s"):format(world.name:upper(), need), world.waterColor:Lerp(Color3.new(1, 1, 1), 0.3), world.id)
	end
	Build.sign(hub, "WORLDS  >", CFrame.new(size / 2 - 44, HUB_TOP + 4, 2) * CFrame.Angles(0, math.pi / 2, 0), Vector2.new(14, 4), Color3.fromRGB(30, 120, 80))

	-- leaderboards along the south edge
	result.boards = {}
	local boards = folder("Leaderboards", hub)
	local names = { "Deepest", "Rebirths", "Richest", "Liked" }
	for i, name in names do
		local x = (i - 2.5) * 34
		local board = Build.part({
			Name = name,
			Size = Vector3.new(28, 20, 1),
			CFrame = CFrame.new(x, HUB_TOP + 11, size / 2 - 10),
			Color = Color3.fromRGB(25, 30, 50),
			Parent = boards,
		})
		for _, side in { -1, 1 } do
			Build.part({ Size = Vector3.new(1, 11, 1), CFrame = CFrame.new(x + side * 12, HUB_TOP + 0.5, size / 2 - 10), Color = Color3.fromRGB(60, 60, 70), Parent = boards })
		end
		result.boards[name] = board
	end

	-- VIP lounge (west side): only VIPs can walk through its door
	local vip = folder("VIPLounge", hub)
	local vx, vz = -size / 2 + 26, -10
	Build.part({ Name = "GoldFloor", Size = Vector3.new(44, 0.4, 50), CFrame = CFrame.new(vx, HUB_TOP + 0.2, vz), Color = Color3.fromRGB(255, 210, 80), Material = Enum.Material.Marble, Parent = vip })
	local wallColor = Color3.fromRGB(60, 30, 90)
	Build.part({ Size = Vector3.new(44, 12, 1), CFrame = CFrame.new(vx, HUB_TOP + 6, vz - 25), Color = wallColor, Parent = vip })
	Build.part({ Size = Vector3.new(44, 12, 1), CFrame = CFrame.new(vx, HUB_TOP + 6, vz + 25), Color = wallColor, Parent = vip })
	Build.part({ Size = Vector3.new(1, 12, 50), CFrame = CFrame.new(vx - 22, HUB_TOP + 6, vz), Color = wallColor, Parent = vip })
	Build.part({ Size = Vector3.new(1, 12, 19), CFrame = CFrame.new(vx + 22, HUB_TOP + 6, vz - 15.5), Color = wallColor, Parent = vip })
	Build.part({ Size = Vector3.new(1, 12, 19), CFrame = CFrame.new(vx + 22, HUB_TOP + 6, vz + 15.5), Color = wallColor, Parent = vip })
	local door = Build.part({
		Name = "VIPDoor",
		Size = Vector3.new(1, 12, 12),
		CFrame = CFrame.new(vx + 22, HUB_TOP + 6, vz),
		Color = Color3.fromRGB(255, 200, 40),
		Material = Enum.Material.ForceField,
		Transparency = 0.2,
		Parent = vip,
	})
	result.vipDoor = door
	Build.sign(vip, "VIP LOUNGE", CFrame.new(vx + 22.8, HUB_TOP + 15, vz) * CFrame.Angles(0, -math.pi / 2, 0), Vector2.new(16, 4), Color3.fromRGB(60, 30, 90), Color3.fromRGB(255, 215, 80))
	result.vipArea = { center = Vector3.new(vx, HUB_TOP, vz), size = Vector3.new(44, 20, 50) }

	-- the aquarium gallery: visited aquariums appear on this stage
	local gallery = folder("Gallery", hub)
	local gx, gz = -size / 2 + 40, size / 2 - 50
	Build.part({ Name = "Stage", Size = Vector3.new(40, 1, 28), CFrame = CFrame.new(gx, HUB_TOP + 0.5, gz), Color = Color3.fromRGB(120, 60, 160), Material = Enum.Material.SmoothPlastic, Parent = gallery })
	Build.sign(gallery, "AQUARIUM GALLERY\nPress VISIT to see other players' aquariums!", CFrame.new(gx, HUB_TOP + 18, gz - 14) * CFrame.Angles(0, math.pi, 0), Vector2.new(30, 6), Color3.fromRGB(120, 60, 160))
	local galleryMarker = Build.part({ Name = "GalleryTank", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = CFrame.new(gx, HUB_TOP + 8, gz - 4), Parent = gallery })
	galleryMarker:SetAttribute("StandAt", Vector3.new(gx, HUB_TOP + 4, gz + 14))

	-- palm trees around the edge
	local rng = Random.new(7)
	for _ = 1, 18 do
		local angle = rng:NextNumber() * math.pi * 2
		local radius = size / 2 - 4
		local x = math.clamp(math.cos(angle) * radius * 1.2, -radius, radius)
		local z = math.clamp(math.sin(angle) * radius * 1.2, -radius, radius)
		Decor.palm(hub, CFrame.new(x, HUB_TOP, z), rng)
	end
end

----------------------------------------------------------------------------
-- A world: terrain water basin, shore, dock, training pool, way back
----------------------------------------------------------------------------
local function buildWorld(root: Folder, world, result)
	local terrain = workspace.Terrain
	local center = Worlds.center(world, Config)
	local half = Config.BASIN_SIZE / 2
	local depth = world.depth
	local model = folder(world.id, root)

	-- the basin: floor, walls, water
	terrain:FillBlock(CFrame.new(center.X, -depth - 6, 0), Vector3.new(Config.BASIN_SIZE + 40, 12, Config.BASIN_SIZE + 40), world.floor)
	local wallHeight = depth + SHORE_TOP + 12
	local wallY = -depth - 6 + wallHeight / 2
	terrain:FillBlock(CFrame.new(center.X, wallY, -half - 8), Vector3.new(Config.BASIN_SIZE + 40, wallHeight, 16), world.wall)
	terrain:FillBlock(CFrame.new(center.X, wallY, half + 8), Vector3.new(Config.BASIN_SIZE + 40, wallHeight, 16), world.wall)
	terrain:FillBlock(CFrame.new(center.X + half + 8, wallY, 0), Vector3.new(16, wallHeight, Config.BASIN_SIZE + 40), world.wall)
	-- the shore (west side), flat on top
	local shoreWidth = 90
	terrain:FillBlock(CFrame.new(center.X - half - shoreWidth / 2, (SHORE_TOP - depth - 12) / 2, 0), Vector3.new(shoreWidth, depth + SHORE_TOP + 12, Config.BASIN_SIZE + 40), world.wall)
	terrain:FillBlock(CFrame.new(center.X - half - shoreWidth / 2, SHORE_TOP - 2, 0), Vector3.new(shoreWidth, 4, Config.BASIN_SIZE + 40), world.shore)
	terrain:FillBlock(CFrame.new(center.X, -depth / 2, 0), Vector3.new(Config.BASIN_SIZE, depth, Config.BASIN_SIZE), Enum.Material.Water)

	-- a bumpy floor with hills, so it isn't a flat box
	local rng = Random.new(world.index * 101)
	for _ = 1, 26 do
		local p = Vector3.new(center.X + rng:NextNumber(-half + 10, half - 10), -depth, rng:NextNumber(-half + 10, half - 10))
		terrain:FillBall(p, rng:NextNumber(6, 16), world.floor)
	end

	-- the dock you dive from
	local dockStart = center.X - half
	local dock = Instance.new("Model")
	dock.Name = "Dock"
	local deck = Build.prop(dock, "Pier", CFrame.new(dockStart + 14, SHORE_TOP, 0), 40, function()
		local d = Build.part({ Name = "Deck", Size = Vector3.new(36, 1, 12), CFrame = CFrame.new(dockStart + 14, SHORE_TOP - 0.5, 0), Color = Color3.fromRGB(150, 105, 60), Material = Enum.Material.WoodPlanks, Parent = dock })
		for i = 0, 3 do
			for _, side in { -1, 1 } do
				Build.part({ Size = Vector3.new(1.2, 10, 1.2), CFrame = CFrame.new(dockStart + i * 10, SHORE_TOP - 5, side * 5.5), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood, Parent = dock })
			end
		end
		return d
	end)
	if deck and deck:IsA("BasePart") then
		dock.PrimaryPart = deck
	end
	dock.Parent = model
	local diveSign = Build.sign(model, "JUMP IN TO DIVE!\nYou sink by yourself", CFrame.new(dockStart + 32, SHORE_TOP + 6, -7) * CFrame.Angles(0, math.pi / 2, 0), Vector2.new(12, 5), Color3.fromRGB(20, 100, 170))
	diveSign.Name = "DiveSign"

	-- where you arrive and the way back to the hub
	local arrive = CFrame.new(center.X - half - 24, SHORE_TOP + 3, 0) * CFrame.Angles(0, -math.pi / 2, 0)
	portal(model, CFrame.new(center.X - half - 78, SHORE_TOP, 0) * CFrame.Angles(0, math.pi / 2, 0), "BACK TO HUB", Color3.fromRGB(120, 255, 160), "Hub")
	Build.sign(model, world.name:upper(), CFrame.new(center.X - half - 40, SHORE_TOP + 14, 40) * CFrame.Angles(0, -math.pi / 2, 0), Vector2.new(28, 7), world.waterColor, Color3.new(1, 1, 1))

	-- decorations: reeds, rocks, coral, kelp, shipwrecks, lava, temples...
	local ok, err = pcall(Decor.world, model, world, center, rng)
	if not ok then
		warn("[WorldBuilder] Decorations failed for " .. world.id .. ": " .. tostring(err))
	end

	result.worlds[world.id] = {
		arrive = arrive,
		center = center,
		half = half,
	}
end

function WorldBuilder.build()
	-- the default Baseplate would block the water, so remove it
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	workspace.Terrain:Clear()

	local root = folder("World", workspace)
	local result = { worlds = {} }
	buildHub(root, result)
	for _, world in Worlds.list do
		buildWorld(root, world, result)
	end
	local centers = {}
	for _, world in Worlds.list do
		table.insert(centers, Worlds.center(world, Config).X)
	end
	local sceneryOk, sceneryErr = pcall(Decor.scenery, root, Config.HUB_SIZE, HUB_TOP, centers)
	if not sceneryOk then
		warn("[WorldBuilder] Scenery failed: " .. tostring(sceneryErr))
	end
	local ok, err = pcall(Decor.lighting)
	if not ok then
		warn("[WorldBuilder] Lighting failed: " .. tostring(err))
	end
	return result
end

return WorldBuilder
