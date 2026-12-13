-- Training on screen:
--   * The TRAIN button at the bottom takes you to the best training station you've opened.
--   * Standing on a station you train by yourself; the bottom shows "TRAINING x4  +36 Lungs/s".
--   * Bonus bubbles (x2, x4, x10) pop up while you train: click them for a boost.
--   * With the Auto Train pass, AUTO trains you anywhere (x1), even while you dive.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local TrainButton = {}

local BUBBLE_COLORS = {
	[2] = Color3.fromRGB(60, 200, 255),
	[4] = Color3.fromRGB(180, 90, 255),
	[10] = Color3.fromRGB(255, 200, 40),
}

function TrainButton.init(player: Player, hud, remotes: Folder)
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	local setAuto = remotes:WaitForChild("SetAutoTrain") :: RemoteEvent
	local onBubble = remotes:WaitForChild("TrainBubble") :: RemoteEvent
	local popBubble = remotes:WaitForChild("PopBubble") :: RemoteEvent

	local button = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(190, 70),
		Text = "🏋 TRAIN",
		BackgroundColor3 = Color3.fromRGB(40, 150, 255),
		Parent = hud.screen,
	})
	button.Activated:Connect(function()
		local ok, message = travel:InvokeServer("Train")
		if message and message ~= "" then
			hud.toast(message, if ok then Color3.fromRGB(140, 220, 255) else Color3.fromRGB(255, 120, 120))
		end
	end)

	-- "TRAINING x4  +36 Lungs/s" while you stand on a station
	local status = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(460, 54),
		Text = "",
		TextColor3 = Color3.fromRGB(140, 255, 180),
		Visible = false,
		Parent = hud.screen,
	})
	local function refresh()
		local mult = player:GetAttribute("Station") or 0
		local diving = player:GetAttribute("Diving") == true
		if mult > 0 and not diving then
			status.Visible = true
			button.Visible = false
			status.Text = ("TRAINING x%d   +%s Lungs/s"):format(mult, Format.number(player:GetAttribute("StationRate") or 0))
		else
			status.Visible = false
			button.Visible = not diving
		end
	end
	for _, name in { "Station", "StationRate", "Diving" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	-- bonus bubbles
	onBubble.OnClientEvent:Connect(function(id: string, mult: number)
		local color = BUBBLE_COLORS[mult] or Color3.fromRGB(60, 200, 255)
		local size = if mult >= 10 then 110 else 90
		local bubble = UiKit.new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(math.random(25, 75) / 100, math.random(32, 62) / 100),
			Size = UDim2.fromOffset(0, 0),
			Text = "x" .. mult,
			Font = UiKit.FONT,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.1,
			AutoButtonColor = false,
			ZIndex = 20,
			Parent = hud.screen,
		}, { UiKit.corner(size), UiKit.stroke(4, Color3.new(1, 1, 1)), UiKit.new("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0) }) })
		TweenService:Create(bubble, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(size, size) }):Play()
		Juice.play("Ping", 0.3, 1.4)
		local popped = false
		-- gentle bob so it feels alive
		task.spawn(function()
			local start = bubble.Position
			local t0 = os.clock()
			while bubble.Parent and not popped do
				local t = os.clock() - t0
				bubble.Position = start + UDim2.fromOffset(0, math.sin(t * 3) * 8)
				task.wait()
			end
		end)
		bubble.Activated:Connect(function()
			if popped then
				return
			end
			popped = true
			popBubble:FireServer(id)
			Juice.play("Ping", 0.6, 1 + mult * 0.05)
			Juice.floatText("x" .. mult .. " BOOST!", color, bubble.Position)
			if mult >= 10 then
				Juice.confetti(25)
			end
			local pop = TweenService:Create(bubble, TweenInfo.new(0.15), { Size = UDim2.fromOffset(size * 1.4, size * 1.4), BackgroundTransparency = 1, TextTransparency = 1 })
			pop.Completed:Once(function()
				bubble:Destroy()
			end)
			pop:Play()
		end)
		task.delay(Config.BUBBLE_LIFETIME, function()
			if not popped and bubble.Parent then
				popped = true
				local fade = TweenService:Create(bubble, TweenInfo.new(0.3), { Size = UDim2.fromOffset(0, 0) })
				fade.Completed:Once(function()
					bubble:Destroy()
				end)
				fade:Play()
			end
		end)
	end)

	-- Auto Train pass switch
	local auto = UiKit.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, 104, 1, -20),
		Size = UDim2.fromOffset(110, 46),
		Text = "AUTO",
		BackgroundColor3 = Color3.fromRGB(200, 60, 60),
		Visible = Config.GamePasses.AutoTrain ~= 0,
		Parent = hud.screen,
	})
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

	-- stations you haven't opened yet look locked (grey, with a lock)
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local area = world and world:FindFirstChild("TrainingArea", true)
		if not area then
			return
		end
		local function paint()
			local rebirths = player:GetAttribute("Rebirths") or 0
			for _, station in area:GetChildren() do
				if station:IsA("Model") and station:GetAttribute("Mult") then
					local pass = station:GetAttribute("Pass")
					local open = if pass ~= "" then player:GetAttribute("Pass_" .. pass) == true else rebirths >= (station:GetAttribute("Rebirths") or 0)
					local pad = station:FindFirstChild("Pad") :: BasePart?
					if pad then
						local original = pad:GetAttribute("OpenColor")
						if typeof(original) ~= "Color3" then
							original = pad.Color
							pad:SetAttribute("OpenColor", original)
						end
						pad.Color = if open then original :: Color3 else Color3.fromRGB(90, 90, 100)
						pad.Material = if open then Enum.Material.Neon else Enum.Material.SmoothPlastic
						local lock = pad:FindFirstChild("Lock") :: BillboardGui?
						if not lock then
							lock = Instance.new("BillboardGui")
							lock.Name = "Lock"
							lock.Size = UDim2.fromOffset(70, 70)
							lock.StudsOffset = Vector3.new(0, 4, 0)
							lock.MaxDistance = 120
							UiKit.label({ Size = UDim2.fromScale(1, 1), Text = "🔒", Parent = lock })
							lock.Parent = pad
						end
						(lock :: BillboardGui).Enabled = not open
					end
				end
			end
		end
		player:GetAttributeChangedSignal("Rebirths"):Connect(paint)
		for _, s in Config.STATIONS do
			if s.pass then
				player:GetAttributeChangedSignal("Pass_" .. s.pass):Connect(paint)
			end
		end
		paint()
	end)

	return { button = button }
end

return TrainButton
