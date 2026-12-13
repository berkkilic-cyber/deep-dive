-- Your aquarium: every creature you catch swims in your glass tank in the hub and earns
-- cash every second. Everyone's tank stands side by side, so the whole server sees your
-- rare catches. When the tank is full, a better catch pushes out the weakest creature
-- (which is sold), and a worse catch is sold straight away.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Rolls = require(ReplicatedStorage.Shared.Rolls)
local Format = require(ReplicatedStorage.Shared.Format)
local ModelLib = require(ReplicatedStorage.Shared.ModelLib)
local DataService = require(script.Parent.DataService)
local Build = require(script.Parent.Build)
local PlayerState = require(script.Parent.PlayerState)

local AquariumService = {}

local remotes
local plots = {}
local byPlayer: { [Player]: any } = {}

local CASH_GREEN = Color3.fromRGB(120, 255, 120)

local function sortAquarium(data)
	table.sort(data.aquarium, function(a, b)
		return a.income > b.income
	end)
end

local function sellValue(data, entry): number
	return math.floor(PlayerState.creatureIncome(data, entry) * Config.SELL_SECONDS)
end

----------------------------------------------------------------------------
-- Drawing a tank (client/Visit.luau draws visited aquariums the same way)
----------------------------------------------------------------------------
-- Puts a creature model in a tank and tags it so every client makes it swim.
function AquariumService.placeCreature(parent: Instance, entry, index: number, tankCenter: CFrame, tankSize: Vector3)
	local def = Worlds.creatures[entry.id]
	if not def then
		return
	end
	local size = Rolls.get(entry.size)
	local scale = if size then size.scale else 1
	local model = ModelLib.creature(def, 1)
	ModelLib.fit(model, math.clamp(def.length * scale * 0.6, 1.6, 8))
	ModelLib.decorate(model, entry.rarity, entry.mutation)
	local rng = Random.new(index * 7919)
	local half = tankSize / 2
	local home = tankCenter * CFrame.new(rng:NextNumber(-half.X * 0.6, half.X * 0.6), rng:NextNumber(-half.Y * 0.5, half.Y * 0.5), rng:NextNumber(-half.Z * 0.5, half.Z * 0.5))
	model:PivotTo(home)
	model:SetAttribute("Home", home.Position)
	model:SetAttribute("Radius", math.min(half.X, half.Z) * 0.35)
	model:SetAttribute("Speed", rng:NextNumber(0.4, 0.9))
	model:SetAttribute("Phase", rng:NextNumber(0, math.pi * 2))
	CollectionService:AddTag(model, "Swimmer")
	model.Parent = parent
end

local function makeOwnerBoard(plot, player: Player)
	local gui = Instance.new("BillboardGui")
	gui.Name = "OwnerBoard"
	gui.Size = UDim2.fromOffset(260, 150)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.MaxDistance = 300
	gui.LightInfluence = 0
	gui.Adornee = plot.signPost

	local face = Instance.new("ImageLabel")
	face.AnchorPoint = Vector2.new(0.5, 0)
	face.Position = UDim2.fromScale(0.5, 0)
	face.Size = UDim2.fromOffset(70, 70)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = face

	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(0, 72)
	name.Size = UDim2.new(1, 0, 0, 34)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0
	name.Text = player.DisplayName .. "'s Aquarium"
	name.Parent = gui

	local income = name:Clone()
	income.Name = "Income"
	income.Position = UDim2.fromOffset(0, 106)
	income.Size = UDim2.new(1, 0, 0, 40)
	income.TextColor3 = CASH_GREEN
	income.Text = "$0/s"
	income.Parent = gui

	gui.Parent = plot.signPost
	plot.ownerBoard = gui
	plot.ownerIncome = income
	plot.ownerName = name
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and plot.owner == player then
			face.Image = image
		end
	end)
end

-- The tank's look for its upgrade tier: frame color, plants, coral, bubbles, lights, gold.
local function dressTank(plot, level: number)
	local tier = Config.AQUARIUM_TIERS[level] or Config.AQUARIUM_TIERS[1]
	plot.decor:ClearAllChildren()
	for _, part in plot.model:GetChildren() do
		if part:IsA("BasePart") and (part.Name == "Stand" or part.Name == "Lid") then
			part.Color = tier.frame
			part.Material = if level >= 6 then Enum.Material.Metal else Enum.Material.SmoothPlastic
			part.Reflectance = if level >= 6 then 0.25 else 0
		end
	end
	local center: CFrame = plot.tankCenter
	local size: Vector3 = plot.tankSize + Vector3.new(3, 3, 3)
	local floorY = -size.Y / 2 + 1
	local rng = Random.new(plot.index or 1)
	local function at(x: number, y: number, z: number): CFrame
		return center * CFrame.new(x, y, z)
	end
	local function piece(props)
		props.Anchored = true
		props.CanCollide = false
		props.CanQuery = false
		props.Parent = plot.decor
		return Build.part(props)
	end
	if level >= 2 then -- swaying seaweed
		for i = 1, 4 do
			local x, z = (i - 2.5) * size.X * 0.22, rng:NextNumber(-size.Z * 0.3, size.Z * 0.3)
			for j = 0, 3 do
				piece({ Shape = Enum.PartType.Ball, Size = Vector3.one * (1.1 - j * 0.15), CFrame = at(x + math.sin(j) * 0.3, floorY + 0.5 + j * 0.9, z), Color = Color3.fromRGB(60, 190, 90) })
			end
		end
	end
	if level >= 3 then -- coral and bubbles
		for i = 1, 3 do
			local x, z = rng:NextNumber(-size.X * 0.4, size.X * 0.4), rng:NextNumber(-size.Z * 0.3, size.Z * 0.3)
			for j = 1, 4 do
				piece({ Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(0.7, 1.3), CFrame = at(x + rng:NextNumber(-0.8, 0.8), floorY + rng:NextNumber(0.2, 1.4), z + rng:NextNumber(-0.8, 0.8)), Color = Color3.fromRGB(255, 110 + j * 20, 150) })
			end
		end
		local vent = piece({ Size = Vector3.new(1, 0.4, 1), CFrame = at(0, floorY, 0), Color = Color3.fromRGB(90, 90, 100) })
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		bubbles.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
		bubbles.Size = NumberSequence.new(0.4, 0.2)
		bubbles.Transparency = NumberSequence.new(0.2, 1)
		bubbles.Lifetime = NumberRange.new(2, 3)
		bubbles.Rate = 6
		bubbles.Speed = NumberRange.new(3, 5)
		bubbles.SpreadAngle = Vector2.new(10, 10)
		bubbles.EmissionDirection = Enum.NormalId.Top
		bubbles.Parent = vent
	end
	if level >= 4 then -- glowing trim around the stand
		for _, side in { -1, 1 } do
			piece({ Size = Vector3.new(size.X + 1.4, 0.3, 0.3), CFrame = at(0, -size.Y / 2 - 0.3, side * (size.Z / 2 + 0.6)), Color = tier.frame, Material = Enum.Material.Neon })
		end
		local light = Instance.new("PointLight")
		light.Color = tier.frame
		light.Range = 24
		light.Brightness = 2
		light.Parent = plot.decor:GetChildren()[#plot.decor:GetChildren()]
	end
	if level >= 5 then -- a treasure chest and gold coins on the sand
		piece({ Size = Vector3.new(2.4, 1.4, 1.6), CFrame = at(size.X * 0.32, floorY + 0.5, -size.Z * 0.2), Color = Color3.fromRGB(140, 90, 40), Material = Enum.Material.Wood })
		for i = 1, 8 do
			piece({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.8, 0.8), CFrame = at(size.X * 0.32 + rng:NextNumber(-1.8, 1.8), floorY + 0.1, -size.Z * 0.2 + rng:NextNumber(-1.4, 1.4)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(255, 210, 60), Material = Enum.Material.Metal })
		end
	end
	if level >= 7 then -- rainbow glow
		local rainbow = Instance.new("Model")
		rainbow.Name = "RainbowTrim"
		for _, side in { -1, 1 } do
			Build.part({ Size = Vector3.new(0.3, size.Y + 1, 0.3), CFrame = at(side * (size.X / 2 + 0.6), 0, -size.Z / 2 - 0.6), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, Parent = rainbow })
			Build.part({ Size = Vector3.new(0.3, size.Y + 1, 0.3), CFrame = at(side * (size.X / 2 + 0.6), 0, size.Z / 2 + 0.6), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, Parent = rainbow })
		end
		rainbow.Parent = plot.decor
		CollectionService:AddTag(rainbow, "Rainbow")
	end
	if plot.ownerName and plot.owner then
		plot.ownerName.Text = ("%s's %s"):format(plot.owner.DisplayName, tier.name)
	end
end

local function render(player: Player, data)
	local plot = byPlayer[player]
	if not plot then
		return
	end
	local _, level = PlayerState.aquariumTier(data)
	if plot.level ~= level then
		plot.level = level
		dressTank(plot, level)
	end
	plot.fish:ClearAllChildren()
	for index, entry in data.aquarium do
		AquariumService.placeCreature(plot.fish, entry, index, plot.tankCenter, plot.tankSize)
	end
	if plot.ownerIncome then
		plot.ownerIncome.Text = Format.cash(PlayerState.incomePerSecond(data)) .. "/s"
	end
end

----------------------------------------------------------------------------
-- Public
----------------------------------------------------------------------------
function AquariumService.assign(player: Player)
	-- the middle tanks fill up first, so your aquarium is close to everything
	local order = table.clone(plots)
	local middle = (#plots + 1) / 2
	table.sort(order, function(a, b)
		local da, db = math.abs(a.index - middle), math.abs(b.index - middle)
		if da == db then
			return a.index < b.index
		end
		return da < db
	end)
	for _, plot in order do
		if not plot.owner then
			plot.owner = player
			byPlayer[player] = plot
			plot.model:SetAttribute("OwnerUserId", player.UserId) -- the tutorial points here
			makeOwnerBoard(plot, player)
			return plot
		end
	end
	warn("[AquariumService] No free plot for " .. player.Name .. ". Set Max Players to " .. Config.MAX_PLAYERS .. " in Game Settings.")
	return nil
end

function AquariumService.release(player: Player)
	local plot = byPlayer[player]
	if not plot then
		return
	end
	plot.owner = nil
	plot.model:SetAttribute("OwnerUserId", 0)
	plot.fish:ClearAllChildren()
	plot.level = nil
	plot.ownerName = nil
	if plot.decor then
		dressTank(plot, 1)
	end
	if plot.ownerBoard then
		plot.ownerBoard:Destroy()
		plot.ownerBoard = nil
		plot.ownerIncome = nil
	end
	byPlayer[player] = nil
end

-- A spot a short walk in front of this player's own tank, facing it (where GO TO BASE lands).
function AquariumService.baseSpot(player: Player): CFrame?
	local plot = byPlayer[player]
	if not plot then
		return nil
	end
	local tank: Vector3 = plot.tankCenter.Position
	local stand = Vector3.new(tank.X, plot.model.PrimaryPart.Position.Y + 3.5, tank.Z + 34)
	return CFrame.lookAt(stand, Vector3.new(tank.X, stand.Y, tank.Z))
end

-- Adds a caught creature. Returns "placed", "swapped" (pushed the weakest out) or "sold".
function AquariumService.add(_player: Player, data, entry): string
	local slots = PlayerState.aquariumSlots(data)
	if #data.aquarium < slots then
		table.insert(data.aquarium, entry)
		sortAquarium(data)
		return "placed"
	end
	sortAquarium(data)
	local worst = data.aquarium[#data.aquarium]
	if worst and entry.income > worst.income then
		data.aquarium[#data.aquarium] = entry
		data.cash += sellValue(data, worst)
		sortAquarium(data)
		return "swapped"
	end
	data.cash += sellValue(data, entry)
	return "sold"
end

----------------------------------------------------------------------------
-- Carrying: caught creatures ride in a bubble over your head until you bring them
-- to your own tank. Walk up to it and they jump in and start earning.
----------------------------------------------------------------------------
function AquariumService.showCarry(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	if not data or not character then
		return
	end
	local old = character:FindFirstChild("CarryNet")
	if old then
		old:Destroy()
	end
	local carry = data.carry or {}
	local head = character:FindFirstChild("Head")
	if #carry == 0 or not head or not head:IsA("BasePart") then
		return
	end
	local best = carry[1]
	for _, entry in carry do
		if entry.income > best.income then
			best = entry
		end
	end
	local net = Instance.new("Model")
	net.Name = "CarryNet"
	local bubble = Instance.new("Part")
	bubble.Name = "Bubble"
	bubble.Shape = Enum.PartType.Ball
	bubble.Size = Vector3.new(4.4, 4.4, 4.4)
	bubble.Color = Color3.fromRGB(150, 220, 255)
	bubble.Material = Enum.Material.Glass
	bubble.Transparency = 0.6
	bubble.CastShadow = false
	bubble.Parent = net
	net.PrimaryPart = bubble
	local def = Worlds.creatures[best.id]
	if def then
		local ok, model = pcall(function()
			local m = ModelLib.creature(def, 1)
			ModelLib.fit(m, 3)
			ModelLib.decorate(m, best.rarity, best.mutation)
			return m
		end)
		if ok and model then
			model:PivotTo(bubble.CFrame)
			model.Parent = net
		end
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(230, 44)
	gui.StudsOffset = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	gui.Adornee = bubble
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 240, 140)
	label.TextStrokeTransparency = 0
	label.Text = ("🐠 x%d  ➜ aquarium"):format(#carry)
	label.Parent = gui
	gui.Parent = bubble
	net:PivotTo(head.CFrame * CFrame.new(0, 4.2, 0))
	for _, d in net:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = head
			w.Part1 = d
			w.Parent = d
		end
	end
	net.Parent = character
end

-- Empties the net into the aquarium. Returns how many creatures were carried.
function AquariumService.deposit(player: Player, data): number
	local carry = data.carry or {}
	local count = #carry
	if count == 0 then
		return 0
	end
	local before = PlayerState.incomePerSecond(data)
	local sold = 0
	for _, entry in carry do
		if AquariumService.add(player, data, entry) == "sold" then
			sold += 1
		end
	end
	data.carry = {}
	AquariumService.refresh(player)
	AquariumService.showCarry(player)
	remotes.Deposited:FireClient(player, { count = count, sold = sold, income = PlayerState.incomePerSecond(data) - before })
	return count
end

local function depositStep()
	for player, data in DataService.all() do
		local plot = byPlayer[player]
		if not plot or #(data.carry or {}) == 0 or player:GetAttribute("Diving") then
			continue
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local offset = root.Position - plot.tankCenter.Position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude <= Config.DEPOSIT_RANGE and math.abs(offset.Y) < 20 then
				AquariumService.deposit(player, data)
			end
		end
	end
end

-- Redraws the tank and sends the aquarium panel its data.
function AquariumService.refresh(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	-- trim if slots went down (shouldn't happen, but keeps things safe)
	local slots = PlayerState.aquariumSlots(data)
	sortAquarium(data)
	while #data.aquarium > slots do
		local worst = table.remove(data.aquarium)
		data.cash += sellValue(data, worst)
	end
	render(player, data)
	PlayerState.sync(player)
	local creatures = {}
	for i, entry in data.aquarium do
		creatures[i] = {
			id = entry.id,
			rarity = entry.rarity,
			size = entry.size,
			mutation = entry.mutation,
			income = PlayerState.creatureIncome(data, entry),
			sell = sellValue(data, entry),
		}
	end
	remotes.Aquarium:FireClient(player, {
		creatures = creatures,
		slots = slots,
		discovered = data.discovered,
		mutations = data.mutations,
		pages = data.pages,
		level = select(2, PlayerState.aquariumTier(data)),
	})
end

local function onAction(player: Player, action, index)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading..."
	end
	if action == "upgrade" then
		local _, level = PlayerState.aquariumTier(data)
		local nextTier = Config.AQUARIUM_TIERS[level + 1]
		if not nextTier then
			return false, "Your aquarium is already the best!"
		end
		if data.cash < nextTier.cost then
			return false, ("You need %s more!"):format(Format.cash(nextTier.cost - data.cash))
		end
		data.cash -= nextTier.cost
		data.aquariumLevel = level + 1
		AquariumService.refresh(player)
		return true, ("%s! +%d slots, x%s income"):format(nextTier.name:upper(), nextTier.slots, tostring(nextTier.income))
	end
	if action == "sell" and typeof(index) == "number" then
		local entry = data.aquarium[index]
		if not entry then
			return false, "Nothing there."
		end
		table.remove(data.aquarium, index)
		local value = sellValue(data, entry)
		data.cash += value
		AquariumService.refresh(player)
		return true, "Sold for " .. Format.cash(value)
	end
	return false, "Unknown action."
end

function AquariumService.init(plotList, remoteTable)
	plots = plotList
	remotes = remoteTable
	for _, plot in plots do
		local fish = Instance.new("Folder")
		fish.Name = "Fish"
		fish.Parent = plot.model
		plot.fish = fish
		local decor = Instance.new("Folder")
		decor.Name = "Decor"
		decor.Parent = plot.model
		plot.decor = decor
	end
	remotes.AquariumAction.OnServerInvoke = onAction

	-- carried creatures jump into your tank when you walk up to it
	task.spawn(function()
		while true do
			task.wait(0.3)
			local ok, err = pcall(depositStep)
			if not ok then
				warn("[Aquarium] " .. tostring(err))
			end
		end
	end)

	-- the aquarium pays out every second
	task.spawn(function()
		while true do
			task.wait(1)
			for player, data in DataService.all() do
				local income = PlayerState.incomePerSecond(data)
				if income > 0 then
					data.cash += income
					PlayerState.sync(player)
				end
				local plot = byPlayer[player]
				if plot and plot.ownerIncome then
					plot.ownerIncome.Text = Format.cash(income) .. "/s"
				end
			end
		end
	end)
end

return AquariumService
