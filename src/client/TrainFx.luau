-- What training looks like. Everyone standing on a training station (yours and other
-- players') pumps their arms up and down, bobs, and breathes out bubbles. For you there's
-- also a glowing ring that pulses out of your station every time your Lungs grow.
-- (The server sets each player's "Station" attribute; this script only draws.)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local TrainFx = {}

local PUMPS_PER_SECOND = 1.5

local function joint(character: Model, partName: string, jointName: string): Motor6D?
	local part = character:FindFirstChild(partName)
	local j = part and part:FindFirstChild(jointName)
	return if j and j:IsA("Motor6D") then j else nil
end

local function setBubbles(character: Model, on: boolean)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local emitter = head:FindFirstChild("TrainBubbles") :: ParticleEmitter?
	if not emitter then
		if not on then
			return
		end
		local e = Instance.new("ParticleEmitter")
		e.Name = "TrainBubbles"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(170, 230, 255))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(1, 1.6)
		e.Rate = 10
		e.Speed = NumberRange.new(3, 5)
		e.SpreadAngle = Vector2.new(25, 25)
		e.EmissionDirection = Enum.NormalId.Top
		e.LightEmission = 0.6
		e.Parent = head
		emitter = e
	end
	(emitter :: ParticleEmitter).Enabled = on
end

function TrainFx.init(player: Player)
	-- arm pumps + bob for everyone who is training (after the normal animations each frame)
	RunService.Stepped:Connect(function()
		local t = os.clock()
		for _, other in Players:GetPlayers() do
			local character = other.Character
			if not character then
				continue
			end
			local training = (other:GetAttribute("Station") or 0) > 0
			setBubbles(character, training)
			if not training then
				continue
			end
			local hum = character:FindFirstChildOfClass("Humanoid")
			if hum and hum.MoveDirection.Magnitude > 0.1 then
				continue -- walking across the pad: let the walk animation play
			end
			local wave = (math.sin(t * math.pi * 2 * PUMPS_PER_SECOND) + 1) / 2 -- 0..1
			local lift = math.rad(40 + wave * 130)
			local bob = CFrame.new(0, -0.25 * (1 - wave), 0)
			-- R15 characters
			local rs = joint(character, "RightUpperArm", "RightShoulder")
			local ls = joint(character, "LeftUpperArm", "LeftShoulder")
			if rs and ls then
				rs.Transform = CFrame.Angles(lift, 0, 0)
				ls.Transform = CFrame.Angles(lift, 0, 0)
				local re = joint(character, "RightLowerArm", "RightElbow")
				local le = joint(character, "LeftLowerArm", "LeftElbow")
				if re and le then
					re.Transform = CFrame.Angles(math.rad(70 * (1 - wave)), 0, 0)
					le.Transform = CFrame.Angles(math.rad(70 * (1 - wave)), 0, 0)
				end
				local root = joint(character, "LowerTorso", "Root")
				if root then
					root.Transform = bob
				end
			else
				-- R6 characters
				local r6r = joint(character, "Torso", "Right Shoulder")
				local r6l = joint(character, "Torso", "Left Shoulder")
				if r6r and r6l then
					r6r.Transform = CFrame.Angles(0, 0, lift)
					r6l.Transform = CFrame.Angles(0, 0, -lift)
				end
				local root = joint(character, "HumanoidRootPart", "RootJoint")
				if root then
					root.Transform = bob
				end
			end
		end
	end)

	-- a ring of light pulses out of your station each time you gain Lungs there
	local lastLungs = player:GetAttribute("Lungs") or 0
	local lastRing = 0
	player:GetAttributeChangedSignal("Lungs"):Connect(function()
		local lungs = player:GetAttribute("Lungs") or 0
		local gained = lungs > lastLungs
		lastLungs = lungs
		if not gained or (player:GetAttribute("Station") or 0) <= 0 or os.clock() - lastRing < 0.3 then
			return
		end
		lastRing = os.clock()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Material = Enum.Material.Neon
		ring.Color = Color3.fromRGB(150, 230, 255)
		ring.Transparency = 0.3
		ring.Size = Vector3.new(0.2, 3, 3)
		ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = workspace
		local tween = TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 11, 11), Transparency = 1 })
		tween.Completed:Once(function()
			ring:Destroy()
		end)
		tween:Play()
	end)
end

return TrainFx
