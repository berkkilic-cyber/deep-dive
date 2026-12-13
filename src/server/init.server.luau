-- Deep Dive server entry point.
-- Loads real models, builds the world, then wires up each game system.

local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Remotes = require(script.Remotes)
local AssetLoader = require(script.AssetLoader)
local WorldBuilder = require(script.WorldBuilder)
local DataService = require(script.DataService)
local PlayerState = require(script.PlayerState)
local AquariumService = require(script.AquariumService)
local TrainingService = require(script.TrainingService)
local DiveService = require(script.DiveService)
local ShopService = require(script.ShopService)
local TravelService = require(script.TravelService)
local RebirthService = require(script.RebirthService)
local RewardsService = require(script.RewardsService)
local StoreService = require(script.StoreService)
local SocialService = require(script.SocialService)
local LeaderboardService = require(script.LeaderboardService)
local VisitService = require(script.VisitService)

local remotes = Remotes.create()
AssetLoader.load()
local world = WorldBuilder.build()

-- Start every system on its own: if one has a problem it prints a clear red line in the
-- Output window and the rest of the game still works.
local function start(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn(("[DeepDive] %s could not start: %s"):format(name, tostring(err)))
	end
end
start("Data", function()
	DataService.init()
end)
start("Aquarium", function()
	AquariumService.init(world.plots, remotes)
end)
start("Training", function()
	TrainingService.init(world.stations, remotes)
end)
start("Diving", function()
	DiveService.init(remotes, world.worlds, world.hubSpawn)
end)
start("Shop", function()
	ShopService.init(remotes)
end)
start("Travel", function()
	TravelService.init(remotes, world.worlds, world.hubSpawn)
end)
start("Rebirth", function()
	RebirthService.init(remotes, world.hubSpawn)
end)
start("Rewards", function()
	RewardsService.init(remotes)
end)
start("Store", function()
	StoreService.init(remotes)
end)
start("Social", function()
	SocialService.init()
end)
start("Leaderboards", function()
	LeaderboardService.init(world.boards)
end)
start("Visit", function()
	VisitService.init(remotes)
end)
print(("[DeepDive] %s server ready: %d training stations, %d aquarium plots."):format(tostring(Config.VERSION), #world.stations, #world.plots))

-- the tutorial just saves how far you got
remotes.TutorialProgress.OnServerEvent:Connect(function(player, step)
	local data = DataService.get(player)
	if data and typeof(step) == "number" and step >= (data.tutorialStep or 1) and step <= 100 then
		data.tutorialStep = math.floor(step)
		player:SetAttribute("TutorialStep", data.tutorialStep)
	end
end)

local function onPlayerAdded(player: Player)
	local data = DataService.load(player)
	if not data then
		return -- left while loading
	end
	StoreService.checkPasses(player, data) -- game passes bought on the website count too
	PlayerState.createLeaderstats(player)
	AquariumService.assign(player)
	SocialService.onJoin(player)
	AquariumService.refresh(player) -- draws the tank, syncs stats, sends the aquarium panel
	RewardsService.onJoin(player, data) -- offline earnings + daily reward popups

	local function onCharacter(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("RightHand", 3)
		DiveService.equip(player)
		AquariumService.showCarry(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	DiveService.removePlayer(player)
	TrainingService.removePlayer(player)
	TravelService.removePlayer(player)
	RewardsService.removePlayer(player)
	AquariumService.release(player)
	DataService.release(player)
end)
