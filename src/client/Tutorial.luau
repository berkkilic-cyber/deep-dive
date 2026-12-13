-- First-time tutorial. A glowing trail leads from your character to the next thing to
-- do, a big bouncing arrow hangs over it, and a banner says what to do. Each step ticks
-- off by itself when you do it. Progress is saved, so it only runs once.
-- To add a step: add an entry to STEPS (order matters) and give it a target and a done check.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Tutorial = {}

local DONE = 100
local YELLOW = Color3.fromRGB(255, 225, 60)

local player = Players.LocalPlayer

local function world(): Instance?
	return workspace:FindFirstChild("World")
end

local function root(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function myPlot(): BasePart?
	local w = world()
	local plots = w and w:FindFirstChild("Plots", true)
	if not plots then
		return nil
	end
	for _, model in plots:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("OwnerUserId") == player.UserId then
			return model.PrimaryPart
		end
	end
	return nil
end

local function attr(name: string): number
	return player:GetAttribute(name) or 0
end

-- A part somewhere in the map, by name (first match).
local function find(name: string): BasePart?
	local w = world()
	local found = w and w:FindFirstChild(name, true)
	if found and found:IsA("Model") then
		return found.PrimaryPart
	end
	return if found and found:IsA("BasePart") then found else nil
end

local function lakeDock(): BasePart?
	local w = world()
	local lake = w and w:FindFirstChild("Lake")
	local sign = lake and lake:FindFirstChild("DiveSign")
	return if sign and sign:IsA("BasePart") then sign else nil
end

local function hubPool(): BasePart?
	local w = world()
	local hub = w and w:FindFirstChild("Hub")
	local pool = hub and hub:FindFirstChild("TrainingPool")
	return if pool and pool:IsA("Model") then pool.PrimaryPart else nil
end

local function shopStall(): BasePart?
	return find("ShopStall")
end

-- The closest piece of your dive loot of this kind ("treasure" or "creature").
local function nearestLoot(kind: string): BasePart?
	local folder = workspace:FindFirstChild("MyDiveLoot")
	local me = root()
	if not folder or not me then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, model in folder:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("LootKind") == kind and model.PrimaryPart then
			local distance = (model.PrimaryPart.Position - me.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = model.PrimaryPart, distance
			end
		end
	end
	return best
end

function Tutorial.init(hud, remotes: Folder, ui)
	local progressRemote = remotes:WaitForChild("TutorialProgress") :: RemoteEvent
	local grabbedTreasure, caughtCreature = false, false
	ui.dive.treasureGrabbed:Connect(function()
		grabbedTreasure = true
	end)
	ui.dive.creatureCaught:Connect(function()
		caughtCreature = true
	end)
	local rebirthSeen = false
	ui.rebirth.Activated:Connect(function()
		rebirthSeen = true
	end)
	local function diving(): boolean
		return player:GetAttribute("Diving") == true
	end

	-- text: what to do. part(): where in the world, or button: which screen button.
	-- done(): true when the step is complete.
	local STEPS = {
		{
			text = function()
				local where = if ui.train.Visible then "Tap TRAIN" else "Go to the TRAINING POOL (tap GO TRAIN), then tap TRAIN"
				return ("%s to grow your LUNGS! (%d/10)"):format(where, math.min(attr("Lungs"), 10))
			end,
			part = hubPool,
			button = function()
				return if ui.train.Visible then ui.train else ui.goTrain
			end,
			done = function()
				return attr("Lungs") >= 10
			end,
		},
		{
			text = function()
				return "Walk into the LAKE portal (or open WORLDS) to go diving!"
			end,
			part = function()
				return find("Portal_Lake")
			end,
			done = function()
				local me = root()
				return diving() or (me ~= nil and me.Position.X > 250)
			end,
		},
		{
			text = function()
				return "Jump off the dock into the water. You dive down by yourself!"
			end,
			part = lakeDock,
			done = diving,
		},
		{
			text = function()
				return "Tap a glowing TREASURE to grab it (or swim right into it)!"
			end,
			part = function()
				return if diving() then nearestLoot("treasure") else lakeDock()
			end,
			done = function()
				return grabbedTreasure
			end,
		},
		{
			text = function()
				return "Tap a CREATURE to harpoon it! Big ones need a few taps."
			end,
			part = function()
				return if diving() then nearestLoot("creature") else lakeDock()
			end,
			done = function()
				return caughtCreature or attr("Dives") >= 1
			end,
		},
		{
			text = function()
				return "You float up by yourself before your AIR runs out. Tap SURFACE to go up early!"
			end,
			-- the surface right above you
			point = function()
				local me = root()
				return if me and diving() then Vector3.new(me.Position.X, 2, me.Position.Z) else nil
			end,
			part = function()
				return if diving() then nil else lakeDock()
			end,
			done = function()
				return attr("Dives") >= 1
			end,
		},
		{
			text = function()
				return "Your creatures swim in YOUR AQUARIUM in the hub and earn cash every second. Go see!"
			end,
			part = myPlot,
			done = function()
				local plot, me = myPlot(), root()
				return plot ~= nil and me ~= nil and (plot.Position - me.Position).Magnitude < 28
			end,
		},
		{
			text = function()
				return "Buy a better AIR TANK in the SHOP to stay down longer!"
			end,
			part = shopStall,
			button = ui.shop,
			done = function()
				return attr("Tank") >= 2
			end,
		},
		{
			text = function()
				return "When your Lungs are full, REBIRTH: train faster and open new worlds. Tap it to see!"
			end,
			part = function()
				return find("Rebirths") -- the Rebirths leaderboard, so the trail still shows
			end,
			button = ui.rebirth,
			done = function()
				return rebirthSeen
			end,
		},
	}

	------------------------------------------------------------------------
	-- Banner
	------------------------------------------------------------------------
	local banner = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(440, 74),
		BackgroundColor3 = Color3.fromRGB(30, 30, 45),
		BackgroundTransparency = 0.1,
		Visible = false,
		ZIndex = 15,
		Parent = hud.screen,
	}, { UiKit.corner(14) })
	local bannerStroke = UiKit.stroke(4, YELLOW)
	bannerStroke.Parent = banner
	local stepLabel = UiKit.label({
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.new(1, -90, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = YELLOW,
		ZIndex = 16,
		Parent = banner,
	})
	local textLabel = UiKit.label({
		Position = UDim2.fromOffset(12, 28),
		Size = UDim2.new(1, -24, 1, -32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		ZIndex = 16,
		Parent = banner,
	})
	local skip = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Size = UDim2.fromOffset(64, 26),
		Text = "skip",
		BackgroundColor3 = Color3.fromRGB(90, 90, 110),
		ZIndex = 16,
		Parent = banner,
	})

	------------------------------------------------------------------------
	-- World pointer: glowing trail + bouncing arrow over the target
	------------------------------------------------------------------------
	local targetPart = Instance.new("Part")
	targetPart.Name = "TutorialTarget"
	targetPart.Anchored = true
	targetPart.CanCollide = false
	targetPart.CanQuery = false
	targetPart.CanTouch = false
	targetPart.Transparency = 1
	targetPart.Size = Vector3.new(1, 1, 1)
	local targetAttachment = Instance.new("Attachment")
	targetAttachment.Parent = targetPart

	local beam = Instance.new("Beam")
	beam.Attachment1 = targetAttachment
	beam.Color = ColorSequence.new(YELLOW)
	beam.LightEmission = 1
	beam.FaceCamera = true
	beam.Width0 = 1.2
	beam.Width1 = 1.2
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 2.5
	beam.Transparency = NumberSequence.new(0.15)
	beam.Parent = targetPart

	local arrow = Instance.new("BillboardGui")
	arrow.Size = UDim2.fromOffset(120, 120)
	arrow.AlwaysOnTop = true
	arrow.LightInfluence = 0
	arrow.Adornee = targetPart
	local arrowLabel = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = "▼", TextColor3 = YELLOW, Parent = arrow })
	arrowLabel.Parent = arrow
	arrow.Parent = targetPart

	-- screen pointer for buttons
	local buttonArrow = UiKit.label({
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(70, 70),
		Text = "▶",
		TextColor3 = YELLOW,
		Visible = false,
		ZIndex = 30,
		Parent = hud.screen,
	})

	local playerAttachment: Attachment? = nil
	local function attachToCharacter()
		local me = root()
		if not me then
			return
		end
		local a = Instance.new("Attachment")
		a.Name = "TutorialFrom"
		a.Parent = me
		playerAttachment = a
		beam.Attachment0 = a
	end
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		attachToCharacter()
	end)
	attachToCharacter()

	------------------------------------------------------------------------
	-- Running the steps
	------------------------------------------------------------------------
	local current = 0
	local running = false
	local heartbeat: RBXScriptConnection? = nil

	local function finish(skipped: boolean)
		running = false
		if heartbeat then
			heartbeat:Disconnect()
			heartbeat = nil
		end
		targetPart.Parent = nil
		buttonArrow.Visible = false
		progressRemote:FireServer(DONE)
		local out = TweenService:Create(banner, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -120) })
		out.Completed:Once(function()
			banner.Visible = false
		end)
		out:Play()
		if not skipped then
			Juice.bigText("YOU'RE A DEEP DIVER!", YELLOW, { y = 0.3, hold = 1.6, width = 700 })
			Juice.confetti(60)
			Juice.flash(YELLOW, 0.35)
			Juice.play("Ping", 0.8, 1.2)
		end
	end

	local function showStep(index: number)
		current = index
		local step = STEPS[index]
		if not step then
			finish(false)
			return
		end
		stepLabel.Text = ("TUTORIAL %d/%d"):format(index, #STEPS)
		textLabel.Text = step.text()
		banner.Visible = true
		banner.Position = UDim2.new(0.5, 0, 0, -120)
		TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 200) }):Play()
		Juice.punch(textLabel, 0.2)
	end

	local function start(fromStep: number)
		if running then
			return
		end
		running = true
		targetPart.Parent = workspace
		showStep(fromStep)
		heartbeat = RunService.Heartbeat:Connect(function()
			local step = STEPS[current]
			if not running or not step then
				return
			end
			textLabel.Text = step.text()
			local t = os.clock()

			-- point at the target
			local part = step.part and step.part()
			local spot: Vector3? = (step.point and step.point()) or (part and part.Position)
			if spot then
				targetPart.CFrame = CFrame.new(spot + Vector3.new(0, 8 + math.abs(math.sin(t * 4)) * 2.5, 0))
				beam.Enabled = playerAttachment ~= nil
				arrow.Enabled = true
			else
				beam.Enabled = false
				arrow.Enabled = false
			end
			local button = step.button
			if typeof(button) == "function" then
				button = button()
			end
			if button and button.Visible then
				buttonArrow.Visible = true
				local pos, size = button.AbsolutePosition, button.AbsoluteSize
				local bob = math.abs(math.sin(t * 5)) * 12
				local onLeft = pos.X < (hud.screen.AbsoluteSize.X / 2)
				if onLeft then
					buttonArrow.Text = "◀"
					buttonArrow.AnchorPoint = Vector2.new(0, 0.5)
					buttonArrow.Position = UDim2.fromOffset(pos.X + size.X + 6 + bob, pos.Y + size.Y / 2)
				else
					buttonArrow.Text = "▶"
					buttonArrow.AnchorPoint = Vector2.new(1, 0.5)
					buttonArrow.Position = UDim2.fromOffset(pos.X - 6 - bob, pos.Y + size.Y / 2)
				end
			else
				buttonArrow.Visible = false
			end

			if step.done() then
				Juice.play("Ping", 0.7, 1 + current * 0.1)
				Juice.bigText("NICE!", Color3.fromRGB(140, 255, 140), { y = 0.35, hold = 0.5, height = 70 })
				Juice.confetti(15)
				progressRemote:FireServer(current + 1)
				showStep(current + 1)
			end
		end)
	end

	skip.Activated:Connect(function()
		finish(true)
	end)

	-- wait until our saved progress has loaded, then start (or don't, if already done)
	local function tryStart()
		local saved = player:GetAttribute("TutorialStep")
		if saved == nil or running or current > 0 then
			return
		end
		if saved < DONE then
			start(math.clamp(saved, 1, #STEPS + 1))
		else
			current = DONE
		end
	end
	player:GetAttributeChangedSignal("TutorialStep"):Connect(tryStart)
	tryStart()
end

return Tutorial
