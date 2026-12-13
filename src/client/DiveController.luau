-- Everything you do underwater:
--   * hold DIVE (or Q) to swim down, let go to float up; move with the normal controls
--   * your Lungs set how deep you can go ("TOO DEEP!" below that)
--   * the air bar drains (faster the deeper you are): get back up before it's empty!
--   * tap glowing treasure to grab it, tap creatures to harpoon them (aim and tap, a few taps
--     for big ones). Each catch pops up a card with its luck roll.
-- The treasure and creatures only exist on your screen; the server checks every grab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Rolls = require(Shared:WaitForChild("Rolls"))
local Format = require(Shared:WaitForChild("Format"))
local ModelLib = require(Shared:WaitForChild("ModelLib"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local DiveController = {}

local player = Players.LocalPlayer
local AIR_BLUE = Color3.fromRGB(90, 200, 255)
local RED = Color3.fromRGB(255, 70, 70)
local GOLD = Color3.fromRGB(255, 210, 60)
local TAP_PIXELS = 70 -- how close (on screen) a tap must be to a treasure or creature

local function root(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function DiveController.init(hud, remotes: Folder)
	local grab = remotes:WaitForChild("Grab") :: RemoteEvent
	local screen = hud.screen
	local treasureGrabbed = Instance.new("BindableEvent")
	local creatureCaught = Instance.new("BindableEvent")

	------------------------------------------------------------------------
	-- On-screen dive UI
	------------------------------------------------------------------------
	local diveUi = UiKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = screen })

	-- air bar (under the cash)
	local airBack = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 94),
		Size = UDim2.fromOffset(360, 34),
		BackgroundColor3 = Color3.fromRGB(10, 20, 40),
		Parent = diveUi,
	}, { UiKit.corner(17), UiKit.stroke(3) })
	local airFill = UiKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = AIR_BLUE, Parent = airBack }, { UiKit.corner(17) })
	local airLabel = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = "AIR", ZIndex = 3, Parent = airBack })

	-- depth meter (right side)
	local meter = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.45, 0),
		Size = UDim2.fromOffset(46, 300),
		BackgroundColor3 = Color3.fromRGB(10, 20, 40),
		BackgroundTransparency = 0.2,
		Parent = diveUi,
	}, { UiKit.corner(12), UiKit.stroke(3) })
	local meterFill = UiKit.new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.fromRGB(40, 120, 220), Parent = meter }, { UiKit.corner(12) })
	local limitLine = UiKit.new("Frame", { Size = UDim2.new(1, 12, 0, 4), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 3, Parent = meter })
	local depthLabel = UiKit.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -6, 0, 0), Size = UDim2.fromOffset(120, 30), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = meter })
	UiKit.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -6, 1, 0), Size = UDim2.fromOffset(120, 20), Text = "max", TextColor3 = RED, TextXAlignment = Enum.TextXAlignment.Right, Parent = limitLine })

	-- bag
	local bagLabel = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 132),
		Size = UDim2.fromOffset(360, 26),
		TextColor3 = Color3.fromRGB(200, 255, 200),
		Parent = diveUi,
	})

	-- hold-to-dive button (right side, above the phone jump button). Shows as soon as you're
	-- in a world's water, so you can push yourself under to start the dive.
	local controls = UiKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = screen })
	-- (a plain button: no squish animation, so pressing near its edge doesn't count as letting go)
	local diveButton = UiKit.new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -150),
		Size = UDim2.fromOffset(120, 120),
		Text = "DIVE!",
		Font = UiKit.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(30, 110, 220),
		AutoButtonColor = false,
		Parent = controls,
	}, { UiKit.corner(60), UiKit.stroke(3) })
	local hint = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.fromOffset(620, 30),
		Text = "",
		Parent = controls,
	})

	-- out of air: Air Refill offer
	local refill = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 220),
		BackgroundColor3 = Color3.fromRGB(70, 20, 30),
		Visible = false,
		ZIndex = 50,
		Parent = screen,
	}, { UiKit.corner(18), UiKit.stroke(5, RED) })
	UiKit.label({ Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 50), Text = "OUT OF AIR!", TextColor3 = RED, ZIndex = 51, Parent = refill })
	local refillText = UiKit.label({ Position = UDim2.fromOffset(10, 62), Size = UDim2.new(1, -20, 0, 50), TextWrapped = true, ZIndex = 51, Parent = refill })
	local refillButton = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(260, 64),
		Text = "REFILL AIR",
		BackgroundColor3 = Color3.fromRGB(60, 180, 75),
		ZIndex = 51,
		Parent = refill,
	})
	refillButton.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(player, Config.Products.AirRefill.id)
	end)

	------------------------------------------------------------------------
	-- Catch card (pops up for every creature you catch)
	------------------------------------------------------------------------
	local card = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(380, 150),
		BackgroundColor3 = Color3.fromRGB(20, 30, 55),
		Visible = false,
		ZIndex = 45,
		Parent = screen,
	}, { UiKit.corner(16) })
	local cardStroke = UiKit.stroke(5, GOLD)
	cardStroke.Parent = card
	local cardScale = UiKit.new("UIScale", { Scale = 1, Parent = card })
	local cardTitle = UiKit.label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 40), ZIndex = 46, Parent = card })
	local cardSub = UiKit.label({ Position = UDim2.fromOffset(10, 52), Size = UDim2.new(1, -20, 0, 28), TextColor3 = Color3.fromRGB(200, 220, 255), ZIndex = 46, Parent = card })
	local cardIncome = UiKit.label({ Position = UDim2.fromOffset(10, 84), Size = UDim2.new(1, -20, 0, 34), TextColor3 = Color3.fromRGB(120, 255, 120), ZIndex = 46, Parent = card })
	local cardNew = UiKit.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 14, 0, -14), Size = UDim2.fromOffset(80, 32), Text = "NEW!", TextColor3 = GOLD, Rotation = 12, ZIndex = 47, Parent = card })
	local cardToken = 0
	local function showCard(info)
		cardToken += 1
		local token = cardToken
		local rarity = Rolls.get(info.rarity)
		local color = if info.mutation then Rolls.get(info.mutation).color else rarity.color
		cardTitle.Text = Rolls.title(info.name, info.rarity, info.size, info.mutation)
		cardTitle.TextColor3 = color
		cardStroke.Color = color
		cardSub.Text = ("[1 in %s]"):format(Format.number(info.oneIn or 1))
		cardIncome.Text = "+" .. Format.cash(info.income) .. "/s in your aquarium"
		cardNew.Visible = info.isNew == true
		card.Visible = true
		cardScale.Scale = 0.2
		TweenService:Create(cardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(2.4, function()
			if token == cardToken then
				card.Visible = false
			end
		end)
	end

	------------------------------------------------------------------------
	-- Dive state
	------------------------------------------------------------------------
	local current = nil -- the dive info from the server
	local loot: { [string]: any } = {}
	local lootFolder: Folder? = nil
	local holding = false -- true while you're sinking (set automatically every frame)
	local armed = true -- jump into the water and you start sinking by yourself
	local surfacing = false -- heading back up (low air, or you tapped SURFACE)
	local velocity: LinearVelocity? = nil
	local lastTooDeep = 0
	local lastBeep = 0

	local function setHint(text: string)
		hint.Text = text
	end

	local function clearLoot()
		if lootFolder then
			lootFolder:Destroy()
			lootFolder = nil
		end
		table.clear(loot)
	end

	local function removeVelocity()
		if velocity then
			local attachment = velocity.Attachment0
			velocity:Destroy()
			if attachment then
				attachment:Destroy()
			end
			velocity = nil
		end
	end

	local function addVelocity()
		removeVelocity()
		local r = root()
		if not r then
			return
		end
		local attachment = Instance.new("Attachment")
		attachment.Name = "DiveAttachment"
		attachment.Parent = r
		local lv = Instance.new("LinearVelocity")
		lv.Name = "DiveVelocity"
		lv.Attachment0 = attachment
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		lv.LineDirection = Vector3.new(0, 1, 0)
		lv.LineVelocity = 0
		lv.MaxForce = math.huge -- stronger than the built-in swimming, which otherwise keeps you floating
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.Parent = r
		velocity = lv
	end

	local function spawnLoot(info)
		clearLoot()
		local folder = Instance.new("Folder")
		folder.Name = "MyDiveLoot"
		folder.Parent = workspace
		lootFolder = folder
		for _, s in info.spawns do
			local model
			if s.kind == "treasure" then
				model = ModelLib.treasure(Worlds.treasures[s.def])
				local light = Instance.new("PointLight")
				light.Color = GOLD
				light.Range = 9
				light.Brightness = 2
				light.Parent = model.PrimaryPart
				local sparkle = Instance.new("ParticleEmitter")
				sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				sparkle.Color = ColorSequence.new(GOLD)
				sparkle.Size = NumberSequence.new(0.6, 0)
				sparkle.Lifetime = NumberRange.new(0.6, 1)
				sparkle.Rate = 5
				sparkle.Speed = NumberRange.new(0.5, 1.5)
				sparkle.SpreadAngle = Vector2.new(180, 180)
				sparkle.LightEmission = 1
				sparkle.Parent = model.PrimaryPart
			else
				local def = Worlds.creatures[s.def]
				model = ModelLib.creature(def, 1)
				if s.needed > 1 then
					local gui = Instance.new("BillboardGui")
					gui.Name = "Taps"
					gui.Size = UDim2.fromOffset(80, 30)
					gui.StudsOffset = Vector3.new(0, def.length * 0.5 + 1, 0)
					gui.MaxDistance = 60
					gui.AlwaysOnTop = true
					local label = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = ("0/%d"):format(s.needed), TextColor3 = Color3.fromRGB(255, 230, 120), Parent = gui })
					label.Name = "Label"
					gui.Parent = model.PrimaryPart
				end
			end
			model:SetAttribute("LootId", s.id)
			model:PivotTo(CFrame.new(s.pos))
			model:SetAttribute("LootKind", s.kind) -- the tutorial points at these
			model.Parent = folder
			-- shallow, common fish swim slowly; deep and rare ones are quicker to track
			local def = if s.kind == "creature" then Worlds.creatures[s.def] else nil
			local pace = 1
			if def then
				pace = (1 + def.minDepth * Config.CREATURE_SPEED_DEEP) * (if def.rare then 1 + Config.CREATURE_SPEED_RARE else 1)
			end
			loot[s.id] = {
				id = s.id,
				kind = s.kind,
				model = model,
				pos = s.pos,
				radius = s.radius,
				needed = s.needed,
				length = if def then def.length else 2,
				phase = math.random() * math.pi * 2,
				speed = (0.3 + math.random() * 0.5) * pace,
				pending = false,
				lastTap = 0,
			}
		end
	end

	-- where a loot item is right now (creatures swim in circles)
	local function lootPosition(entry, t: number): Vector3
		if entry.kind == "creature" then
			local a = entry.phase + t * entry.speed
			return entry.pos + Vector3.new(math.cos(a) * entry.radius, math.sin(a * 2) * 1.2, math.sin(a) * entry.radius)
		end
		return entry.pos + Vector3.new(0, math.sin(t * 2 + entry.phase) * 0.4, 0)
	end

	-- a quick harpoon line from you to the target
	local function harpoonLine(target: Vector3)
		local r = root()
		if not r then
			return
		end
		local a0 = Instance.new("Attachment")
		a0.Parent = r
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.2
		anchor.CFrame = CFrame.new(target)
		anchor.Parent = workspace
		local a1 = Instance.new("Attachment")
		a1.Parent = anchor
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 0.3
		beam.Width1 = 0.15
		beam.Color = ColorSequence.new(Color3.fromRGB(230, 230, 240))
		beam.LightEmission = 0.6
		beam.FaceCamera = true
		beam.Parent = anchor
		task.delay(0.18, function()
			a0:Destroy()
			anchor:Destroy()
		end)
	end

	local function tryGrab(entry)
		if entry.pending or not current then
			return
		end
		local r = root()
		if not r then
			return
		end
		local pos = entry.model:GetPivot().Position
		local range = if entry.kind == "treasure" then current.grabRange else current.harpoonRange
		if (pos - r.Position).Magnitude > range then
			hud.toast(if entry.kind == "treasure" then "Swim closer to grab it!" else "Too far for your harpoon! Swim closer.", Color3.fromRGB(255, 200, 120))
			return
		end
		if entry.kind == "creature" then
			-- every quick tap counts (no waiting for the server between taps)
			local now = os.clock()
			if now - entry.lastTap < Config.TAP_GAP then
				return
			end
			entry.lastTap = now
			harpoonLine(pos)
			Juice.play("Whoosh", 0.5, 1.4)
			grab:FireServer(entry.id)
			return
		end
		entry.pending = true
		grab:FireServer(entry.id)
		task.delay(1.5, function()
			entry.pending = false -- in case the answer got lost
		end)
	end

	-- tapping or clicking near a treasure or creature
	local function onTap(screenPos: Vector2)
		if not current then
			return
		end
		local camera = workspace.CurrentCamera
		local r = root()
		local best, bestScore = nil, math.huge
		for _, entry in loot do
			local pos = entry.model:GetPivot().Position
			local view, onScreen = camera:WorldToScreenPoint(pos)
			if onScreen then
				local pixels = (Vector2.new(view.X, view.Y) - screenPos).Magnitude
				-- big creatures can be tapped anywhere on their body, not just the middle
				local reach = TAP_PIXELS
				if entry.kind == "creature" then
					local tip = camera:WorldToScreenPoint(pos + camera.CFrame.RightVector * entry.length * 0.5)
					reach += (Vector2.new(tip.X, tip.Y) - Vector2.new(view.X, view.Y)).Magnitude
				end
				if pixels <= reach then
					local distance = if r then (pos - r.Position).Magnitude else 0
					local score = pixels + distance * 0.5
					if score < bestScore then
						best, bestScore = entry, score
					end
				end
			end
		end
		if best then
			tryGrab(best)
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			onTap(Vector2.new(input.Position.X, input.Position.Y))
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL2 then
			if current then
				surfacing = true
			else
				armed = true
			end
		end
	end)
	-- one button: DIVE! when you're floating at the top, SURFACE while you're down there.
	-- (Diving itself is automatic: you sink as deep as your Lungs allow, then float up before air runs out.)
	diveButton.Activated:Connect(function()
		if current then
			surfacing = true
		else
			armed = true
		end
	end)

	------------------------------------------------------------------------
	-- Every frame while diving
	------------------------------------------------------------------------
	local localAir = 0
	local lastDiveEnd = 0
	-- in a world's water but not diving yet: DIVE pushes you under to start
	local function preDive(): boolean
		local r = root()
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if not r or not hum or hum:GetState() ~= Enum.HumanoidStateType.Swimming then
			return false
		end
		for _, world in Worlds.list do
			local center = Worlds.center(world, Config)
			local half = Config.BASIN_SIZE / 2
			if math.abs(r.Position.X - center.X) <= half and math.abs(r.Position.Z - center.Z) <= half then
				return true
			end
		end
		return false
	end
	RunService.RenderStepped:Connect(function(dt)
		if not current then
			local ready = preDive()
			if not ready then
				-- out of the water (or not in a world's water): the next jump in starts a dive
				local character = player.Character
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				-- (only once you really stand on something: bobbing at the surface after a dive
				-- must never pull you back under by itself)
				local floor = hum and hum.FloorMaterial
				if hum and floor ~= Enum.Material.Air and floor ~= Enum.Material.Water and os.clock() - lastDiveEnd > 1.5 then
					armed = true
				end
			end
			holding = ready and armed
			controls.Visible = ready and not armed
			if ready then
				diveButton.Text = "DIVE!"
				diveButton.BackgroundColor3 = Color3.fromRGB(30, 110, 220)
				setHint(if armed then "Diving..." else "Tap DIVE!" .. (if UserInputService.TouchEnabled then "" else " (or Q)") .. " to go again")
				local r = root()
				if holding and r then
					if not velocity or velocity.Parent ~= r then
						addVelocity()
					end
					local speed = -Formulas.swimSpeed(player:GetAttribute("Flippers") or 1)
					if velocity then
						velocity.LineVelocity = speed
					end
					local v = r.AssemblyLinearVelocity
					r.AssemblyLinearVelocity = Vector3.new(v.X, speed, v.Z)
				elseif velocity then
					removeVelocity()
				end
			elseif velocity then
				removeVelocity()
			end
			return
		end
		controls.Visible = true
		diveButton.Text = "SURFACE"
		local t = os.clock()
		local r = root()
		local world = Worlds.get(current.world)
		-- animate loot
		for _, entry in loot do
			local pos = lootPosition(entry, t)
			if entry.kind == "creature" then
				local ahead = lootPosition(entry, t + 0.1)
				local direction = ahead - pos
				if direction.Magnitude > 0.01 then
					entry.model:PivotTo(CFrame.lookAt(pos, pos + direction))
				end
				ModelLib.animate(entry.model, t + entry.phase)
			else
				entry.model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 1.5 + entry.phase, 0))
				-- swim right into treasure to grab it
				if r and not entry.pending and (pos - r.Position).Magnitude <= Config.AUTO_GRAB_RANGE then
					tryGrab(entry)
				end
			end
		end
		if not r then
			return
		end

		-- swimming down / floating up
		local depth = Config.WATER_LEVEL - r.Position.Y
		if not velocity or velocity.Parent ~= r then
			addVelocity()
		end
		-- automatic: sink until your Lungs' limit, stay down, and head up with just enough air to make it
		if not surfacing and not current.gasping and localAir <= depth / Config.RISE_SPEED + 2.5 then
			surfacing = true
			hud.toast("Air is getting low, heading up!", Color3.fromRGB(160, 230, 255))
		end
		holding = not surfacing and not current.gasping
		local target
		if holding then
			if depth >= current.depthLimit then
				target = 0
				if lastTooDeep == 0 then
					lastTooDeep = t
					hud.toast("As deep as your Lungs go! TRAIN to dive deeper.", Color3.fromRGB(255, 200, 120))
				end
			else
				target = -current.swimSpeed
			end
		else
			target = math.min(Config.RISE_SPEED, math.max(depth - 0.6, 0) * 3)
		end
		if depth > current.depthLimit + 1 then
			target = math.max(target, 4) -- pushed back up
		end
		if velocity then
			velocity.LineVelocity = target
		end
		-- belt and braces: also set the speed directly (your own character is yours to move)
		local v = r.AssemblyLinearVelocity
		if holding or math.abs(v.Y - target) > 2 then
			r.AssemblyLinearVelocity = Vector3.new(v.X, target, v.Z)
		end
		diveButton.BackgroundColor3 = if surfacing then Color3.fromRGB(90, 90, 110) else Color3.fromRGB(40, 170, 90)

		-- air (the server sends the real number twice a second; this keeps the bar smooth)
		if not current.gasping then
			localAir = math.max(0, localAir - dt * Formulas.airDrain(depth / world.depth))
		end
		local share = math.clamp(localAir / current.maxAir, 0, 1)
		airFill.Size = UDim2.fromScale(share, 1)
		airFill.BackgroundColor3 = if share < 0.3 then RED else AIR_BLUE
		airLabel.Text = ("AIR %ds"):format(math.ceil(localAir))
		if share < 0.3 and t - lastBeep > 0.8 then
			lastBeep = t
			Juice.punch(airBack, 0.08)
			Juice.play("Ping", 0.3, 0.7)
			setHint("Low air! Floating up...")
		elseif share >= 0.3 and (player:GetAttribute("Dives") or 0) < 2 then
			setHint(if UserInputService.TouchEnabled then "You sink by yourself. Tap treasure and creatures (or swim into them)!" else "You sink by yourself. Click treasure and creatures (or swim into them)!")
		elseif share >= 0.3 then
			setHint("")
		end

		-- depth meter
		local depthShare = math.clamp(depth / world.depth, 0, 1)
		meterFill.Size = UDim2.fromScale(1, depthShare)
		limitLine.Position = UDim2.fromScale(0, math.clamp(current.depthLimit / world.depth, 0, 1))
		depthLabel.Position = UDim2.new(0, -6, depthShare, 0)
		depthLabel.Text = Format.number(Formulas.meters(world, math.max(depth, 0))) .. "m"
	end)

	------------------------------------------------------------------------
	-- Server events
	------------------------------------------------------------------------
	local function updateBag(cash: number, creatures: number)
		-- only what you actually have (no "$0" when you've only caught creatures)
		local parts = {}
		if cash > 0 then
			table.insert(parts, "💰 " .. Format.cash(cash))
		end
		if creatures > 0 then
			table.insert(parts, ("🐠 %d creature%s"):format(creatures, if creatures == 1 then "" else "s"))
		end
		bagLabel.Text = if #parts > 0 then "BAG:  " .. table.concat(parts, "   ") else ""
	end

	local onDiveStarted = remotes:WaitForChild("DiveStarted") :: RemoteEvent
	onDiveStarted.OnClientEvent:Connect(function(info)
		current = info
		current.gasping = false
		localAir = info.air
		spawnLoot(info)
		addVelocity()
		updateBag(0, 0)
		diveUi.Visible = true
		holding = true
		armed = false
		surfacing = false
		lastTooDeep = 0
		Juice.play("Land", 0.6, 0.7)
		Juice.fovPunch(6, 0.6)
	end)

	local onDiveAir = remotes:WaitForChild("DiveAir") :: RemoteEvent
	onDiveAir.OnClientEvent:Connect(function(air: number, maxAir: number)
		if current then
			localAir = air
			current.maxAir = maxAir
			if current.gasping and air > 0 then
				current.gasping = false
				surfacing = false
				refill.Visible = false
				Juice.bigText("AIR REFILLED!", AIR_BLUE, { y = 0.3, hold = 1 })
			end
		end
	end)

	local onGrabResult = remotes:WaitForChild("GrabResult") :: RemoteEvent
	onGrabResult.OnClientEvent:Connect(function(info)
		local entry = loot[info.id]
		if entry then
			entry.pending = false
		end
		if info.tooFar then
			hud.toast("Too far! Swim closer.", Color3.fromRGB(255, 200, 120))
			return
		end
		if info.kind == "creature" and not info.done then
			if entry then
				local gui = entry.model.PrimaryPart and entry.model.PrimaryPart:FindFirstChild("Taps")
				local label = gui and gui:FindFirstChild("Label")
				if label then
					(label :: TextLabel).Text = ("%d/%d"):format(info.hits, info.needed)
					Juice.punch(label :: TextLabel, 0.4)
				end
				entry.pos += Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10) -- flinch
			end
			Juice.play("Ping", 0.4, 1.2 + info.hits / info.needed)
			return
		end
		if not info.done then
			return
		end
		-- collected: fly the model to you and pop it
		if entry then
			loot[info.id] = nil
			local model = entry.model
			local r = root()
			if r then
				local start = model:GetPivot()
				local value = Instance.new("NumberValue")
				value.Changed:Connect(function(alpha)
					local target = r.CFrame
					model:PivotTo(start:Lerp(target, alpha))
				end)
				local tween = TweenService:Create(value, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 1 })
				tween.Completed:Once(function()
					model:Destroy()
					value:Destroy()
				end)
				tween:Play()
			else
				model:Destroy()
			end
		end
		updateBag(info.bagCash or 0, info.bagCreatures or 0)
		Juice.punch(bagLabel, 0.3)
		if info.kind == "treasure" then
			treasureGrabbed:Fire()
			local rarity = Rolls.get(info.rarity)
			Juice.play("Ping", 0.6, 1.5)
			hud.headPop("+" .. Format.cash(info.value), rarity.color)
			if Rolls.rarityIndex(info.rarity) >= 3 then
				Juice.bigText(info.rarity:upper() .. " " .. info.name:upper() .. "!", rarity.color, { y = 0.32, hold = 0.8, height = 60 })
			end
		else
			creatureCaught:Fire()
			showCard(info)
			local level = Rolls.rarityIndex(info.rarity) + (if info.mutation then 2 else 0)
			Juice.play("Ping", 0.8, 1 + level * 0.1)
			if level >= 3 then
				Juice.confetti(15 * level)
				Juice.flash(Rolls.get(info.mutation or info.rarity).color, 0.25 + level * 0.05)
				Juice.shake(0.15 * level)
			end
		end
	end)

	local onOutOfAir = remotes:WaitForChild("OutOfAir") :: RemoteEvent
	onOutOfAir.OnClientEvent:Connect(function(seconds: number)
		if not current then
			return
		end
		current.gasping = true
		localAir = 0
		holding = false
		refill.Visible = true
		Juice.flash(RED, 0.4)
		Juice.shake(0.5)
		MarketplaceService:PromptProductPurchase(player, Config.Products.AirRefill.id)
		local ends = os.clock() + seconds
		task.spawn(function()
			while refill.Visible and os.clock() < ends do
				refillText.Text = ("Refill now and keep your loot! %ds"):format(math.ceil(ends - os.clock()))
				task.wait(0.2)
			end
		end)
	end)

	-- "GO TO BASE" shows after every dive, so you can head back to your aquarium in one tap
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	local baseButton = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(240, 64),
		Text = "GO TO BASE",
		BackgroundColor3 = Color3.fromRGB(40, 170, 90),
		Visible = false,
		Parent = screen,
	})
	local baseShownAt = 0
	baseButton.Activated:Connect(function()
		baseButton.Visible = false
		local ok, message = travel:InvokeServer("Base")
		if not ok and message ~= "" then
			hud.toast(message, RED)
			baseButton.Visible = true
		end
	end)
	local function showBaseButton()
		baseShownAt = os.clock()
		local shownAt = baseShownAt
		baseButton.Visible = true
		-- gone after 90 seconds, or as soon as you're back at the base (the hub island)
		task.spawn(function()
			while baseShownAt == shownAt and os.clock() - shownAt < 90 do
				local r = root()
				local reach = Config.HUB_SIZE / 2 + 20
				if r and math.abs(r.Position.X) < reach and math.abs(r.Position.Z) < reach then
					break
				end
				task.wait(0.25)
			end
			if baseShownAt == shownAt then
				baseButton.Visible = false
			end
		end)
	end
	onDiveStarted.OnClientEvent:Connect(function()
		baseShownAt = 0
		baseButton.Visible = false
	end)

	local onDiveEnded = remotes:WaitForChild("DiveEnded") :: RemoteEvent
	onDiveEnded.OnClientEvent:Connect(function(info)
		current = nil
		armed = false -- stay at the surface until you tap DIVE! or climb out and jump in again
		lastDiveEnd = os.clock()
		clearLoot()
		removeVelocity()
		diveUi.Visible = false
		controls.Visible = false
		refill.Visible = false
		holding = false
		if info.reason == "blackout" then
			Juice.flash(Color3.new(0, 0, 0), 0.9)
			Juice.bigText("YOU BLACKED OUT!", RED, { y = 0.3, hold = 1.6, width = 700 })
			hud.toast(("Lost %d item%s. Banked %s. Surface before your air runs out!"):format(info.lost, if info.lost == 1 then "" else "s", Format.cash(info.cash)), RED)
		else
			local got = #info.creatures
			if info.cash > 0 then
				Juice.bigText("+" .. Format.cash(info.cash), Color3.fromRGB(120, 255, 120), { y = 0.3, hold = 1.2, width = 500 })
			elseif got > 0 then
				Juice.bigText(("+%d CREATURE%s!"):format(got, if got == 1 then "" else "S"), Color3.fromRGB(120, 220, 255), { y = 0.3, hold = 1.2, width = 560 })
			end
			if info.cash > 0 or got > 0 then
				Juice.confetti(20 + got * 5)
			end
			local text = ("Dive done! %d treasure, %d creature%s, %dm deep"):format(info.treasures, got, if got == 1 then "" else "s", info.meters)
			hud.toast(text, Color3.fromRGB(160, 230, 255))
			if got > 0 then
				task.delay(1.5, function()
					hud.toast("Carry your creatures to YOUR AQUARIUM to make them earn!", Color3.fromRGB(255, 240, 140))
				end)
			end
		end
		if info.record then
			task.delay(0.8, function()
				Juice.bigText(("NEW DEPTH RECORD! %sm"):format(Format.number(info.meters)), GOLD, { y = 0.22, hold = 1.2, width = 640 })
			end)
		end
		Juice.play("Jump", 0.6)
		showBaseButton()
	end)

	player.CharacterAdded:Connect(function()
		removeVelocity()
	end)
	return { treasureGrabbed = treasureGrabbed.Event, creatureCaught = creatureCaught.Event }
end

return DiveController
