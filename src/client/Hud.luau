-- Top of the screen: cash and cash per second, your Lungs (with a bar up to your limit),
-- luck and rebirths. Plus toast messages and "+5" pops over your head.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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

	-- cash (top middle)
	local cashFrame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(250, 78),
		BackgroundColor3 = Color3.fromRGB(20, 35, 60),
		BackgroundTransparency = 0.2,
		Parent = screen,
	}, { UiKit.corner(14) })
	local cashLabel = UiKit.label({ Size = UDim2.new(1, -16, 0.6, 0), Position = UDim2.fromOffset(8, 4), TextColor3 = Color3.fromRGB(120, 255, 120), Parent = cashFrame })
	local cpsLabel = UiKit.label({ Size = UDim2.new(1, -16, 0.34, 0), Position = UDim2.new(0, 8, 0.62, 0), TextColor3 = Color3.fromRGB(220, 255, 220), Parent = cashFrame })

	-- Lungs (top left) with a bar to your limit
	local lungFrame = UiKit.new("Frame", {
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.fromOffset(230, 70),
		BackgroundColor3 = Color3.fromRGB(20, 35, 60),
		BackgroundTransparency = 0.2,
		Parent = screen,
	}, { UiKit.corner(12) })
	local lungLabel = UiKit.label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = LUNG_BLUE, Parent = lungFrame })
	local barBack = UiKit.new("Frame", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 14), BackgroundColor3 = Color3.fromRGB(10, 20, 35), Parent = lungFrame }, { UiKit.corner(7) })
	local barFill = UiKit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = LUNG_BLUE, Parent = barBack }, { UiKit.corner(7) })
	local limitLabel = UiKit.label({ Position = UDim2.fromOffset(10, 53), Size = UDim2.new(1, -20, 0, 14), TextColor3 = Color3.fromRGB(200, 220, 240), Text = "", Parent = lungFrame })

	local infoLabel = UiKit.label({
		Position = UDim2.fromOffset(14, 130),
		Size = UDim2.fromOffset(230, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(255, 220, 120),
		Parent = screen,
	})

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
				Juice.floatText("+" .. Format.cash(diff), Color3.fromRGB(120, 255, 120), UDim2.new(0.5, math.random(90, 150), 0, 60), Vector2.new(200, 50))
			elseif diff < 0 then
				Juice.floatText("-" .. Format.cash(-diff), Color3.fromRGB(255, 110, 110), UDim2.new(0.5, math.random(90, 150), 0, 60))
			end
			Juice.punch(cashFrame, if big then 0.2 else 0.04)
			TweenService:Create(shownCash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = cash }):Play()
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
		lungLabel.Text = "Lungs: " .. Format.number(lungs)
		if limit < 0 then
			barFill.Size = UDim2.fromScale(1, 1)
			limitLabel.Text = "NO LIMIT"
		else
			barFill.Size = UDim2.fromScale(math.clamp(lungs / limit, 0, 1), 1)
			limitLabel.Text = if lungs >= limit then "FULL! Time to REBIRTH" else "Limit: " .. Format.number(limit)
		end
		barFill.BackgroundColor3 = if limit > 0 and lungs >= limit then Color3.fromRGB(255, 120, 220) else LUNG_BLUE
		local luck = player:GetAttribute("Luck") or 1
		infoLabel.Text = ("Luck x%.2f   Rebirth %d"):format(luck, player:GetAttribute("Rebirths") or 0)
		if lastLungs and lungs > lastLungs then
			local gain = lungs - lastLungs
			Juice.punch(lungFrame, 0.08)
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

	return { screen = screen, toast = toast, headPop = headPop, lungFrame = lungFrame }
end

return Hud
