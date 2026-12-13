-- Deep Dive client entry point: builds the screen and hooks up every piece.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.UiKit)
local Juice = require(script.Juice)
local Hud = require(script.Hud)
local TrainButton = require(script.TrainButton)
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

-- Left side buttons, two columns under your Lungs
local function sideButton(text: string, color: Color3, column: number, row: number): TextButton
	return UiKit.button({
		Position = UDim2.new(0, 12 + (column - 1) * 132, 0, 162 + (row - 1) * 52),
		Size = UDim2.fromOffset(124, 46),
		Text = text,
		BackgroundColor3 = color,
		Parent = hud.screen,
	})
end
local shopButton = sideButton("SHOP", Color3.fromRGB(240, 150, 40), 1, 1)
local aquariumButton = sideButton("AQUARIUM", Color3.fromRGB(40, 170, 220), 2, 1)
local worldsButton = sideButton("WORLDS", Color3.fromRGB(60, 180, 120), 1, 2)
local rebirthButton = sideButton("REBIRTH", Color3.fromRGB(150, 80, 140), 2, 2)
UiKit.new("UIPadding", { PaddingLeft = UDim.new(0, 34), PaddingRight = UDim.new(0, 4), Parent = rebirthButton })
UiKit.rebirthIcon({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -2, 0.5, 0), Size = UDim2.fromOffset(30, 30), Parent = rebirthButton })
local bookButton = sideButton("BOOK", Color3.fromRGB(200, 160, 50), 1, 3)
local visitButton = sideButton("VISIT", Color3.fromRGB(150, 90, 230), 2, 3)
local storeButton = sideButton("STORE", Color3.fromRGB(60, 180, 75), 1, 4)
local codesButton = sideButton("CODES", Color3.fromRGB(230, 120, 60), 2, 4)
local dailyButton = sideButton("DAILY!", Color3.fromRGB(240, 170, 30), 1, 5)
dailyButton.Visible = false
local groupButton = sideButton("FREE LUNGS!", Color3.fromRGB(40, 190, 200), 2, 5)
local potionButton = sideButton("POTION", Color3.fromRGB(220, 70, 180), 1, 6)
potionButton.Visible = false
local settingsButton = UiKit.button({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -290),
	Size = UDim2.fromOffset(130, 44),
	Text = "SETTINGS",
	BackgroundColor3 = Color3.fromRGB(110, 110, 130),
	Parent = hud.screen,
})

local train = TrainButton.init(player, hud, remotes)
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
Tutorial.init(hud, remotes, { train = train.button, goTrain = train.goTrain, shop = shopButton, rebirth = rebirthButton, dive = dive })

-- the left buttons get out of the way while you dive (so you can see)
local sideButtons = { shopButton, aquariumButton, worldsButton, rebirthButton, bookButton, visitButton, storeButton, codesButton }
local wasVisible = {}
player:GetAttributeChangedSignal("Diving"):Connect(function()
	local diving = player:GetAttribute("Diving") == true
	for _, b in sideButtons do
		if diving then
			wasVisible[b] = b.Visible
			b.Visible = false
		else
			b.Visible = if wasVisible[b] == nil then true else wasVisible[b]
		end
	end
end)

local notify = remotes:WaitForChild("Notify") :: RemoteEvent
notify.OnClientEvent:Connect(function(text: string, color: Color3?)
	hud.toast(text, color or Color3.fromRGB(255, 200, 120))
end)
