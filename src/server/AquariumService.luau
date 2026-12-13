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
	return math.floor(entry.income * Config.SELL_SECONDS * PlayerState.cashMult(data))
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
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and plot.owner == player then
			face.Image = image
		end
	end)
end

local function render(player: Player, data)
	local plot = byPlayer[player]
	if not plot then
		return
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
	for _, plot in plots do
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
	if plot.ownerBoard then
		plot.ownerBoard:Destroy()
		plot.ownerBoard = nil
		plot.ownerIncome = nil
	end
	byPlayer[player] = nil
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
	local cashMult = PlayerState.cashMult(data)
	local creatures = {}
	for i, entry in data.aquarium do
		creatures[i] = {
			id = entry.id,
			rarity = entry.rarity,
			size = entry.size,
			mutation = entry.mutation,
			income = entry.income * cashMult,
			sell = sellValue(data, entry),
		}
	end
	remotes.Aquarium:FireClient(player, {
		creatures = creatures,
		slots = slots,
		discovered = data.discovered,
		mutations = data.mutations,
		pages = data.pages,
	})
end

local function onAction(player: Player, action, index)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading..."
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
	end
	remotes.AquariumAction.OnServerInvoke = onAction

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
