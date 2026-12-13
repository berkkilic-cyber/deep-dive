-- Things that make the world feel alive, all done on each player's own computer:
--   * creatures swim around inside every aquarium, Rainbow ones cycle colors, kelp sways
--   * each world has its own water color, and it gets darker the deeper you go
--   * the VIP door lets VIPs walk through (and offers the pass to everyone else)
--   * VIPs get a [VIP] tag in chat
--   * rare-catch announcements for the whole server

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Rolls = require(Shared:WaitForChild("Rolls"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local ModelLib = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelLib"))

local WorldFx = {}

local player = Players.LocalPlayer

local function worldAt(position: Vector3)
	for _, world in Worlds.list do
		local center = Worlds.center(world, Config)
		local half = Config.BASIN_SIZE / 2 + 100
		if math.abs(position.X - center.X) <= half and math.abs(position.Z) <= half then
			return world
		end
	end
	return nil
end

function WorldFx.init(hud, remotes: Folder)
	------------------------------------------------------------------------
	-- Swimming creatures, rainbow colors, swaying kelp
	------------------------------------------------------------------------
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local camPos = workspace.CurrentCamera.CFrame.Position
		for _, model in CollectionService:GetTagged("Swimmer") do
			if model:IsA("Model") and model.Parent then
				local home = model:GetAttribute("Home")
				if typeof(home) == "Vector3" and (home - camPos).Magnitude < 220 then
					local radius = model:GetAttribute("Radius") or 3
					local speed = model:GetAttribute("Speed") or 0.5
					local phase = model:GetAttribute("Phase") or 0
					local a = phase + t * speed
					local pos = home + Vector3.new(math.cos(a) * radius, math.sin(a * 1.7) * 0.8, math.sin(a) * radius * 0.5)
					local b = a + 0.1
					local ahead = home + Vector3.new(math.cos(b) * radius, math.sin(b * 1.7) * 0.8, math.sin(b) * radius * 0.5)
					model:PivotTo(CFrame.lookAt(pos, ahead))
					ModelLib.animate(model, t + phase)
				end
			end
		end
		local hue = (t * 0.25) % 1
		for _, model in CollectionService:GetTagged("Rainbow") do
			if model:IsA("Model") then
				local i = 0
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") and d ~= model.PrimaryPart and d.Transparency < 1 then
						i += 1
						d.Color = Color3.fromHSV((hue + i * 0.07) % 1, 0.7, 1)
					end
				end
			end
		end
		for _, model in CollectionService:GetTagged("Sway") do
			if model:IsA("Model") and model.PrimaryPart then
				local base = model:GetAttribute("Base")
				if typeof(base) ~= "CFrame" then
					base = model:GetPivot()
					model:SetAttribute("Base", base)
				end
				local x = (base :: CFrame).Position.X
				model:PivotTo((base :: CFrame) * CFrame.Angles(math.sin(t * 0.8 + x) * 0.08, 0, math.cos(t * 0.6 + x) * 0.08))
			end
		end
	end)

	------------------------------------------------------------------------
	-- Each world's water color, darker the deeper you are
	------------------------------------------------------------------------
	local terrain = workspace.Terrain
	local defaultWater = terrain.WaterColor
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "UnderwaterTint"
	tint.Enabled = false
	tint.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Name = "UnderwaterBlur"
	blur.Size = 3
	blur.Enabled = false
	blur.Parent = Lighting
	local baseBrightness = Lighting.Brightness
	local lastWorld = nil
	task.spawn(function()
		while true do
			task.wait(0.15)
			local cam = workspace.CurrentCamera.CFrame.Position
			local world = worldAt(cam)
			if world ~= lastWorld then
				lastWorld = world
				terrain.WaterColor = if world then world.waterColor else defaultWater
				terrain.WaterTransparency = if world then world.waterTransparency else 0.6
			end
			local underwater = world ~= nil and cam.Y < Config.WATER_LEVEL - 0.5
			tint.Enabled = underwater
			blur.Enabled = underwater
			if underwater and world then
				local share = math.clamp((Config.WATER_LEVEL - cam.Y) / world.depth, 0, 1)
				tint.TintColor = world.waterColor:Lerp(Color3.new(1, 1, 1), 0.55 - share * 0.35)
				tint.Brightness = -0.05 - share * 0.25
				tint.Contrast = 0.1
				Lighting.Brightness = baseBrightness * (1 - share * 0.6)
			else
				Lighting.Brightness = baseBrightness
			end
		end
	end)

	------------------------------------------------------------------------
	-- VIP door and chat tag
	------------------------------------------------------------------------
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local door = world and world:FindFirstChild("VIPDoor", true) :: BasePart?
		if not door then
			return
		end
		local function refresh()
			door.CanCollide = player:GetAttribute("Pass_VIP") ~= true
		end
		player:GetAttributeChangedSignal("Pass_VIP"):Connect(refresh)
		refresh()
		local lastOffer = 0
		door.Touched:Connect(function(hit)
			if hit.Parent ~= player.Character or player:GetAttribute("Pass_VIP") == true then
				return
			end
			if os.clock() - lastOffer < 8 then
				return
			end
			lastOffer = os.clock()
			if Config.GamePasses.VIP ~= 0 then
				MarketplaceService:PromptGamePassPurchase(player, Config.GamePasses.VIP)
			else
				hud.toast("VIP only!", Color3.fromRGB(255, 210, 80))
			end
		end)
	end)
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		if sender and sender:GetAttribute("Pass_VIP") == true then
			props.PrefixText = "<font color='#FFD24A'>[VIP]</font> " .. message.PrefixText
		end
		return props
	end

	------------------------------------------------------------------------
	-- Rare-catch announcements (anyone in the server)
	------------------------------------------------------------------------
	local banner = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 170),
		Size = UDim2.fromOffset(720, 40),
		BackgroundTransparency = 0.25,
		BackgroundColor3 = Color3.fromRGB(20, 20, 40),
		Visible = false,
		ZIndex = 55,
		Parent = hud.screen,
	})
	UiKit.corner(12).Parent = banner
	local token = 0
	local announce = remotes:WaitForChild("Announce") :: RemoteEvent
	announce.OnClientEvent:Connect(function(info)
		token += 1
		local mine = token
		local color = if info.mutation then Rolls.get(info.mutation).color else Rolls.get(info.rarity).color
		banner.Text = info.text
		banner.TextColor3 = color
		banner.Visible = true
		Juice.punch(banner, 0.3)
		Juice.play("Ping", 0.5, 0.9)
		task.delay(5, function()
			if mine == token then
				banner.Visible = false
			end
		end)
	end)
end

return WorldFx
