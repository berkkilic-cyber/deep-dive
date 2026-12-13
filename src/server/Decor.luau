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

function Decor.lighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.2
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Haze = 1
	atmosphere.Color = Color3.fromRGB(200, 230, 255)
	atmosphere.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local terrain = workspace.Terrain
	terrain.WaterWaveSize = 0.2
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.4
end

return Decor
