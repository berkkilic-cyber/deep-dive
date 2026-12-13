-- Deep Dive client entry point: builds the screen and hooks up every piece.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local UiKit = require(script.UiKit)
local Juice = require(script.Juice)
local Hud = require(script.Hud)
local TrainButton = require(script.TrainButton)
local TrainFx = require(script.TrainFx)
local DiveController = require(script.DiveController)
local Shop = require(script.Shop)
local Aquarium = require(script.Aquarium)
local WorldsPanel = require(script.WorldsPanel)
local Rebirth = require(script.Rebirth)
local Store = require(script.Store)
local Rewards = require(script.Rewards)
local Codes = require(script.Codes)
local Visit = require(script.Visit)
local Settings = require(script.Settings)
local WorldFx = require(script.WorldFx)
local Tutorial = require(script.Tutorial)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local hud = Hud.create(player)
Juice.init(hud.screen)

-- Left side buttons: big icons with their names underneath, in a grid.
-- The grid shrinks on small (phone) screens, and hidden buttons leave no gap.
local sideGrid = UiKit.new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.46, 0),
	Size = UDim2.fromOffset(280, 380),
	BackgroundTransparency = 1,
	Parent = hud.screen,
})
UiKit.new("UIGridLayout", {
	CellSize = UDim2.fromOffset(84, 84),
	CellPadding = UDim2.fromOffset(8, 10),
	FillDirectionMaxCells = 3,
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Parent = sideGrid,
})
local gridScale = UiKit.new("UIScale", { Parent = sideGrid })
local function fitGrid()
	gridScale.Scale = math.clamp(hud.screen.AbsoluteSize.Y / 760, 0.6, 1)
end
hud.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
fitGrid()
local order = 0
local function sideButton(text: string, icon: string): TextButton
	order += 1
	return UiKit.iconButton({ Text = text, LayoutOrder = order, Parent = sideGrid }, icon)
end
local shopButton = sideButton("SHOP", "🛒")
local aquariumButton = sideButton("AQUARIUM", "🐠")
local rebirthButton = sideButton("REBIRTH", "rebirth")
local worldsButton = sideButton("WORLDS", "🌍")
local bookButton = sideButton("BOOK", "📘")
local visitButton = sideButton("VISIT", "👀")
local storeButton = sideButton("STORE", "💎")
local codesButton = sideButton("CODES", "🎁")
local dailyButton = sideButton("DAILY!", "📅")
dailyButton.Visible = false
local groupButton = sideButton("FREE LUNGS!", "🫁")
local potionButton = sideButton("POTION", "🧪")
potionButton.Visible = false
local settingsButton = UiKit.button({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 284, 1, -16),
	Size = UDim2.fromOffset(44, 44),
	Text = "⚙️",
	BackgroundColor3 = Color3.fromRGB(110, 110, 130),
	Parent = hud.screen,
})

-- RUN: tap once to run, tap again to walk (R on a keyboard)
local running = false
local runButton = UiKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -290),
	Size = UDim2.fromOffset(120, 48),
	Text = "🏃 RUN",
	BackgroundColor3 = Color3.fromRGB(110, 110, 130),
	Parent = hud.screen,
})
local function applyRun()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local diving = player:GetAttribute("Diving") == true
	if humanoid and not diving then
		humanoid.WalkSpeed = if running then Config.RUN_SPEED else Config.WALK_SPEED
	end
	runButton.Text = if running then "🏃 RUN: ON" else "🏃 RUN"
	runButton.BackgroundColor3 = if running then Color3.fromRGB(255, 150, 40) else Color3.fromRGB(110, 110, 130)
	runButton.Visible = not diving
end
local function toggleRun()
	running = not running
	applyRun()
	Juice.play("Ping", 0.3, if running then 1.3 else 0.9)
end
runButton.Activated:Connect(toggleRun)
game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.R then
		toggleRun()
	end
end)
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid", 10)
	applyRun()
end)
player:GetAttributeChangedSignal("Diving"):Connect(function()
	task.wait(0.1) -- after the server puts your walking speed back
	applyRun()
end)
applyRun()

TrainButton.init(player, hud, remotes)
TrainFx.init(player)
local dive = DiveController.init(hud, remotes)
Shop.init(player, hud, remotes, shopButton)
Aquarium.init(player, hud, remotes, aquariumButton, bookButton)
WorldsPanel.init(player, hud, remotes, worldsButton)
Rebirth.init(player, hud, remotes, rebirthButton)
Store.init(player, hud, remotes, storeButton, groupButton)
Rewards.init(player, hud, remotes, { daily = dailyButton, potion = potionButton })
Codes.init(hud, remotes, codesButton)
Visit.init(player, hud, remotes, visitButton)
Settings.init(hud, settingsButton)
WorldFx.init(hud, remotes)
Tutorial.init(hud, remotes, { shop = shopButton, rebirth = rebirthButton, dive = dive })

-- the left buttons get out of the way while you dive (so you can see)
player:GetAttributeChangedSignal("Diving"):Connect(function()
	sideGrid.Visible = player:GetAttribute("Diving") ~= true
end)

local notify = remotes:WaitForChild("Notify") :: RemoteEvent
notify.OnClientEvent:Connect(function(text: string, color: Color3?)
	hud.toast(text, color or Color3.fromRGB(255, 200, 120))
end)
