-- Decorations for each world (and the hub's palm trees and the lighting).
-- Each piece uses a real model from Shared/Assets.luau if one is set up, otherwise a
-- simple placeholder made of parts. Edit the builders below to change the look.

local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)

local Decor = {}

local function rayDown(x: number, z: number, fromY: number): Vector3?
	local params = RaycastParams.new()
	params.IgnoreWater = true
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -800, 0), params)
	return hit and hit.Position
end

-- A spot on the floor of the basin.
local function floorSpot(center: Vector3, half: number, rng: Random, margin: number?): CFrame?
	local m = margin or 10
	local x = center.X + rng:NextNumber(-half + m, half - m)
	local z = rng:NextNumber(-half + m, half - m)
	local pos = rayDown(x, z, -1)
	if not pos then
		return nil
	end
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
end

local function part(parent: Instance, props): Part
	props.Parent = parent
	if props.CanCollide == nil then
		props.CanCollide = false
	end
	return Build.part(props)
end

----------------------------------------------------------------------------
-- Placeholder props
----------------------------------------------------------------------------
local function reeds(parent, cf: CFrame, rng: Random)
	for _ = 1, 6 do
		local h = rng:NextNumber(4, 9)
		part(parent, {
			Size = Vector3.new(0.3, h, 0.3),
			CFrame = cf * CFrame.new(rng:NextNumber(-2, 2), h / 2, rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)),
			Color = Color3.fromRGB(90, 140, 60),
			Material = Enum.Material.Grass,
		})
	end
end

local function rock(parent, cf: CFrame, rng: Random, color: Color3?)
	local s = rng:NextNumber(3, 9)
	part(parent, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(s * 1.3, s, s),
		CFrame = cf * CFrame.new(0, s * 0.25, 0),
		Color = color or Color3.fromRGB(110, 110, 115),
		Material = Enum.Material.Slate,
		CanCollide = true,
	})
end

local function coral(parent, cf: CFrame, rng: Random)
	local colors = { Color3.fromRGB(255, 110, 150), Color3.fromRGB(255, 160, 60), Color3.fromRGB(160, 90, 255), Color3.fromRGB(80, 220, 200) }
	local color = colors[rng:NextInteger(1, #colors)]
	for _ = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(2, 6)
		part(parent, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, 0.8, 0.8),
			CFrame = cf * CFrame.new(rng:NextNumber(-1.5, 1.5), h / 2, rng:NextNumber(-1.5, 1.5)) * CFrame.Angles(0, 0, math.pi / 2 + rng:NextNumber(-0.4, 0.4)),
			Color = color,
		})
		part(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = cf * CFrame.new(0, h, 0), Color = color })
	end
end

local function kelp(parent, cf: CFrame, rng: Random, height: number)
	local model = Instance.new("Model")
	model.Name = "Kelp"
	local h = rng:NextNumber(height * 0.4, height * 0.8)
	local stalk = part(model, {
		Size = Vector3.new(1.2, h, 0.3),
		CFrame = cf * CFrame.new(0, h / 2, 0),
		Color = Color3.fromRGB(60, 130, 50),
		Material = Enum.Material.Grass,
	})
	model.PrimaryPart = stalk
	CollectionService:AddTag(model, "Sway")
	model.Parent = parent
end

local function glowPlant(parent, cf: CFrame, rng: Random)
	local color = if rng:NextNumber() < 0.5 then Color3.fromRGB(80, 220, 255) else Color3.fromRGB(190, 110, 255)
	for _ = 1, 4 do
		local h = rng:NextNumber(2, 5)
		part(parent, {
			Size = Vector3.new(0.3, h, 0.3),
			CFrame = cf * CFrame.new(rng:NextNumber(-1, 1), h / 2, rng:NextNumber(-1, 1)),
			Color = Color3.fromRGB(30, 40, 60),
		})
		local bulb = part(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = cf * CFrame.new(0, h, 0), Color = color, Material = Enum.Material.Neon })
		if rng:NextNumber() < 0.3 then
			local light = Instance.new("PointLight")
			light.Color = color
			light.Range = 12
			light.Parent = bulb
		end
	end
end

local function lavaVent(parent, cf: CFrame, rng: Random)
	rock(parent, cf, rng, Color3.fromRGB(30, 25, 25))
	local glow = part(parent, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3, 1.5, 3),
		CFrame = cf * CFrame.new(0, 3, 0),
		Color = Color3.fromRGB(255, 90, 20),
		Material = Enum.Material.Neon,
	})
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Heat = 12
	fire.Color = Color3.fromRGB(255, 120, 30)
	fire.Parent = glow
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 90, 30)
	light.Range = 24
	light.Brightness = 2
	light.Parent = glow
end

local function column(parent, cf: CFrame, rng: Random, broken: boolean)
	local h = if broken then rng:NextNumber(6, 14) else 24
	part(parent, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 3, 3),
		CFrame = cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(225, 215, 190),
		Material = Enum.Material.Limestone,
		CanCollide = true,
	})
	part(parent, { Size = Vector3.new(4.4, 1, 4.4), CFrame = cf * CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(210, 200, 170), Material = Enum.Material.Limestone })
end

local function temple(parent, cf: CFrame, rng: Random)
	Build.prop(parent, "TempleRuin", cf, 40, function()
		local model = Instance.new("Model")
		model.Name = "Temple"
		part(model, { Size = Vector3.new(30, 2, 20), CFrame = cf * CFrame.new(0, 1, 0), Color = Color3.fromRGB(215, 205, 180), Material = Enum.Material.Limestone, CanCollide = true })
		for _, x in { -12, -4, 4, 12 } do
			for _, z in { -7, 7 } do
				column(model, cf * CFrame.new(x, 2, z), rng, rng:NextNumber() < 0.3)
			end
		end
		part(model, { Size = Vector3.new(32, 2, 22), CFrame = cf * CFrame.new(0, 27, 0), Color = Color3.fromRGB(255, 205, 70), Material = Enum.Material.Metal })
		part(model, { Size = Vector3.new(32, 6, 0.5), CFrame = cf * CFrame.new(0, 30, 0) * CFrame.Angles(0, 0, 0), Color = Color3.fromRGB(255, 205, 70), Material = Enum.Material.Metal })
		model.Parent = parent
		return model
	end)
end

local function statue(parent, cf: CFrame)
	Build.prop(parent, "Statue", cf, 18, function()
		local model = Instance.new("Model")
		model.Name = "Statue"
		local gold = Color3.fromRGB(255, 205, 70)
		part(model, { Size = Vector3.new(6, 3, 6), CFrame = cf * CFrame.new(0, 1.5, 0), Color = Color3.fromRGB(210, 200, 170), Material = Enum.Material.Limestone, CanCollide = true })
		part(model, { Size = Vector3.new(3, 6, 2), CFrame = cf * CFrame.new(0, 6, 0), Color = gold, Material = Enum.Material.Metal })
		part(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, CFrame = cf * CFrame.new(0, 10.2, 0), Color = gold, Material = Enum.Material.Metal })
		part(model, { Size = Vector3.new(0.4, 9, 0.4), CFrame = cf * CFrame.new(2.2, 7, 0), Color = gold, Material = Enum.Material.Metal })
		model.Parent = parent
		return model
	end)
end

local function shipwreck(parent, cf: CFrame)
	Build.prop(parent, "Shipwreck", cf, 60, function()
		local model = Instance.new("Model")
		model.Name = "Shipwreck"
		local wood = Color3.fromRGB(90, 60, 40)
		local tilt = cf * CFrame.Angles(0, 0, 0.35)
		part(model, { Size = Vector3.new(14, 8, 44), CFrame = tilt * CFrame.new(0, 4, 0), Color = wood, Material = Enum.Material.WoodPlanks, CanCollide = true })
		part(model, { Size = Vector3.new(14, 8, 8), CFrame = tilt * CFrame.new(0, 4, -24) * CFrame.Angles(0, math.pi / 4, 0), Color = wood, Material = Enum.Material.WoodPlanks, CanCollide = true })
		part(model, { Size = Vector3.new(1.5, 30, 1.5), CFrame = tilt * CFrame.new(0, 20, -4) * CFrame.Angles(0.4, 0, 0), Color = Color3.fromRGB(70, 50, 35), Material = Enum.Material.Wood })
		part(model, { Size = Vector3.new(12, 10, 0.3), CFrame = tilt * CFrame.new(0, 22, -2), Color = Color3.fromRGB(200, 190, 160), Material = Enum.Material.Fabric, Transparency = 0.2 })
		model.Parent = parent
		return model
	end)
end

local function waterfall(parent, center: Vector3, half: number)
	local cf = CFrame.new(center.X + half - 2, 0, 0)
	Build.prop(parent, "Waterfall", cf, 40, function()
		local fall = part(parent, {
			Name = "Waterfall",
			Size = Vector3.new(2, 40, 40),
			CFrame = cf * CFrame.new(0, 20, 0),
			Color = Color3.fromRGB(170, 220, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.4,
		})
		local spray = Instance.new("ParticleEmitter")
		spray.Color = ColorSequence.new(Color3.new(1, 1, 1))
		spray.Size = NumberSequence.new(2, 5)
		spray.Transparency = NumberSequence.new(0.3, 1)
		spray.Lifetime = NumberRange.new(1, 2)
		spray.Rate = 40
		spray.Speed = NumberRange.new(4, 8)
		spray.EmissionDirection = Enum.NormalId.Bottom
		spray.Parent = fall
		return fall
	end)
end

local function lilyPads(parent, center: Vector3, half: number, rng: Random)
	for _ = 1, 30 do
		part(parent, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, rng:NextNumber(3, 5), rng:NextNumber(3, 5)),
			CFrame = CFrame.new(center.X + rng:NextNumber(-half + 6, half - 6), 0.1, rng:NextNumber(-half + 6, half - 6)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(80, 160, 70),
		})
	end
end

----------------------------------------------------------------------------
-- Per-world decoration lists
----------------------------------------------------------------------------
function Decor.world(parent: Instance, world, center: Vector3, rng: Random)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = parent
	local half = 120
	local function scatter(count: number, fn)
		for _ = 1, count do
			local cf = floorSpot(center, half, rng)
			if cf then
				fn(cf)
			end
		end
	end

	if world.decor == "Lake" then
		lilyPads(decor, center, half, rng)
		scatter(30, function(cf)
			Build.prop(decor, "Reeds", cf, 6, function()
				reeds(decor, cf, rng)
				return nil
			end)
		end)
		scatter(14, function(cf)
			Build.prop(decor, "Rock", cf, 10, function()
				rock(decor, cf, rng)
				return nil
			end)
		end)
	elseif world.decor == "River" then
		waterfall(decor, center, half)
		scatter(40, function(cf)
			Build.prop(decor, "Rock", cf, 14, function()
				rock(decor, cf, rng, Color3.fromRGB(120, 120, 130))
				return nil
			end)
		end)
		scatter(12, function(cf)
			part(decor, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 2, 2), CFrame = cf * CFrame.new(0, 1, 0), Color = Color3.fromRGB(100, 70, 45), Material = Enum.Material.Wood })
		end)
	elseif world.decor == "Sea" then
		scatter(60, function(cf)
			Build.prop(decor, "Coral", cf, 8, function()
				coral(decor, cf, rng)
				return nil
			end)
		end)
		scatter(20, function(cf)
			reeds(decor, cf, rng)
		end)
	elseif world.decor == "Ocean" then
		scatter(60, function(cf)
			Build.prop(decor, "Kelp", cf, 30, function()
				kelp(decor, cf, rng, world.depth)
				return nil
			end)
		end)
		for _ = 1, 2 do
			local cf = floorSpot(center, half, rng, 40)
			if cf then
				shipwreck(decor, cf)
			end
		end
		scatter(16, function(cf)
			rock(decor, cf, rng, Color3.fromRGB(80, 85, 95))
		end)
	elseif world.decor == "DeepOcean" then
		scatter(50, function(cf)
			Build.prop(decor, "GlowPlant", cf, 8, function()
				glowPlant(decor, cf, rng)
				return nil
			end)
		end)
		scatter(20, function(cf)
			rock(decor, cf, rng, Color3.fromRGB(35, 35, 45))
		end)
	elseif world.decor == "Abyss" then
		scatter(24, function(cf)
			lavaVent(decor, cf, rng)
		end)
		scatter(24, function(cf)
			Build.prop(decor, "LavaRock", cf, 16, function()
				rock(decor, cf, rng, Color3.fromRGB(25, 20, 20))
				return nil
			end)
		end)
	elseif world.decor == "LostCity" then
		for _ = 1, 5 do
			local cf = floorSpot(center, half, rng, 30)
			if cf then
				temple(decor, cf, rng)
			end
		end
		scatter(10, function(cf)
			statue(decor, cf)
		end)
		scatter(30, function(cf)
			column(decor, cf, rng, true)
		end)
		scatter(30, function(cf)
			coral(decor, cf, rng)
		end)
	end
end

function Decor.palm(parent: Instance, cf: CFrame, rng: Random)
	Build.prop(parent, "PalmTree", cf, 24, function()
		local model = Instance.new("Model")
		model.Name = "Palm"
		local h = rng:NextNumber(14, 20)
		part(model, { Size = Vector3.new(1.6, h, 1.6), CFrame = cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, 0.08), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.Wood, CanCollide = true })
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			part(model, {
				Size = Vector3.new(1.6, 0.3, 9),
				CFrame = cf * CFrame.new(0, h, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, -0.8, -4) * CFrame.Angles(-0.35, 0, 0),
				Color = Color3.fromRGB(70, 160, 60),
				Material = Enum.Material.Grass,
			})
		end
		model.Parent = parent
		return model
	end)
end

----------------------------------------------------------------------------
-- The big picture around the hub, so the world never looks empty:
-- an open sea to the horizon, far-away cities and green hills, little islands with palms,
-- a lighthouse, sailboats, and flowers, bushes, lamps and umbrellas on the hub itself.
-- Everything is simple shapes (about 400 parts), so it stays light on phones.
----------------------------------------------------------------------------
local function skyline(parent: Instance, center: Vector3, width: number, count: number, rng: Random)
	local city = Instance.new("Model")
	city.Name = "FarCity"
	part(city, { Name = "Land", Size = Vector3.new(width + 80, 10, 120), CFrame = CFrame.new(center + Vector3.new(0, -2, 0)), Color = Color3.fromRGB(120, 170, 110), Material = Enum.Material.Grass })
	local palette = { Color3.fromRGB(120, 150, 190), Color3.fromRGB(150, 170, 200), Color3.fromRGB(90, 110, 160), Color3.fromRGB(180, 190, 210), Color3.fromRGB(200, 160, 170) }
	for i = 1, count do
		local x = (i - (count + 1) / 2) * (width / count) + rng:NextNumber(-6, 6)
		local w = rng:NextNumber(26, 46)
		-- tallest in the middle, like a real downtown
		local middle = 1 - math.abs(i - (count + 1) / 2) / (count / 2)
		local h = rng:NextNumber(50, 110) + middle * rng:NextNumber(60, 170)
		local color = palette[rng:NextInteger(1, #palette)]
		local at = center + Vector3.new(x, 3 + h / 2, rng:NextNumber(-25, 25))
		part(city, { Size = Vector3.new(w, h, w), CFrame = CFrame.new(at), Color = color, Material = Enum.Material.SmoothPlastic, CastShadow = false })
		-- a glowing band of windows and sometimes a spire
		part(city, { Size = Vector3.new(w + 0.6, h * 0.5, w * 0.5), CFrame = CFrame.new(at + Vector3.new(0, h * 0.1, 0)), Color = Color3.fromRGB(255, 240, 180), Material = Enum.Material.Neon, Transparency = 0.55, CastShadow = false })
		if rng:NextNumber() < 0.3 then
			part(city, { Size = Vector3.new(3, h * 0.35, 3), CFrame = CFrame.new(at + Vector3.new(0, h / 2 + h * 0.17, 0)), Color = Color3.fromRGB(230, 230, 240), CastShadow = false })
		end
	end
	city.Parent = parent
end

local function island(parent: Instance, at: Vector3, radius: number, rng: Random, palms: number)
	local model = Instance.new("Model")
	model.Name = "Island"
	part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, radius * 2, radius * 2), CFrame = CFrame.new(at + Vector3.new(0, -2.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(240, 220, 160), Material = Enum.Material.Sand, CanCollide = true })
	part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, radius * 1.4, radius * 1.4), CFrame = CFrame.new(at + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(110, 190, 90), Material = Enum.Material.Grass, CanCollide = true })
	model.Parent = parent
	for _ = 1, palms do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, radius * 0.55)
		Decor.palm(parent, CFrame.new(at + Vector3.new(math.cos(a) * r, 2.5, math.sin(a) * r)), rng)
	end
end

local function sailboat(parent: Instance, cf: CFrame, sailColor: Color3)
	local boat = Instance.new("Model")
	boat.Name = "Sailboat"
	local hull = part(boat, { Size = Vector3.new(7, 3, 18), CFrame = cf * CFrame.new(0, 0.6, 0), Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.WoodPlanks })
	local bow = Instance.new("WedgePart")
	bow.Size = Vector3.new(7, 3, 6)
	bow.CFrame = cf * CFrame.new(0, 0.6, -12) * CFrame.Angles(0, math.pi, math.pi)
	bow.Color = Color3.fromRGB(150, 100, 60)
	bow.Material = Enum.Material.WoodPlanks
	bow.Anchored = true
	bow.CanCollide = false
	bow.Parent = boat
	part(boat, { Size = Vector3.new(7.6, 0.6, 18.6), CFrame = cf * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(240, 240, 240) })
	part(boat, { Size = Vector3.new(0.8, 22, 0.8), CFrame = cf * CFrame.new(0, 13, -1), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood })
	local sail = Instance.new("WedgePart")
	sail.Size = Vector3.new(0.4, 17, 9)
	sail.CFrame = cf * CFrame.new(0, 14, 4)
	sail.Color = sailColor
	sail.Anchored = true
	sail.CanCollide = false
	sail.Parent = boat
	boat.PrimaryPart = hull
	boat.Parent = parent
	CollectionService:AddTag(boat, "Sway")
end

local function lighthouse(parent: Instance, at: Vector3)
	local model = Instance.new("Model")
	model.Name = "Lighthouse"
	for i = 0, 4 do
		part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 11 - i, 11 - i), CFrame = CFrame.new(at + Vector3.new(0, 4.5 + i * 9, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = if i % 2 == 0 then Color3.fromRGB(235, 70, 70) else Color3.fromRGB(245, 245, 245), CanCollide = true })
	end
	local lamp = part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 6, 6), CFrame = CFrame.new(at + Vector3.new(0, 47.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(255, 240, 150), Material = Enum.Material.Neon })
	part(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * 8, CFrame = CFrame.new(at + Vector3.new(0, 52, 0)), Color = Color3.fromRGB(235, 70, 70) })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 240, 150)
	light.Range = 40
	light.Brightness = 3
	light.Parent = lamp
	model.Parent = parent
end

function Decor.scenery(parent: Instance, hubSize: number, hubTop: number, worldCenters: { number })
	local rng = Random.new(2024)
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = parent

	-- 1) open sea to the horizon (the hub and every world keep their own real water)
	local SEA = Color3.fromRGB(45, 130, 185)
	local function sea(x0: number, x1: number, z0: number, z1: number)
		part(scenery, { Name = "Sea", Size = Vector3.new(x1 - x0, 4, z1 - z0), CFrame = CFrame.new((x0 + x1) / 2, -2.7, (z0 + z1) / 2), Color = SEA, Material = Enum.Material.SmoothPlastic, Reflectance = 0.12, CanCollide = true, CastShadow = false })
	end
	local edge = (hubSize + 300) / 2 - 1
	local FAR, EAST = 2000, 6000
	sea(-FAR, EAST, -FAR, -edge)
	sea(-FAR, EAST, edge, FAR)
	sea(-FAR, -edge, -edge, edge)
	sea(edge, EAST, 150, edge)
	sea(edge, EAST, -edge, -150)
	local from = edge
	for _, cx in worldCenters do
		if cx - 212 > from then
			sea(from, cx - 212, -150, 150)
		end
		from = cx + 146
	end
	sea(from, EAST, -150, 150)

	-- 2) far-away cities and soft green hills on the horizon
	skyline(scenery, Vector3.new(-60, 0, -640), 620, 22, rng)
	skyline(scenery, Vector3.new(-700, 0, 120), 360, 12, rng)
	skyline(scenery, Vector3.new(150, 0, 680), 480, 16, rng)
	for i = 1, 7 do
		local r = rng:NextNumber(140, 260)
		local a = -math.pi * 0.95 + i * 0.5
		part(scenery, { Name = "Hill", Shape = Enum.PartType.Ball, Size = Vector3.one * r * 2, CFrame = CFrame.new(math.cos(a) * 980, -r * 0.55, math.sin(a) * 980), Color = Color3.fromRGB(90 + i * 6, 160, 110), Material = Enum.Material.Grass, CastShadow = false })
	end

	-- 3) little islands, a lighthouse and sailboats on the water around the hub
	local reach = hubSize / 2
	island(scenery, Vector3.new(-reach - 70, 0, -reach - 40), 26, rng, 3)
	island(scenery, Vector3.new(reach * 0.3, 0, reach + 85), 22, rng, 2)
	island(scenery, Vector3.new(-reach - 85, 0, reach * 0.6), 30, rng, 1)
	lighthouse(scenery, Vector3.new(-reach - 85, 2.5, reach * 0.6))
	island(scenery, Vector3.new(reach * 0.5, 0, -reach - 95), 20, rng, 2)
	sailboat(scenery, CFrame.new(-reach - 40, 0, 30) * CFrame.Angles(0, 0.6, 0), Color3.fromRGB(255, 255, 255))
	sailboat(scenery, CFrame.new(-40, 0, reach + 60) * CFrame.Angles(0, 2.2, 0), Color3.fromRGB(255, 110, 110))
	sailboat(scenery, CFrame.new(70, 0, -reach - 60) * CFrame.Angles(0, -1.1, 0), Color3.fromRGB(110, 190, 255))
	sailboat(scenery, CFrame.new(-reach - 120, 0, -reach * 0.5) * CFrame.Angles(0, 1.6, 0), Color3.fromRGB(255, 220, 90))

	-- 4) the hub itself: flowers, bushes, rocks, lamps and beach umbrellas
	local flowers = { Color3.fromRGB(255, 90, 130), Color3.fromRGB(255, 220, 70), Color3.fromRGB(190, 110, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 150, 60) }
	local function clear(x: number, z: number): boolean
		-- keep paths, the training area, shop, portals and aquariums free
		if x > -92 and x < 62 and z > 28 and z < 100 then
			return false
		end
		if math.abs(x) < 16 or z < -28 or x > reach - 46 or x < -reach + 52 then
			return false
		end
		if math.abs(x - 45) < 16 and math.abs(z - 20) < 14 then
			return false
		end
		return true
	end
	for _ = 1, 60 do
		local x, z = rng:NextNumber(-reach + 8, reach - 8), rng:NextNumber(-reach + 8, reach - 8)
		if clear(x, z) then
			local kind = rng:NextNumber()
			if kind < 0.55 then
				local color = flowers[rng:NextInteger(1, #flowers)]
				for _ = 1, 3 do
					local fx, fz = x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5)
					part(scenery, { Size = Vector3.new(0.2, 1.4, 0.2), CFrame = CFrame.new(fx, hubTop + 0.7, fz), Color = Color3.fromRGB(60, 160, 70) })
					part(scenery, { Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, CFrame = CFrame.new(fx, hubTop + 1.6, fz), Color = color })
				end
			elseif kind < 0.85 then
				for j = 1, 3 do
					part(scenery, { Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(3, 5), CFrame = CFrame.new(x + j * 1.6 - 3, hubTop + 1.2, z + rng:NextNumber(-1, 1)), Color = Color3.fromRGB(60 + j * 10, 150 + j * 8, 70), Material = Enum.Material.Grass, CanCollide = true })
				end
			else
				rock(scenery, CFrame.new(x, hubTop, z), rng, Color3.fromRGB(150, 150, 160))
			end
		end
	end
	-- lamp posts along the middle path and beside the training area
	for _, spot in { Vector3.new(-12, 0, 0), Vector3.new(12, 0, 0), Vector3.new(-12, 0, -22), Vector3.new(12, 0, -22), Vector3.new(-90, 0, 62), Vector3.new(26, 0, 62) } do
		part(scenery, { Size = Vector3.new(0.8, 12, 0.8), CFrame = CFrame.new(spot.X, hubTop + 6, spot.Z), Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.Metal, CanCollide = true })
		local lamp = part(scenery, { Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = CFrame.new(spot.X, hubTop + 12.6, spot.Z), Color = Color3.fromRGB(255, 240, 170), Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 235, 170)
		light.Range = 22
		light.Parent = lamp
	end
	-- beach umbrellas with towels on the sand edge
	for i, spot in { Vector3.new(-40, 0, reach + 3), Vector3.new(30, 0, reach + 3), Vector3.new(-reach - 3, 0, 70) } do
		local color = flowers[(i % #flowers) + 1]
		part(scenery, { Size = Vector3.new(0.4, 8, 0.4), CFrame = CFrame.new(spot.X, hubTop + 2.6, spot.Z), Color = Color3.fromRGB(230, 230, 230) })
		part(scenery, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(spot.X, hubTop + 6.6, spot.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = color })
		part(scenery, { Size = Vector3.new(4, 0.2, 8), CFrame = CFrame.new(spot.X + 4, hubTop - 1.3, spot.Z), Color = Color3.fromRGB(255, 255, 255) })
	end
end

function Decor.lighting()
	Lighting.ClockTime = 15.2 -- warm afternoon sun
	Lighting.GeographicLatitude = 25
	Lighting.Brightness = 2.6
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 165)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 240, 215)
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ShadowSoftness = 0.3
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.22 -- light haze: far cities fade softly instead of vanishing
	atmosphere.Offset = 0.25
	atmosphere.Haze = 1.2
	atmosphere.Glare = 0.2
	atmosphere.Color = Color3.fromRGB(205, 232, 255)
	atmosphere.Decay = Color3.fromRGB(150, 200, 240)
	atmosphere.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.7
	bloom.Size = 30
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = 0.12
	rays.Spread = 0.8
	rays.Parent = Lighting
	local grade = Lighting:FindFirstChild("Vivid") or Instance.new("ColorCorrectionEffect")
	grade.Name = "Vivid"
	grade.Saturation = 0.18
	grade.Contrast = 0.06
	grade.Parent = Lighting
	-- big fluffy clouds
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.75
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
	local terrain = workspace.Terrain
	terrain.WaterWaveSize = 0.2
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.4
end

return Decor
