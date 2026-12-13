-- Gets a 3D model for a creature, a treasure or a piece of scenery.
--
-- 1) If a real model was loaded for that name (from a Creator Store asset ID in Assets.luau,
--    or dropped into ServerStorage > Models in Studio), it lives in ReplicatedStorage > Assets
--    and a copy of it is used.
-- 2) Otherwise a simple placeholder is built out of parts, so the game always works.
--
-- Every model returned has a PrimaryPart, faces -Z (its LookVector), is anchored and doesn't collide.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Rolls = require(script.Parent.Rolls)

local ModelLib = {}

local function templates(): Folder?
	return ReplicatedStorage:FindFirstChild("Assets") :: Folder?
end

-- Builder helpers ---------------------------------------------------------

local function newModel(name: string): (Model, Part)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root
	return model, root
end

local function add(model: Model, shape: Enum.PartType | string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): BasePart
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		part.Shape = shape :: Enum.PartType
		p = part
	end
	p.Size = size
	p.CFrame = offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local BALL = Enum.PartType.Ball
local BLOCK = Enum.PartType.Block
local CYL = Enum.PartType.Cylinder
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0.05, 0.05, 0.05)

local function eyes(model: Model, z: number, x: number, y: number, s: number)
	for _, side in { -1, 1 } do
		add(model, BALL, Vector3.one * s, CFrame.new(side * x, y, z), WHITE)
		add(model, BALL, Vector3.one * s * 0.5, CFrame.new(side * (x + s * 0.3), y, z - s * 0.2), BLACK)
	end
end

local function darker(color: Color3, k: number?): Color3
	local f = k or 0.7
	return Color3.new(color.R * f, color.G * f, color.B * f)
end

-- Placeholder creatures, all built at length ~4 studs then scaled.
local Creatures = {}

function Creatures.fish(model, color)
	add(model, BALL, Vector3.new(1.6, 1.8, 3.6), CFrame.new(0, 0, 0), color)
	add(model, "Wedge", Vector3.new(0.2, 1.6, 1.2), CFrame.new(0, 0, 2.1) * CFrame.Angles(0, 0, 0), darker(color))
	add(model, "Wedge", Vector3.new(0.2, 0.7, 1), CFrame.new(0, 1, 0.2) * CFrame.Angles(0, math.pi, 0), darker(color))
	eyes(model, -1.1, 0.6, 0.35, 0.45)
end

function Creatures.frog(model, color)
	add(model, BALL, Vector3.new(2, 1.4, 2.2), CFrame.new(0, 0, 0), color)
	for _, side in { -1, 1 } do
		add(model, BALL, Vector3.new(0.7, 0.5, 1.4), CFrame.new(side * 1, -0.5, 0.6), darker(color))
	end
	eyes(model, -0.7, 0.5, 0.7, 0.6)
end

function Creatures.crab(model, color)
	add(model, BALL, Vector3.new(2.6, 1, 2), CFrame.new(), color)
	for _, side in { -1, 1 } do
		add(model, BALL, Vector3.new(0.9, 0.7, 1), CFrame.new(side * 1.5, 0.2, -1.3), darker(color, 0.85))
		for i = -1, 1 do
			add(model, BLOCK, Vector3.new(1.2, 0.2, 0.2), CFrame.new(side * 1.5, -0.4, i * 0.6) * CFrame.Angles(0, 0, side * 0.5), darker(color))
		end
	end
	eyes(model, -0.9, 0.35, 0.7, 0.4)
end

function Creatures.eel(model, color)
	for i = 0, 4 do
		add(model, BALL, Vector3.new(0.9, 0.9, 1.4), CFrame.new(math.sin(i) * 0.15, 0, -2 + i * 1), if i % 2 == 0 then color else darker(color, 0.85))
	end
	eyes(model, -2.3, 0.3, 0.2, 0.35)
end

function Creatures.shark(model, color)
	add(model, BALL, Vector3.new(1.4, 1.4, 4.2), CFrame.new(), color)
	add(model, BALL, Vector3.new(1.1, 0.5, 3.6), CFrame.new(0, -0.35, -0.1), Color3.fromRGB(235, 235, 235))
	add(model, "Wedge", Vector3.new(0.2, 1.2, 1), CFrame.new(0, 1, 0) * CFrame.Angles(0, math.pi, 0), darker(color))
	add(model, "Wedge", Vector3.new(0.2, 1.6, 1.2), CFrame.new(0, 0.2, 2.4), darker(color))
	for _, side in { -1, 1 } do
		add(model, BLOCK, Vector3.new(1.2, 0.15, 0.7), CFrame.new(side * 0.9, -0.3, -0.4) * CFrame.Angles(0, 0, side * -0.4), darker(color))
	end
	eyes(model, -1.5, 0.5, 0.3, 0.3)
end

function Creatures.swordfish(model, color)
	Creatures.fish(model, color)
	add(model, CYL, Vector3.new(2.4, 0.15, 0.15), CFrame.new(0, 0, -2.8) * CFrame.Angles(0, math.pi / 2, 0), darker(color, 0.5))
end

function Creatures.seahorse(model, color)
	add(model, BALL, Vector3.new(1, 1.6, 1), CFrame.new(0, 0, 0), color)
	add(model, BALL, Vector3.new(0.9, 0.9, 1.3), CFrame.new(0, 1.1, -0.3), color)
	add(model, CYL, Vector3.new(0.9, 0.3, 0.3), CFrame.new(0, 1.1, -1.1) * CFrame.Angles(0, math.pi / 2, 0), darker(color))
	add(model, BALL, Vector3.new(0.6, 1.2, 0.6), CFrame.new(0, -1.2, 0.3), darker(color))
	eyes(model, -0.6, 0.35, 1.3, 0.3)
end

function Creatures.turtle(model, color)
	add(model, BALL, Vector3.new(3, 1.2, 3.4), CFrame.new(0, 0.2, 0), darker(color, 0.75))
	add(model, BALL, Vector3.new(1, 0.9, 1.1), CFrame.new(0, 0, -2), color)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			add(model, BALL, Vector3.new(1.4, 0.3, 0.8), CFrame.new(x * 1.6, -0.2, z * 1), color)
		end
	end
	eyes(model, -2.4, 0.3, 0.2, 0.3)
end

function Creatures.octopus(model, color)
	add(model, BALL, Vector3.new(2.2, 2.4, 2.2), CFrame.new(0, 0.8, 0), color)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		add(model, CYL, Vector3.new(2, 0.35, 0.35), CFrame.new(math.cos(a) * 1, -0.8, math.sin(a) * 1) * CFrame.Angles(0, -a, -1.1), darker(color, 0.85))
	end
	eyes(model, -0.9, 0.5, 0.6, 0.5)
end

function Creatures.squid(model, color)
	add(model, BALL, Vector3.new(1.6, 1.6, 4), CFrame.new(0, 0, 1), color)
	add(model, "Wedge", Vector3.new(2, 0.2, 1), CFrame.new(0, 0, 3.2), darker(color))
	for i = 1, 6 do
		local x = (i - 3.5) * 0.35
		add(model, CYL, Vector3.new(2.6, 0.25, 0.25), CFrame.new(x, -0.2 + (i % 2) * 0.3, -2) * CFrame.Angles(0, math.pi / 2, 0), darker(color, 0.85))
	end
	eyes(model, -0.6, 0.6, 0.3, 0.55)
end

function Creatures.jelly(model, color)
	add(model, BALL, Vector3.new(2.4, 1.6, 2.4), CFrame.new(0, 0.6, 0), color, Enum.Material.Glass).Transparency = 0.3
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		add(model, CYL, Vector3.new(2.4, 0.15, 0.15), CFrame.new(math.cos(a) * 0.6, -0.8, math.sin(a) * 0.6) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.Neon).Transparency = 0.3
	end
end

function Creatures.angler(model, color)
	add(model, BALL, Vector3.new(2.2, 2, 2.6), CFrame.new(), color)
	add(model, "Wedge", Vector3.new(0.2, 1.4, 1), CFrame.new(0, 0, 1.6), darker(color))
	add(model, CYL, Vector3.new(1.6, 0.12, 0.12), CFrame.new(0, 1.3, -1) * CFrame.Angles(0, math.pi / 2, 0.6), darker(color))
	add(model, BALL, Vector3.one * 0.6, CFrame.new(0, 1.6, -1.8), Color3.fromRGB(255, 255, 150), Enum.Material.Neon)
	for i = -2, 2 do
		add(model, "Wedge", Vector3.new(0.15, 0.4, 0.2), CFrame.new(i * 0.3, -0.3, -1.25) * CFrame.Angles(math.pi, 0, 0), WHITE)
	end
	eyes(model, -0.9, 0.6, 0.5, 0.35)
end

function Creatures.ray(model, color)
	add(model, BALL, Vector3.new(4.4, 0.6, 3.2), CFrame.new(), color)
	add(model, CYL, Vector3.new(3, 0.2, 0.2), CFrame.new(0, 0, 2.8) * CFrame.Angles(0, math.pi / 2, 0), darker(color))
	eyes(model, -1, 0.5, 0.3, 0.3)
end

function Creatures.dragon(model, color)
	for i = 0, 5 do
		add(model, BALL, Vector3.new(1.2 - i * 0.1, 1.2 - i * 0.1, 1.4), CFrame.new(0, math.sin(i * 1.2) * 0.3, -1.5 + i * 0.9), if i % 2 == 0 then color else darker(color, 0.8))
	end
	add(model, BALL, Vector3.new(1.3, 1.1, 1.8), CFrame.new(0, 0.3, -2.6), color)
	for _, side in { -1, 1 } do
		add(model, "Wedge", Vector3.new(0.2, 0.9, 0.9), CFrame.new(side * 0.4, 1, -2.3), Color3.fromRGB(255, 220, 120))
		add(model, "Wedge", Vector3.new(0.15, 1.2, 1.8), CFrame.new(side * 1, 0.6, -0.8) * CFrame.Angles(0, 0, side * 0.8), darker(color, 0.6))
	end
	eyes(model, -3.3, 0.4, 0.5, 0.35)
end

-- Placeholder treasures, built ~1.5 studs across.
local Treasures = {}
local GOLD = Enum.Material.Metal

function Treasures.coin(model, color)
	add(model, CYL, Vector3.new(0.25, 1.4, 1.4), CFrame.new(), color, GOLD)
end
function Treasures.boot(model, color)
	add(model, BLOCK, Vector3.new(0.8, 1.4, 0.8), CFrame.new(0, 0.3, 0.3), color)
	add(model, BLOCK, Vector3.new(0.8, 0.6, 1.6), CFrame.new(0, -0.4, -0.1), color)
end
function Treasures.ring(model, color)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		add(model, BALL, Vector3.one * 0.35, CFrame.new(math.cos(a) * 0.6, math.sin(a) * 0.6, 0), color, GOLD)
	end
	add(model, BALL, Vector3.one * 0.5, CFrame.new(0, 0.8, 0), Color3.fromRGB(120, 220, 255), Enum.Material.Glass)
end
function Treasures.nugget(model, color)
	add(model, BALL, Vector3.new(1.2, 0.9, 1), CFrame.new(), color, GOLD)
	add(model, BALL, Vector3.new(0.7, 0.6, 0.7), CFrame.new(0.4, 0.3, 0.2), color, GOLD)
end
function Treasures.pearl(model, color)
	add(model, BALL, Vector3.one * 1.2, CFrame.new(), color, Enum.Material.Glass)
end
function Treasures.gem(model, color)
	add(model, BLOCK, Vector3.one * 0.9, CFrame.Angles(math.pi / 4, math.pi / 4, 0), color, Enum.Material.Glass)
end
function Treasures.crystal(model, color)
	for i = 0, 2 do
		add(model, BLOCK, Vector3.new(0.4, 1.6 - i * 0.3, 0.4), CFrame.new((i - 1) * 0.35, 0, 0) * CFrame.Angles(0, 0, (i - 1) * 0.35), color, Enum.Material.Neon)
	end
end
function Treasures.bottle(model, color)
	add(model, CYL, Vector3.new(1.3, 0.7, 0.7), CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.Glass).Transparency = 0.2
	add(model, CYL, Vector3.new(0.5, 0.35, 0.35), CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.Glass)
end
function Treasures.shell(model, color)
	add(model, BALL, Vector3.new(1.4, 0.5, 1.2), CFrame.new(), color)
	add(model, "Wedge", Vector3.new(0.6, 0.4, 0.5), CFrame.new(0, 0, 0.7), color)
end
function Treasures.bell(model, color)
	add(model, CYL, Vector3.new(1, 1.2, 1.2), CFrame.Angles(0, 0, math.pi / 2), color, GOLD)
	add(model, BALL, Vector3.new(1.6, 0.4, 1.6), CFrame.new(0, -0.5, 0), color, GOLD)
end
function Treasures.chest(model, color)
	add(model, BLOCK, Vector3.new(1.8, 1, 1.2), CFrame.new(), color, Enum.Material.Wood)
	add(model, CYL, Vector3.new(1.8, 1.2, 1.2), CFrame.new(0, 0.5, 0), darker(color), Enum.Material.Wood)
	add(model, BLOCK, Vector3.new(0.3, 0.4, 0.1), CFrame.new(0, 0.3, -0.62), Color3.fromRGB(255, 210, 60), GOLD)
end
function Treasures.anchor(model, color)
	add(model, BLOCK, Vector3.new(0.3, 2, 0.3), CFrame.new(), color, GOLD)
	add(model, BLOCK, Vector3.new(1.6, 0.3, 0.3), CFrame.new(0, -0.9, 0), color, GOLD)
	add(model, BLOCK, Vector3.new(1, 0.25, 0.25), CFrame.new(0, 0.7, 0), color, GOLD)
end
function Treasures.statue(model, color)
	add(model, BLOCK, Vector3.new(1, 0.3, 1), CFrame.new(0, -0.9, 0), color, GOLD)
	add(model, BLOCK, Vector3.new(0.6, 1.1, 0.4), CFrame.new(0, -0.1, 0), color, GOLD)
	add(model, BALL, Vector3.one * 0.5, CFrame.new(0, 0.7, 0), color, GOLD)
end
function Treasures.trident(model, color)
	add(model, BLOCK, Vector3.new(0.2, 2.4, 0.2), CFrame.new(0, -0.2, 0), color, GOLD)
	add(model, BLOCK, Vector3.new(1, 0.2, 0.2), CFrame.new(0, 0.9, 0), color, GOLD)
	for i = -1, 1 do
		add(model, BLOCK, Vector3.new(0.18, 0.6, 0.18), CFrame.new(i * 0.4, 1.2, 0), color, GOLD)
	end
end
function Treasures.crown(model, color)
	add(model, CYL, Vector3.new(0.6, 1.4, 1.4), CFrame.Angles(0, 0, math.pi / 2), color, GOLD)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		add(model, "Wedge", Vector3.new(0.2, 0.5, 0.3), CFrame.new(math.cos(a) * 0.6, 0.5, math.sin(a) * 0.6) * CFrame.Angles(0, -a, 0), color, GOLD)
	end
	add(model, BALL, Vector3.one * 0.35, CFrame.new(0, 0, -0.7), Color3.fromRGB(255, 40, 80), Enum.Material.Neon)
end

-- Public API ---------------------------------------------------------------

-- Scales a model so its longest side is `length` studs.
function ModelLib.fit(model: Model, length: number)
	local size = model:GetExtentsSize()
	local longest = math.max(size.X, size.Y, size.Z)
	if longest > 0 then
		local ok = pcall(function()
			model:ScaleTo(model:GetScale() * length / longest)
		end)
		if not ok then
			warn("[ModelLib] Could not scale " .. model.Name)
		end
	end
end

-- A copy of the loaded template called `name`, or nil.
function ModelLib.template(name: string): Model?
	local folder = templates()
	local found = folder and folder:FindFirstChild(name)
	if found and found:IsA("Model") then
		return found:Clone()
	end
	return nil
end

function ModelLib.creature(def, scale: number?): Model
	local model = ModelLib.template(def.id)
	if not model then
		local m = newModel(def.id)
		local build = Creatures[def.shape] or Creatures.fish
		build(m, def.color)
		model = m
	end
	local m = model :: Model
	m.Name = def.id
	ModelLib.fit(m, def.length * (scale or 1))
	if def.glow then
		local light = Instance.new("PointLight")
		light.Color = def.color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = m.PrimaryPart
	end
	return m
end

function ModelLib.treasure(def): Model
	local model = ModelLib.template(def.id)
	if not model then
		local m = newModel(def.id)
		local build = Treasures[def.shape] or Treasures.coin
		build(m, def.color)
		model = m
	end
	local m = model :: Model
	m.Name = def.id
	ModelLib.fit(m, 2)
	return m
end

-- Paints a caught creature with its mutation and rarity effects.
function ModelLib.decorate(model: Model, rarity: string?, mutation: string?)
	local root = model.PrimaryPart
	if mutation then
		local m = Rolls.get(mutation)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= root then
				if mutation == "Golden" then
					d.Color = m.color
					d.Material = Enum.Material.Metal
					d.Reflectance = 0.3
				elseif mutation == "Glowing" then
					d.Material = Enum.Material.Neon
				elseif mutation == "Shadow" then
					d.Color = Color3.new(d.Color.R * 0.25 + 0.15, d.Color.G * 0.15, d.Color.B * 0.25 + 0.25)
				end
			elseif d:IsA("Texture") or d:IsA("Decal") then
				if mutation == "Golden" or mutation == "Shadow" then
					d.Color3 = m.color
				end
			end
		end
		if mutation == "Rainbow" then
			CollectionService:AddTag(model, "Rainbow")
		end
		if root then
			local light = Instance.new("PointLight")
			light.Color = m.color
			light.Range = 12
			light.Brightness = 2
			light.Parent = root
			if mutation == "Shadow" then
				local smoke = Instance.new("ParticleEmitter")
				smoke.Color = ColorSequence.new(Color3.fromRGB(60, 20, 90))
				smoke.Size = NumberSequence.new(1.5, 3)
				smoke.Transparency = NumberSequence.new(0.4, 1)
				smoke.Lifetime = NumberRange.new(1, 2)
				smoke.Rate = 8
				smoke.Speed = NumberRange.new(0.5, 1)
				smoke.Parent = root
			end
		end
	end
	if root and rarity and Rolls.rarityIndex(rarity) >= Rolls.rarityIndex("Legendary") then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Color = ColorSequence.new(Rolls.get(rarity).color)
		sparkles.Size = NumberSequence.new(0.8, 0)
		sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Rate = 12
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.LightEmission = 1
		sparkles.Parent = root
	end
end

return ModelLib
