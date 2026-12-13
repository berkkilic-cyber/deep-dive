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
	elseif shape == Enum.PartType.Ball then
		-- Roblox "Ball" parts are always perfect spheres, so stretched shapes (bodies, fins, bellies)
		-- use a sphere mesh instead, which fills the part's full size as an oval.
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		p = part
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

local function lighter(color: Color3, k: number?): Color3
	return color:Lerp(WHITE, k or 0.55)
end

local function darker(color: Color3, k: number?): Color3
	local f = k or 0.7
	return Color3.new(color.R * f, color.G * f, color.B * f)
end

local BLUSH = Color3.fromRGB(255, 130, 160)

-- Marks a part to move while the creature swims (see ModelLib.animate).
--   kind "tail": swings left/right around `pivot`; "fin": flaps around `pivot`;
--   "wave": slides side to side (eel and tentacle segments), `phase` sets the timing.
local function anim(part: BasePart, kind: string, pivot: Vector3?, phase: number?): BasePart
	part:SetAttribute("Anim", kind)
	part:SetAttribute("Base", part.CFrame) -- relative to the model's root (built at the origin)
	part:SetAttribute("Pivot", pivot or part.Position)
	part:SetAttribute("Phase", phase or 0)
	return part
end

-- Big, shiny cartoon eyes on both sides of the head. `x` is how far out the eye sits.
local function eyes(model: Model, z: number, x: number, y: number, s: number)
	for _, side in { -1, 1 } do
		add(model, BALL, Vector3.one * s, CFrame.new(side * x, y, z), WHITE)
		add(model, BALL, Vector3.one * s * 0.62, CFrame.new(side * (x + s * 0.24), y - s * 0.02, z - s * 0.12), BLACK)
		add(model, BALL, Vector3.one * s * 0.22, CFrame.new(side * (x + s * 0.44), y + s * 0.16, z - s * 0.2), WHITE, Enum.Material.Neon)
	end
end

local function cheeks(model: Model, z: number, x: number, y: number, s: number)
	for _, side in { -1, 1 } do
		local c = add(model, BALL, Vector3.new(s * 0.3, s * 0.6, s), CFrame.new(side * x, y, z), BLUSH)
		c.Transparency = 0.35
	end
end

-- A rounded fin: a flattened ball.
local function fin(model: Model, size: Vector3, at: CFrame, color: Color3): BasePart
	return add(model, BALL, size, at, color)
end

-- Placeholder creatures, built about 4 studs long facing -Z, then scaled to size.
-- Cute cartoon style: round bodies, light bellies, big eyes, rosy cheeks, wagging tails.
local Creatures = {}

function Creatures.fish(model, color, def)
	local accent = def.accent or darker(color, 0.8)
	add(model, BALL, Vector3.new(1.6, 2.1, 3.4), CFrame.new(), color)
	add(model, BALL, Vector3.new(1.35, 1.3, 2.6), CFrame.new(0, -0.45, -0.15), lighter(color))
	if def.pattern == "stripes" then
		for _, z in { -0.55, 0.55 } do
			add(model, BALL, Vector3.new(1.66, 2.0, 0.45), CFrame.new(0, 0.02, z), WHITE)
		end
	elseif def.pattern == "spots" then
		for i = 1, 6 do
			local a = i * 1.7
			add(model, BALL, Vector3.one * 0.32, CFrame.new(math.cos(a) * 0.55, 0.45 + math.sin(a) * 0.3, -0.2 + (i - 3) * 0.3), darker(color, 0.6))
		end
	end
	-- tail: two rounded lobes in a V
	for _, side in { -1, 1 } do
		local lobe = fin(model, Vector3.new(0.22, 0.75, 1.5), CFrame.new(0, side * 0.45, 2.15) * CFrame.Angles(side * -0.55, 0, 0), accent)
		anim(lobe, "tail", Vector3.new(0, 0, 1.5))
	end
	-- fins
	fin(model, Vector3.new(0.2, 1.1, 1.7), CFrame.new(0, 1.0, 0.25) * CFrame.Angles(-0.25, 0, 0), accent)
	fin(model, Vector3.new(0.18, 0.6, 0.9), CFrame.new(0, -0.95, 0.5) * CFrame.Angles(0.3, 0, 0), accent)
	for _, side in { -1, 1 } do
		local f = fin(model, Vector3.new(0.14, 0.55, 0.85), CFrame.new(side * 0.85, -0.25, -0.15) * CFrame.Angles(0.3, side * 0.5, side * 0.6), accent)
		anim(f, "fin", Vector3.new(side * 0.7, -0.25, -0.4), if side < 0 then 0 else math.pi)
	end
	eyes(model, -1.0, 0.55, 0.3, 0.62)
	cheeks(model, -0.95, 0.66, -0.25, 0.42)
	add(model, BALL, Vector3.new(0.5, 0.22, 0.25), CFrame.new(0, -0.2, -1.68), darker(color, 0.45))
end

function Creatures.frog(model, color, def)
	add(model, BALL, Vector3.new(2.3, 1.6, 2.4), CFrame.new(0, 0, 0.1), color)
	add(model, BALL, Vector3.new(1.8, 1.0, 1.9), CFrame.new(0, -0.35, -0.2), lighter(color, 0.6))
	-- eye bumps on top of the head
	for _, side in { -1, 1 } do
		add(model, BALL, Vector3.one * 0.85, CFrame.new(side * 0.55, 0.75, -0.6), color)
	end
	eyes(model, -0.85, 0.45, 0.85, 0.58)
	cheeks(model, -0.9, 0.85, 0.0, 0.45)
	-- a wide smile
	add(model, BLOCK, Vector3.new(1.1, 0.08, 0.08), CFrame.new(0, -0.05, -1.15), darker(color, 0.4))
	for _, side in { -1, 1 } do
		local leg = add(model, BALL, Vector3.new(0.75, 0.55, 1.5), CFrame.new(side * 1.05, -0.55, 0.75), darker(color, 0.85))
		anim(leg, "fin", Vector3.new(side * 0.8, -0.5, 0.2), if side < 0 then 0 else math.pi)
		add(model, BALL, Vector3.new(0.9, 0.2, 0.7), CFrame.new(side * 1.2, -0.85, 1.4), lighter(color, 0.3))
		add(model, BALL, Vector3.new(0.4, 0.7, 0.4), CFrame.new(side * 0.75, -0.55, -0.7), darker(color, 0.85))
	end
	-- spots on the back
	for i = 1, 4 do
		add(model, BALL, Vector3.new(0.35, 0.2, 0.35), CFrame.new((i - 2.5) * 0.4, 0.72, 0.4 + (i % 2) * 0.35), darker(color, 0.65))
	end
end

function Creatures.crab(model, color, def)
	add(model, BALL, Vector3.new(2.8, 1.3, 2.2), CFrame.new(), color)
	add(model, BALL, Vector3.new(2.3, 0.7, 1.8), CFrame.new(0, -0.35, 0), lighter(color, 0.5))
	for _, side in { -1, 1 } do
		-- eye stalks
		add(model, CYL, Vector3.new(0.7, 0.18, 0.18), CFrame.new(side * 0.4, 0.75, -0.75) * CFrame.Angles(0, 0, math.pi / 2), darker(color))
		-- arms and big round claws
		add(model, CYL, Vector3.new(1.0, 0.3, 0.3), CFrame.new(side * 1.42, 0.15, -1.05) * CFrame.Angles(0, side * 0.98, 0), color)
		local claw = add(model, BALL, Vector3.new(0.95, 0.75, 1.1), CFrame.new(side * 1.75, 0.25, -1.55), color)
		anim(claw, "fin", Vector3.new(side * 1.4, 0.1, -1.0), if side < 0 then 0 else math.pi)
		local pincer = add(model, BALL, Vector3.new(0.4, 0.3, 0.75), CFrame.new(side * 1.6, 0.6, -1.85), lighter(color, 0.25))
		anim(pincer, "fin", Vector3.new(side * 1.4, 0.1, -1.0), if side < 0 then 0 else math.pi)
		for i = -1, 1 do
			add(model, CYL, Vector3.new(1.2, 0.2, 0.2), CFrame.new(side * 1.55, -0.45, 0.15 + i * 0.55) * CFrame.Angles(0, 0, side * 0.6), darker(color, 0.85))
		end
	end
	eyes(model, -0.75, 0.4, 1.15, 0.5)
	cheeks(model, -1.0, 0.75, -0.05, 0.4)
	add(model, BLOCK, Vector3.new(0.5, 0.07, 0.07), CFrame.new(0, -0.1, -1.1), darker(color, 0.4))
end

function Creatures.eel(model, color, def)
	local n = 7
	for i = 0, n - 1 do
		local k = 1 - i / n * 0.55
		local z = -1.9 + i * 0.68
		local seg = add(model, BALL, Vector3.new(0.95 * k, 1.0 * k, 1.25), CFrame.new(0, 0, z), if i % 2 == 0 then color else darker(color, 0.88))
		anim(seg, "wave", nil, i * 0.7)
		if i > 0 then
			local ridge = fin(model, Vector3.new(0.12, 0.45 * k, 0.8), CFrame.new(0, 0.5 * k, z), def.accent or lighter(color, 0.35))
			anim(ridge, "wave", nil, i * 0.7)
		end
	end
	local head = add(model, BALL, Vector3.new(1.15, 1.1, 1.5), CFrame.new(0, 0.05, -2.3), color)
	add(model, BALL, Vector3.new(0.95, 0.6, 1.2), CFrame.new(0, -0.3, -2.4), lighter(color))
	eyes(model, -2.6, 0.42, 0.25, 0.48)
	cheeks(model, -2.5, 0.5, -0.2, 0.35)
	local _ = head
end

function Creatures.shark(model, color, def)
	add(model, BALL, Vector3.new(1.6, 1.7, 4.0), CFrame.new(), color)
	add(model, BALL, Vector3.new(1.3, 0.9, 3.4), CFrame.new(0, -0.45, -0.2), Color3.fromRGB(245, 245, 250))
	-- tall rounded dorsal fin (wedge base + ball tip so it looks smooth)
	add(model, "Wedge", Vector3.new(0.25, 1.1, 1.0), CFrame.new(0, 1.15, 0.2), color)
	for _, side in { -1, 1 } do
		local lobe = fin(model, Vector3.new(0.22, 0.7, 1.6), CFrame.new(0, side * 0.5, 2.2) * CFrame.Angles(side * -0.6, 0, 0), color)
		anim(lobe, "tail", Vector3.new(0, 0, 1.7))
		local f = fin(model, Vector3.new(0.15, 0.5, 1.2), CFrame.new(side * 0.95, -0.45, -0.3) * CFrame.Angles(0.4, side * 0.3, side * 0.9), color)
		anim(f, "fin", Vector3.new(side * 0.7, -0.4, -0.5), if side < 0 then 0 else math.pi)
	end
	eyes(model, -1.25, 0.6, 0.3, 0.5)
	cheeks(model, -1.3, 0.62, -0.25, 0.35)
	-- a toothy (friendly) grin
	add(model, BLOCK, Vector3.new(0.9, 0.08, 0.08), CFrame.new(0, -0.3, -1.85), darker(color, 0.4))
	for i = -1, 1 do
		add(model, "Wedge", Vector3.new(0.14, 0.18, 0.08), CFrame.new(i * 0.22, -0.4, -1.85) * CFrame.Angles(math.pi, 0, 0), WHITE)
	end
end

function Creatures.swordfish(model, color, def)
	Creatures.fish(model, color, def)
	add(model, CYL, Vector3.new(2.2, 0.16, 0.16), CFrame.new(0, -0.05, -2.7) * CFrame.Angles(0, math.pi / 2, 0), lighter(color, 0.3))
	fin(model, Vector3.new(0.15, 1.8, 2.4), CFrame.new(0, 1.3, 0.1), def.accent or Color3.fromRGB(80, 140, 255))
end

function Creatures.seahorse(model, color, def)
	add(model, BALL, Vector3.new(1.1, 1.7, 1.2), CFrame.new(0, 0, 0), color)
	add(model, BALL, Vector3.new(0.8, 1.3, 0.7), CFrame.new(0, -0.1, -0.35), lighter(color))
	add(model, BALL, Vector3.new(1.0, 1.0, 1.3), CFrame.new(0, 1.15, -0.25), color)
	add(model, CYL, Vector3.new(0.9, 0.35, 0.35), CFrame.new(0, 1.05, -1.1) * CFrame.Angles(0, math.pi / 2, 0), color)
	add(model, BALL, Vector3.new(0.3, 0.6, 0.3), CFrame.new(0, 1.75, 0), darker(color))
	-- curly tail
	for i = 0, 11 do
		local a = i * 0.5
		local r = 0.7 - i * 0.035
		local seg = add(model, BALL, Vector3.one * (0.65 - i * 0.03), CFrame.new(0, -1.0 - math.sin(a) * r * 0.9 - i * 0.04, 0.1 + r - math.cos(a) * r), if i % 3 == 0 then darker(color, 0.85) else color)
		anim(seg, "wave", nil, i * 0.4)
	end
	local f = fin(model, Vector3.new(0.12, 0.8, 0.6), CFrame.new(0, 0.1, 0.6), def.accent or lighter(color, 0.3))
	anim(f, "tail", Vector3.new(0, 0.1, 0.4))
	eyes(model, -0.35, 0.42, 1.3, 0.48)
	cheeks(model, -0.55, 0.42, 0.95, 0.3)
end

function Creatures.turtle(model, color, def)
	local shell = darker(color, 0.7)
	add(model, BALL, Vector3.new(3.0, 1.5, 3.4), CFrame.new(0, 0.25, 0), shell)
	add(model, BALL, Vector3.new(2.9, 0.6, 3.3), CFrame.new(0, -0.15, 0), lighter(color, 0.5))
	for _, p in { Vector3.new(0, 0.95, 0), Vector3.new(0.75, 0.75, 0.6), Vector3.new(-0.75, 0.75, 0.6), Vector3.new(0.75, 0.75, -0.6), Vector3.new(-0.75, 0.75, -0.6) } do
		add(model, CYL, Vector3.new(0.12, 0.75, 0.75), CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), lighter(shell, 0.3))
	end
	add(model, BALL, Vector3.new(1.1, 1.0, 1.2), CFrame.new(0, 0.1, -2.0), color)
	for _, x in { -1, 1 } do
		local front = add(model, BALL, Vector3.new(1.6, 0.25, 0.8), CFrame.new(x * 1.6, -0.1, -0.8) * CFrame.Angles(0, x * 0.4, 0), color)
		anim(front, "fin", Vector3.new(x * 1.0, -0.1, -0.8), if x < 0 then 0 else math.pi)
		add(model, BALL, Vector3.new(0.9, 0.25, 0.6), CFrame.new(x * 1.3, -0.15, 1.3), color)
	end
	eyes(model, -2.35, 0.4, 0.3, 0.45)
	cheeks(model, -2.35, 0.48, -0.05, 0.3)
end

-- A soft, curvy tentacle made of shrinking balls.
local function tentacle(model: Model, from: Vector3, direction: Vector3, count: number, size: number, color: Color3, phase: number)
	for i = 0, count - 1 do
		local k = 1 - i / count * 0.6
		local pos = from + direction * (i * size * 0.7) + Vector3.new(0, -i * 0.05, 0)
		local seg = add(model, BALL, Vector3.one * size * k, CFrame.new(pos), color)
		anim(seg, "wave", nil, phase + i * 0.6)
	end
end

function Creatures.octopus(model, color, def)
	add(model, BALL, Vector3.new(2.3, 2.5, 2.3), CFrame.new(0, 0.9, 0.2), color)
	for i = 1, 5 do
		local a = i * 1.3
		add(model, BALL, Vector3.one * 0.4, CFrame.new(math.cos(a) * 0.7, 1.4 + math.sin(a) * 0.4, 0.6 + math.sin(a * 2) * 0.3), lighter(color, 0.35))
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), -0.35, math.sin(a)).Unit
		tentacle(model, Vector3.new(math.cos(a) * 0.7, -0.1, 0.2 + math.sin(a) * 0.7), dir, 5, 0.55, if i % 2 == 0 then color else darker(color, 0.85), i)
	end
	eyes(model, -0.85, 0.55, 0.65, 0.65)
	cheeks(model, -0.9, 0.75, 0.15, 0.4)
	add(model, BALL, Vector3.new(0.4, 0.3, 0.3), CFrame.new(0, 0.2, -1.0), darker(color, 0.5))
end

function Creatures.squid(model, color, def)
	add(model, BALL, Vector3.new(1.7, 1.7, 3.6), CFrame.new(0, 0, 0.9), color)
	add(model, "Wedge", Vector3.new(0.2, 0.9, 0.9), CFrame.new(0, 0, 0), color)
	for _, side in { -1, 1 } do
		local f = fin(model, Vector3.new(1.4, 0.15, 1.0), CFrame.new(side * 0.75, 0, 2.45) * CFrame.Angles(0, side * 0.5, 0), lighter(color, 0.25))
		anim(f, "fin", Vector3.new(side * 0.4, 0, 2.4), if side < 0 then 0 else math.pi)
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		tentacle(model, Vector3.new(math.cos(a) * 0.45, math.sin(a) * 0.45, -0.9), Vector3.new(math.cos(a) * 0.15, math.sin(a) * 0.15, -1).Unit, 5, 0.45, darker(color, 0.9), i)
	end
	eyes(model, -0.45, 0.62, 0.3, 0.62)
	cheeks(model, -0.4, 0.75, -0.25, 0.35)
end

function Creatures.jelly(model, color, def)
	local bell = add(model, BALL, Vector3.new(2.5, 1.8, 2.5), CFrame.new(0, 0.6, 0), color, Enum.Material.Glass)
	bell.Transparency = 0.25
	add(model, BALL, Vector3.new(1.5, 1.0, 1.5), CFrame.new(0, 0.55, 0), lighter(color, 0.4), Enum.Material.Neon).Transparency = 0.2
	add(model, BALL, Vector3.new(2.6, 0.35, 2.6), CFrame.new(0, -0.15, 0), lighter(color, 0.3), Enum.Material.Glass).Transparency = 0.3
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local from = Vector3.new(math.cos(a) * 0.75, -0.4, math.sin(a) * 0.75)
		for j = 0, 4 do
			local seg = add(model, BALL, Vector3.one * (0.32 - j * 0.03), CFrame.new(from + Vector3.new(0, -j * 0.38, 0)), color, Enum.Material.Neon)
			seg.Transparency = 0.15
			anim(seg, "wave", nil, i + j * 0.7)
		end
	end
	eyes(model, -1.05, 0.38, 0.6, 0.45)
	cheeks(model, -1.05, 0.72, 0.3, 0.3)
end

function Creatures.angler(model, color, def)
	add(model, BALL, Vector3.new(2.3, 2.2, 2.6), CFrame.new(), color)
	add(model, BALL, Vector3.new(1.9, 1.3, 2.2), CFrame.new(0, -0.45, -0.1), lighter(color, 0.3))
	for _, side in { -1, 1 } do
		local lobe = fin(model, Vector3.new(0.2, 0.7, 1.3), CFrame.new(0, side * 0.4, 1.6) * CFrame.Angles(side * -0.6, 0, 0), darker(color))
		anim(lobe, "tail", Vector3.new(0, 0, 1.2))
		local f = fin(model, Vector3.new(0.15, 0.6, 0.8), CFrame.new(side * 1.1, -0.3, 0.1) * CFrame.Angles(0, side * 0.5, side * 0.5), darker(color))
		anim(f, "fin", Vector3.new(side * 1.0, -0.3, 0), if side < 0 then 0 else math.pi)
	end
	-- the glowing lure
	local stalkFrom, stalkTo = Vector3.new(0, 1.0, -0.3), Vector3.new(0, 1.85, -1.4)
	local middle = (stalkFrom + stalkTo) / 2
	add(model, CYL, Vector3.new((stalkTo - stalkFrom).Magnitude, 0.12, 0.12), CFrame.lookAt(middle, stalkTo) * CFrame.Angles(0, math.pi / 2, 0), darker(color))
	local lure = add(model, BALL, Vector3.one * 0.6, CFrame.new(0, 1.85, -1.4), Color3.fromRGB(255, 255, 150), Enum.Material.Neon)
	anim(lure, "wave", nil, 0)
	-- big mouth with little teeth
	add(model, BALL, Vector3.new(1.5, 0.45, 0.4), CFrame.new(0, -0.35, -1.2), darker(color, 0.35))
	for i = -2, 2 do
		add(model, "Wedge", Vector3.new(0.14, 0.25, 0.1), CFrame.new(i * 0.28, -0.2, -1.32) * CFrame.Angles(math.pi, 0, 0), WHITE)
	end
	eyes(model, -0.85, 0.65, 0.45, 0.6)
end

function Creatures.ray(model, color, def)
	add(model, BALL, Vector3.new(1.6, 0.7, 2.6), CFrame.new(), color)
	add(model, BALL, Vector3.new(1.4, 0.4, 2.2), CFrame.new(0, -0.2, 0), lighter(color))
	for _, side in { -1, 1 } do
		local wing = add(model, BALL, Vector3.new(2.4, 0.3, 2.0), CFrame.new(side * 1.3, 0, -0.1) * CFrame.Angles(0, side * 0.35, 0), color)
		anim(wing, "fin", Vector3.new(side * 0.6, 0, 0), if side < 0 then 0 else math.pi)
	end
	local tail = add(model, CYL, Vector3.new(2.6, 0.18, 0.18), CFrame.new(0, 0, 2.4) * CFrame.Angles(0, math.pi / 2, 0), darker(color))
	anim(tail, "tail", Vector3.new(0, 0, 1.2))
	eyes(model, -0.9, 0.42, 0.35, 0.42)
	cheeks(model, -1.0, 0.55, 0.05, 0.3)
end

function Creatures.dragon(model, color, def)
	for i = 0, 6 do
		local k = 1 - i * 0.09
		local z = -1.5 + i * 0.8
		local seg = add(model, BALL, Vector3.new(1.2 * k, 1.2 * k, 1.3), CFrame.new(0, 0, z), if i % 2 == 0 then color else darker(color, 0.85))
		anim(seg, "wave", nil, i * 0.7)
		local belly = add(model, BALL, Vector3.new(0.9 * k, 0.6 * k, 1.1), CFrame.new(0, -0.35 * k, z), lighter(color, 0.6))
		anim(belly, "wave", nil, i * 0.7)
		local spike = add(model, "Wedge", Vector3.new(0.12, 0.5 * k, 0.6), CFrame.new(0, 0.75 * k, z), def.accent or Color3.fromRGB(255, 220, 120))
		anim(spike, "wave", nil, i * 0.7)
	end
	add(model, BALL, Vector3.new(1.4, 1.2, 1.9), CFrame.new(0, 0.25, -2.5), color)
	add(model, BALL, Vector3.new(1.0, 0.6, 1.0), CFrame.new(0, -0.05, -3.2), lighter(color, 0.4))
	for _, side in { -1, 1 } do
		add(model, CYL, Vector3.new(1.0, 0.16, 0.16), CFrame.new(side * 0.4, 1.05, -2.2) * CFrame.Angles(0, 0, math.pi / 2 + side * 0.35) * CFrame.Angles(0, 0.5, 0), Color3.fromRGB(255, 230, 150))
		local whisker = add(model, CYL, Vector3.new(1.4, 0.08, 0.08), CFrame.new(side * 0.9, -0.05, -3.2) * CFrame.Angles(0, side * 0.6, 0), Color3.fromRGB(255, 230, 150))
		anim(whisker, "fin", Vector3.new(side * 0.4, -0.05, -3.2), if side < 0 then 0 else math.pi)
		local leg = add(model, BALL, Vector3.new(0.4, 0.8, 0.4), CFrame.new(side * 0.6, -0.6, -0.8), darker(color, 0.8))
		anim(leg, "fin", Vector3.new(side * 0.5, -0.3, -0.8), if side < 0 then 0 else math.pi)
	end
	eyes(model, -2.9, 0.5, 0.5, 0.5)
	cheeks(model, -3.0, 0.55, 0.05, 0.35)
end

local animCache: { [Model]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any

-- Makes creatures built here swim: tails wag, fins flap, eels and tentacles wave.
-- Call it after moving the model (PivotTo). Real models from the Creator Store are left alone.
function ModelLib.animate(model: Model, t: number)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local parts = animCache[model]
	if parts == nil then
		parts = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Anim") then
				table.insert(parts, d)
			end
		end
		animCache[model] = parts
	end
	if #parts == 0 then
		return
	end
	local scale = model:GetScale()
	local rootCf = root.CFrame
	for _, part in parts do
		local base = part:GetAttribute("Base") :: CFrame
		local pivot = (part:GetAttribute("Pivot") :: Vector3) * scale
		local phase = part:GetAttribute("Phase") or 0
		local kind = part:GetAttribute("Anim")
		local scaled = CFrame.new(base.Position * scale) * base.Rotation
		local cf
		if kind == "tail" then
			local swing = CFrame.new(pivot) * CFrame.Angles(0, math.sin(t * 9 + phase) * 0.4, 0) * CFrame.new(-pivot)
			cf = swing * scaled
		elseif kind == "fin" then
			local flap = CFrame.new(pivot) * CFrame.Angles(0, 0, math.sin(t * 6 + phase) * 0.35) * CFrame.new(-pivot)
			cf = flap * scaled
		else
			cf = CFrame.new(math.sin(t * 4 - phase) * 0.18 * scale, math.cos(t * 3 - phase) * 0.05 * scale, 0) * scaled
		end
		part.CFrame = rootCf * cf
	end
end

-- Placeholder treasures, built ~1.5 studs across.
local Treasures = {}
local GOLD = Enum.Material.Metal

function Treasures.coin(model, color)
	add(model, CYL, Vector3.new(0.25, 1.4, 1.4), CFrame.new(), color, GOLD)
end
function Treasures.star(model, color)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		add(model, BALL, Vector3.new(0.45, 0.3, 1.0), CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.5), color)
	end
	add(model, BALL, Vector3.new(0.6, 0.35, 0.6), CFrame.new(), lighter(color, 0.3))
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
		build(m, def.color, def)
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
