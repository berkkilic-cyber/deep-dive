-- The big TRAIN button at the bottom of the screen: tap it anywhere to grow your Lungs.
-- Stand at a training pool for its bonus (the sign says how much). With the Auto Train pass,
-- switch AUTO on and it trains for you, even while you dive.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local TrainButton = {}

function TrainButton.init(player: Player, hud, remotes: Folder)
	local train = remotes:WaitForChild("Train") :: RemoteEvent
	local setAuto = remotes:WaitForChild("SetAutoTrain") :: RemoteEvent

	local button = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(170, 70),
		Text = "TRAIN",
		BackgroundColor3 = Color3.fromRGB(40, 150, 255),
		Parent = hud.screen,
	})
	UiKit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -2),
		Size = UDim2.fromOffset(200, 20),
		Text = if UserInputService.TouchEnabled then "" else "(or press F)",
		TextColor3 = Color3.fromRGB(200, 230, 255),
		Parent = button,
	})
	local auto = UiKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, 94, 1, -20),
		Size = UDim2.fromOffset(110, 46),
		Text = "AUTO",
		BackgroundColor3 = Color3.fromRGB(200, 60, 60),
		Visible = Config.GamePasses.AutoTrain ~= 0,
		Parent = hud.screen,
	})

	local function tap()
		train:FireServer()
		Juice.punch(button, 0.12)
		Juice.play("Ping", 0.25, 1.6 + math.random() * 0.2)
	end
	button.Activated:Connect(tap)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F and button.Visible then
			tap()
		end
	end)

	local function owns(): boolean
		return player:GetAttribute("Pass_AutoTrain") == true
	end
	local function refreshAuto()
		local on = player:GetAttribute("AutoTrain") == true
		auto.Text = if not owns() then "AUTO 🔒" elseif on then "AUTO: ON" else "AUTO: OFF"
		auto.BackgroundColor3 = if on then Color3.fromRGB(60, 180, 75) else Color3.fromRGB(200, 60, 60)
	end
	auto.Activated:Connect(function()
		if not owns() then
			MarketplaceService:PromptGamePassPurchase(player, Config.GamePasses.AutoTrain)
			return
		end
		setAuto:FireServer(not (player:GetAttribute("AutoTrain") == true))
	end)
	player:GetAttributeChangedSignal("Pass_AutoTrain"):Connect(refreshAuto)
	player:GetAttributeChangedSignal("AutoTrain"):Connect(refreshAuto)
	refreshAuto()

	-- out of the way while diving (Auto Train keeps going)
	player:GetAttributeChangedSignal("Diving"):Connect(function()
		button.Visible = player:GetAttribute("Diving") ~= true
	end)

	return { button = button }
end

return TrainButton
