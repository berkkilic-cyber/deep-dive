-- Reasons to come back, on screen: the "welcome back" offline earnings popup,
-- the 7 day daily reward popup, timer chips for boosts, Luck Potions and the TREASURE TIDE,
-- and the POTION button that drinks a Luck Potion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Rewards = {}

local GOLD = Color3.fromRGB(255, 205, 40)
local GREEN = Color3.fromRGB(60, 180, 75)

local function popIn(frame: GuiObject)
	local scale = frame:FindFirstChild("PopScale") :: UIScale?
	if not scale then
		local s = Instance.new("UIScale")
		s.Name = "PopScale"
		s.Parent = frame
		scale = s
	end
	frame.Visible = true
	;(scale :: UIScale).Scale = 0.2
	TweenService:Create(scale :: UIScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function popOut(frame: GuiObject)
	local scale = frame:FindFirstChild("PopScale") :: UIScale?
	if not scale then
		frame.Visible = false
		return
	end
	local out = TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	out.Completed:Once(function()
		frame.Visible = false
	end)
	out:Play()
end

local function panel(hud, size: Vector2, strokeColor: Color3): Frame
	local frame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Color3.fromRGB(35, 30, 60),
		Visible = false,
		ZIndex = 40,
		Parent = hud.screen,
	}, { UiKit.corner(18) })
	UiKit.stroke(5, strokeColor).Parent = frame
	return frame
end

function Rewards.init(player: Player, hud, remotes: Folder, openButtons)
	local claimDaily = remotes:WaitForChild("ClaimDaily") :: RemoteFunction
	local claimOffline = remotes:WaitForChild("ClaimOffline") :: RemoteFunction

	------------------------------------------------------------------------
	-- Welcome back (offline earnings)
	------------------------------------------------------------------------
	local offline = panel(hud, Vector2.new(400, 230), Color3.fromRGB(120, 255, 120))
	UiKit.label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 44), Text = "WELCOME BACK!", TextColor3 = GOLD, ZIndex = 41, Parent = offline })
	local awayLabel = UiKit.label({ Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 0, 28), TextColor3 = Color3.fromRGB(210, 210, 230), ZIndex = 41, Parent = offline })
	local amountLabel = UiKit.label({ Position = UDim2.fromOffset(12, 90), Size = UDim2.new(1, -24, 0, 56), TextColor3 = Color3.fromRGB(120, 255, 120), ZIndex = 41, Parent = offline })
	local collect = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(220, 56),
		Text = "COLLECT",
		BackgroundColor3 = GREEN,
		ZIndex = 41,
		Parent = offline,
	})

	local offlineQueue = {}
	local dailyInfo = nil
	local showDaily -- defined below

	local offlineEvent = remotes:WaitForChild("OfflineEarnings") :: RemoteEvent
	offlineEvent.OnClientEvent:Connect(function(info)
		awayLabel.Text = ("You were away %s. Your aquarium kept earning:"):format(Format.time(info.seconds))
		amountLabel.Text = "$0"
		popIn(offline)
		-- count up for drama
		local counter = Instance.new("NumberValue")
		counter.Changed:Connect(function(v)
			amountLabel.Text = Format.cash(v)
		end)
		local tween = TweenService:Create(counter, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = info.amount })
		tween.Completed:Once(function()
			amountLabel.Text = Format.cash(info.amount)
			Juice.punch(amountLabel, 0.5)
			counter:Destroy()
		end)
		tween:Play()
		table.insert(offlineQueue, info)
	end)
	collect.Activated:Connect(function()
		local ok, message = claimOffline:InvokeServer()
		hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 120, 120))
		if ok then
			Juice.confetti(40)
			Juice.flash(Color3.fromRGB(140, 255, 140), 0.35)
			Juice.play("Ping", 0.8, 1.2)
		end
		popOut(offline)
		if dailyInfo and dailyInfo.canClaim then
			task.delay(0.4, function()
				showDaily(dailyInfo)
			end)
		end
	end)

	------------------------------------------------------------------------
	-- Daily rewards (7 day streak)
	------------------------------------------------------------------------
	local daily = panel(hud, Vector2.new(620, 300), GOLD)
	UiKit.label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -70, 0, 44), Text = "DAILY REWARDS", TextColor3 = GOLD, ZIndex = 41, Parent = daily })
	local dailyClose = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(220, 60, 60),
		ZIndex = 41,
		Parent = daily,
	})
	local dayBoxes = {}
	for i = 1, 7 do
		local box = UiKit.new("Frame", {
			Position = UDim2.fromOffset(14 + (i - 1) * 85, 66),
			Size = UDim2.fromOffset(78, 130),
			BackgroundColor3 = Color3.fromRGB(55, 50, 85),
			ZIndex = 41,
			Parent = daily,
		}, { UiKit.corner(10) })
		local stroke = UiKit.stroke(3, Color3.fromRGB(0, 0, 0))
		stroke.Parent = box
		UiKit.label({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 26), Text = "DAY " .. i, ZIndex = 42, Parent = box })
		local reward = UiKit.label({
			Position = UDim2.fromOffset(4, 34),
			Size = UDim2.new(1, -8, 1, -40),
			TextWrapped = true,
			TextColor3 = Color3.fromRGB(140, 255, 140),
			ZIndex = 42,
			Parent = box,
		})
		dayBoxes[i] = { box = box, stroke = stroke, reward = reward }
	end
	local claim = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(240, 60),
		Text = "CLAIM!",
		BackgroundColor3 = GREEN,
		ZIndex = 41,
		Parent = daily,
	})

	local bounce: Tween? = nil
	function showDaily(info)
		for i, entry in dayBoxes do
			entry.reward.Text = info.days[i] or ""
			local isToday = i == info.day
			local past = i < info.day or (i == info.day and not info.canClaim)
			entry.stroke.Color = if isToday then GOLD else Color3.new(0, 0, 0)
			entry.stroke.Thickness = if isToday then 5 else 3
			entry.box.BackgroundColor3 = if past then Color3.fromRGB(40, 90, 50) elseif isToday then Color3.fromRGB(90, 70, 30) else Color3.fromRGB(55, 50, 85)
		end
		claim.Visible = info.canClaim
		popIn(daily)
		if bounce then
			bounce:Cancel()
		end
		local today = dayBoxes[info.day]
		if today and info.canClaim then
			local tween = TweenService:Create(today.box, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 })
			tween:Play()
			bounce = tween
		end
	end

	local dailyEvent = remotes:WaitForChild("DailyReward") :: RemoteEvent
	dailyEvent.OnClientEvent:Connect(function(info)
		dailyInfo = info
		openButtons.daily.Visible = true
		if not offline.Visible then
			showDaily(info)
		end
	end)
	claim.Activated:Connect(function()
		local ok, message = claimDaily:InvokeServer()
		hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 120, 120))
		if ok then
			Juice.bigText("DAY " .. (dailyInfo and dailyInfo.day or 1) .. " CLAIMED!", GOLD, { y = 0.25, hold = 1.2 })
			Juice.confetti(50)
			Juice.flash(GOLD, 0.4)
			Juice.shake(0.4)
			Juice.play("Ping", 0.8, 1.3)
			if dailyInfo then
				dailyInfo.canClaim = false
			end
			openButtons.daily.Visible = false
		end
		if bounce then
			bounce:Cancel()
			bounce = nil
		end
		popOut(daily)
	end)
	dailyClose.Activated:Connect(function()
		popOut(daily)
	end)
	openButtons.daily.Activated:Connect(function()
		if dailyInfo then
			showDaily(dailyInfo)
		end
	end)

	------------------------------------------------------------------------
	-- Timer chips: x2 CASH, x2 LUCK, LUCK POTION, TREASURE TIDE
	------------------------------------------------------------------------
	local chips = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 60),
		Size = UDim2.fromOffset(230, 200),
		BackgroundTransparency = 1,
		Parent = hud.screen,
	})
	UiKit.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = chips })
	local function chip(color: Color3, order: number)
		local frame = UiKit.new("Frame", {
			Size = UDim2.fromOffset(230, 38),
			BackgroundColor3 = color,
			Visible = false,
			LayoutOrder = order,
			Parent = chips,
		}, { UiKit.corner(10), UiKit.stroke(3) })
		local label = UiKit.label({ Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), Parent = frame })
		return frame, label
	end
	local tideChip, tideLabel = chip(Color3.fromRGB(200, 120, 20), 1)
	local moneyChip, moneyLabel = chip(Color3.fromRGB(40, 150, 60), 2)
	local luckChip, luckLabel = chip(Color3.fromRGB(120, 60, 200), 3)
	local potionChip, potionLabel = chip(Color3.fromRGB(200, 60, 160), 4)
	local friendChip, friendLabel = chip(Color3.fromRGB(40, 120, 200), 5)

	local wasTide = false
	task.spawn(function()
		while true do
			local now = os.time()
			local moneyLeft = (player:GetAttribute("MoneyBoostEnds") or 0) - now
			moneyChip.Visible = moneyLeft > 0
			moneyLabel.Text = "x2 CASH " .. Format.time(moneyLeft)
			local luckLeft = (player:GetAttribute("LuckBoostEnds") or 0) - now
			luckChip.Visible = luckLeft > 0
			luckLabel.Text = "x2 LUCK " .. Format.time(luckLeft)
			local potionLeft = (player:GetAttribute("PotionEnds") or 0) - now
			potionChip.Visible = potionLeft > 0
			potionLabel.Text = "x3 LUCK POTION " .. Format.time(potionLeft)
			local friends = player:GetAttribute("FriendsHere") or 0
			friendChip.Visible = friends > 0
			friendLabel.Text = ("%d FRIEND%s: +%d%% LUCK"):format(friends, if friends == 1 then "" else "S", math.floor((player:GetAttribute("FriendLuck") or 0) * 100 + 0.5))

			local tideLeft = (workspace:GetAttribute("TideEnds") or 0) - now
			local untilTide = (workspace:GetAttribute("TideStarts") or 0) - now
			if tideLeft > 0 then
				tideChip.Visible = true
				tideChip.BackgroundColor3 = Color3.fromRGB(230, 150, 20)
				tideLabel.Text = "TREASURE TIDE " .. Format.time(tideLeft)
				if not wasTide then
					Juice.bigText("TREASURE TIDE! x2 LUCK!", GOLD, { y = 0.3, hold = 1.4, width = 700 })
					Juice.confetti(40)
					Juice.flash(GOLD, 0.3)
				end
				Juice.punch(tideChip, 0.05)
			elseif untilTide > 0 then
				tideChip.Visible = true
				tideChip.BackgroundColor3 = Color3.fromRGB(50, 60, 90)
				tideLabel.Text = "Treasure Tide in " .. Format.time(untilTide)
			else
				tideChip.Visible = false
			end
			wasTide = tideLeft > 0
			task.wait(1)
		end
	end)

	------------------------------------------------------------------------
	-- POTION button: drink a Luck Potion (from daily rewards, codes, the Starter Pack)
	------------------------------------------------------------------------
	local usePotion = remotes:WaitForChild("UsePotion") :: RemoteFunction
	local potionButton = openButtons.potion
	local function refreshPotion()
		local count = player:GetAttribute("Potions") or 0
		potionButton.Visible = count > 0
		potionButton.Text = ("POTION x%d"):format(count)
	end
	potionButton.Activated:Connect(function()
		local ok, message = usePotion:InvokeServer()
		hud.toast(message, if ok then Color3.fromRGB(255, 140, 230) else Color3.fromRGB(255, 150, 120))
		if ok then
			Juice.flash(Color3.fromRGB(255, 120, 230), 0.4)
			Juice.bigText("LUCK POTION!", Color3.fromRGB(255, 140, 230), { y = 0.3, hold = 1.2 })
			Juice.confetti(40)
		end
	end)
	player:GetAttributeChangedSignal("Potions"):Connect(refreshPotion)
	refreshPotion()
end

return Rewards
