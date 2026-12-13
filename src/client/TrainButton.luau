-- The big TRAIN button at the bottom of the screen. It shows while you stand in a training
-- pool (the pool's sign says its bonus). Away from a pool it becomes GO TRAIN, which takes you
-- to the best pool you've opened. With the Auto Train pass, switch AUTO on and it trains for
-- you anywhere, even while you dive.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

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
	local goTrain = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(190, 70),
		Text = "GO TRAIN",
		BackgroundColor3 = Color3.fromRGB(255, 150, 40),
		Visible = false,
		Parent = hud.screen,
	})
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	goTrain.Activated:Connect(function()
		local ok, message = travel:InvokeServer("Train")
		if message and message ~= "" then
			hud.toast(message, if ok then Color3.fromRGB(140, 220, 255) else Color3.fromRGB(255, 120, 120))
		end
	end)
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

	-- TRAIN shows in a training pool, GO TRAIN anywhere else, neither while diving
	local pools: { Model } = {}
	local nextScan = 0
	local function atPool(): boolean
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local world = workspace:FindFirstChild("World")
		if not root or not world then
			return false
		end
		if os.clock() > nextScan then
			nextScan = os.clock() + (if #pools == 0 then 2 else 30)
			table.clear(pools)
			for _, d in world:GetDescendants() do
				if d.Name == "TrainingPool" and d:IsA("Model") then
					table.insert(pools, d)
				end
			end
		end
		for _, pool in pools do
			if pool.PrimaryPart then
				local offset = root.Position - pool.PrimaryPart.Position
				local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
				local allowed = pool:GetAttribute("VipOnly") ~= true or player:GetAttribute("Pass_VIP") == true
				if allowed and flat <= Config.TRAINING_SPOT_RADIUS and math.abs(offset.Y) < 20 then
					return true
				end
			end
		end
		return false
	end
	local nextCheck = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextCheck then
			return
		end
		nextCheck = now + 0.25
		local diving = player:GetAttribute("Diving") == true
		local here = not diving and atPool()
		button.Visible = here
		goTrain.Visible = not diving and not here
	end)

	return { button = button, goTrain = goTrain }
end

return TrainButton
