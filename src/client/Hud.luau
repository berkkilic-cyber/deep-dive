-- The HUD: a Lungs bar across the top (up to your limit) with luck and rebirths under it,
-- and your cash and cash per second at the bottom left. Plus toast messages and "+5" pops over your head.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Hud = {}

local LUNG_BLUE = Color3.fromRGB(120, 210, 255)

function Hud.create(player: Player)
	local screen = UiKit.new("ScreenGui", {
		Name = "DeepDiveHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Lungs: a big bar across the top middle, filling up to your limit
	local lungFrame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(400, 40),
		BackgroundColor3 = Color3.fromRGB(15, 20, 40),
		Parent = screen,
	}, { UiKit.corner(10), UiKit.stroke(4, Color3.fromRGB(15, 10, 30)) })
	local barBack = UiKit.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ClipsDescendants = true, Parent = lungFrame })
	local barFill = UiKit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = LUNG_BLUE, BorderSizePixel = 0, Parent = barBack }, { UiKit.corner(8) })
	UiKit.gloss(barFill)
	local lungLabel = UiKit.label({ Position = UDim2.fromOffset(12, 4), Size = UDim2.new(0.5, -12, 1, -8), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = lungFrame })
	local limitLabel = UiKit.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.new(0.5, -12, 1, -12), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Text = "", Parent = lungFrame })
	local infoLabel = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 50),
		Size = UDim2.fromOffset(250, 24),
		TextColor3 = Color3.fromRGB(255, 220, 120),
		BackgroundTransparency = 0.25,
		BackgroundColor3 = Color3.fromRGB(15, 20, 40),
		Parent = screen,
	})
	UiKit.corner(8).Parent = infoLabel
	UiKit.new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = infoLabel })
	-- Roblox's own player list sits in the top right corner. On a narrow screen it would
	-- cover the Lungs bar, so it is hidden there (Roblox does the same on phones).
	local function fitTop()
		local narrow = screen.AbsoluteSize.X < 1000
		pcall(function()
			game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not narrow)
		end)
		local width = math.clamp(screen.AbsoluteSize.X - 240, 220, 400)
		lungFrame.Size = UDim2.fromOffset(width, 40)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTop)
	task.defer(fitTop)

	-- cash: bottom left, a money icon with the amount and what you earn per second
	local cashFrame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(260, 76),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	UiKit.new("TextLabel", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Font = UiKit.FONT, TextScaled = true, Text = "💰", Parent = cashFrame })
	local cashLabel = UiKit.label({ Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 0, 44), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(120, 255, 120), Parent = cashFrame })
	UiKit.new("TextLabel", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(7, 46), BackgroundTransparency = 1, Font = UiKit.FONT, TextScaled = true, Text = "🐠", Parent = cashFrame })
	local cpsLabel = UiKit.label({ Position = UDim2.fromOffset(50, 46), Size = UDim2.new(1, -50, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 225, 90), Parent = cashFrame })
	for _, l in { cashLabel, cpsLabel, lungLabel, limitLabel } do
		local stroke = l:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 3
			stroke.Color = Color3.fromRGB(20, 15, 40)
		end
	end

	local toastLabel = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromOffset(560, 40),
		Visible = false,
		ZIndex = 60,
		Parent = screen,
	})
	local toastToken = 0
	local function toast(text: string, color: Color3?)
		if text == "" then
			return
		end
		toastToken += 1
		local token = toastToken
		toastLabel.Text = text
		toastLabel.TextColor3 = color or Color3.new(1, 1, 1)
		toastLabel.Visible = true
		Juice.punch(toastLabel, 0.15)
		task.delay(2.8, function()
			if token == toastToken then
				toastLabel.Visible = false
			end
		end)
	end

	-- "+5" floating up from your head (in the 3D world)
	local function headPop(text: string, color: Color3)
		local character = player.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		if not head then
			return
		end
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(120, 50)
		gui.StudsOffset = Vector3.new(math.random(-15, 15) / 10, 2, 0)
		gui.AlwaysOnTop = true
		gui.Adornee = head
		local l = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color, Parent = gui })
		gui.Parent = screen
		local rise = TweenService:Create(gui, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = gui.StudsOffset + Vector3.new(0, 4, 0) })
		TweenService:Create(l, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		rise.Completed:Once(function()
			gui:Destroy()
		end)
		rise:Play()
	end

	-- cash counts up smoothly and pops "+$5" every time it grows
	local shownCash = Instance.new("NumberValue")
	shownCash.Changed:Connect(function(value)
		cashLabel.Text = Format.cash(math.floor(value + 0.5))
	end)
	local lastCash: number? = nil
	local function cashChanged(cash: number)
		if lastCash ~= nil and cash ~= lastCash then
			local diff = cash - lastCash
			local big = math.abs(diff) >= math.max(lastCash * 0.25, 50)
			if diff > 0 and big then
				Juice.floatText("+" .. Format.cash(diff), Color3.fromRGB(120, 255, 120), UDim2.new(0, math.random(200, 280), 1, -90), Vector2.new(200, 50))
			elseif diff < 0 then
				Juice.floatText("-" .. Format.cash(-diff), Color3.fromRGB(255, 110, 110), UDim2.new(0, math.random(200, 280), 1, -90))
			end
			Juice.punch(cashFrame, if big then 0.2 else 0.04)
			TweenService:Create(shownCash, TweenInfo.new(if big then 0.5 else 1, if big then Enum.EasingStyle.Quad else Enum.EasingStyle.Linear, Enum.EasingDirection.Out), { Value = cash }):Play()
		else
			shownCash.Value = cash
			cashLabel.Text = Format.cash(cash)
		end
		lastCash = cash
	end

	local lastLungs: number? = nil
	local function refresh()
		local cash = player:GetAttribute("Cash")
		if typeof(cash) == "number" and cash ~= lastCash then
			cashChanged(cash)
		end
		cpsLabel.Text = "+" .. Format.cash(player:GetAttribute("CashPerSecond") or 0) .. "/s"
		local lungs = player:GetAttribute("Lungs") or 0
		local limit = player:GetAttribute("LungLimit") or 1000
		lungLabel.Text = "🫁 LUNGS"
		local share
		if limit < 0 then
			share = 1
			limitLabel.Text = Format.number(lungs) .. " (no limit)"
		else
			share = math.clamp(lungs / limit, 0, 1)
			limitLabel.Text = if lungs >= limit then "FULL! REBIRTH!" else Format.number(lungs) .. " / " .. Format.number(limit)
		end
		TweenService:Create(barFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(share, 1) }):Play()
		barFill.BackgroundColor3 = if limit > 0 and lungs >= limit then Color3.fromRGB(255, 120, 220) else LUNG_BLUE
		local luck = player:GetAttribute("Luck") or 1
		infoLabel.Text = ("Luck x%.2f    Rebirth %d"):format(luck, player:GetAttribute("Rebirths") or 0)
		if lastLungs and lungs > lastLungs then
			local gain = lungs - lastLungs
			Juice.punch(lungFrame, 0.04)
			headPop("+" .. Format.number(gain), LUNG_BLUE)
		end
		if typeof(player:GetAttribute("Lungs")) == "number" then
			lastLungs = lungs
		end
	end
	for _, name in { "Cash", "CashPerSecond", "Lungs", "LungLimit", "Luck", "Rebirths" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	-- which build this is (so an old copy is easy to spot)
	local version = UiKit.label({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -6, 1, -4),
		Size = UDim2.fromOffset(90, 18),
		Text = "Deep Dive " .. tostring(Config.VERSION),
		TextColor3 = Color3.fromRGB(220, 230, 255),
		TextTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = screen,
	})
	version.Name = "Version"

	return { screen = screen, toast = toast, headPop = headPop, lungFrame = lungFrame }
end

return Hud
