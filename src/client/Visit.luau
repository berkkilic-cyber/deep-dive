-- VISIT: see another player's aquarium (a random one, or one of the most liked), even when
-- they're offline. It appears on the gallery stage in the hub, only on your screen.
-- LIKE it once a day; the most liked aquariums top the leaderboard.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Worlds = require(Shared:WaitForChild("Worlds"))
local Rolls = require(Shared:WaitForChild("Rolls"))
local Format = require(Shared:WaitForChild("Format"))
local ModelLib = require(Shared:WaitForChild("ModelLib"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Visit = {}

local PURPLE = Color3.fromRGB(190, 110, 255)
local TANK_SIZE = Vector3.new(34, 16, 16)

function Visit.init(player: Player, hud, remotes: Folder, button: TextButton)
	local visitRemote = remotes:WaitForChild("VisitAquarium") :: RemoteFunction
	local likeRemote = remotes:WaitForChild("LikeAquarium") :: RemoteFunction

	local bar = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.fromOffset(560, 120),
		BackgroundColor3 = Color3.fromRGB(45, 25, 70),
		Visible = false,
		ZIndex = 20,
		Parent = hud.screen,
	}, { UiKit.corner(16), UiKit.stroke(4, PURPLE) })
	local title = UiKit.label({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 34), ZIndex = 21, Parent = bar })
	local sub = UiKit.label({ Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 0, 22), TextColor3 = Color3.fromRGB(210, 190, 255), ZIndex = 21, Parent = bar })
	local buttons = UiKit.new("Frame", { Position = UDim2.fromOffset(10, 66), Size = UDim2.new(1, -20, 0, 46), BackgroundTransparency = 1, ZIndex = 21, Parent = bar })
	UiKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = buttons })
	local likeButton = UiKit.button({ Size = UDim2.fromOffset(120, 46), Text = "LIKE", BackgroundColor3 = Color3.fromRGB(230, 70, 130), ZIndex = 22, Parent = buttons })
	local randomButton = UiKit.button({ Size = UDim2.fromOffset(120, 46), Text = "RANDOM", BackgroundColor3 = PURPLE, ZIndex = 22, Parent = buttons })
	local topButton = UiKit.button({ Size = UDim2.fromOffset(120, 46), Text = "TOP", BackgroundColor3 = Color3.fromRGB(230, 160, 30), ZIndex = 22, Parent = buttons })
	local leaveButton = UiKit.button({ Size = UDim2.fromOffset(120, 46), Text = "LEAVE", BackgroundColor3 = Color3.fromRGB(110, 110, 130), ZIndex = 22, Parent = buttons })

	local shown: Model? = nil
	local visiting = nil

	local function clear()
		if shown then
			shown:Destroy()
			shown = nil
		end
	end

	-- builds the visited tank on the gallery stage (only on this screen)
	local function build(snap)
		clear()
		local world = workspace:FindFirstChild("World")
		local marker = world and world:FindFirstChild("GalleryTank", true) :: BasePart?
		if not marker then
			return
		end
		local model = Instance.new("Model")
		model.Name = "VisitedAquarium"
		local center = marker.CFrame
		local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, transparency: number?)
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.Size = size
			p.CFrame = cf
			p.Color = color
			p.Material = material
			p.Transparency = transparency or 0
			p.Parent = model
			return p
		end
		part(TANK_SIZE, center, Color3.fromRGB(140, 200, 255), Enum.Material.Glass, 0.75)
		part(Vector3.new(TANK_SIZE.X, 1, TANK_SIZE.Z), center * CFrame.new(0, -TANK_SIZE.Y / 2 + 0.5, 0), Color3.fromRGB(240, 220, 160), Enum.Material.Sand)
		part(Vector3.new(TANK_SIZE.X + 1, 1.5, TANK_SIZE.Z + 1), center * CFrame.new(0, -TANK_SIZE.Y / 2 - 0.25, 0), Color3.fromRGB(60, 30, 90), Enum.Material.SmoothPlastic)
		local inner = TANK_SIZE - Vector3.new(4, 4, 4)
		for index, entry in snap.creatures do
			local def = Worlds.creatures[entry.id]
			if def then
				local size = Rolls.get(entry.size)
				local fish = ModelLib.creature(def, 1)
				ModelLib.fit(fish, math.clamp(def.length * (if size then size.scale else 1) * 0.6, 1.6, 8))
				ModelLib.decorate(fish, entry.rarity, entry.mutation)
				local rng = Random.new(index * 7919)
				local home = center * CFrame.new(rng:NextNumber(-inner.X * 0.3, inner.X * 0.3), rng:NextNumber(-inner.Y * 0.3, inner.Y * 0.3), rng:NextNumber(-inner.Z * 0.25, inner.Z * 0.25))
				fish:PivotTo(home)
				fish:SetAttribute("Home", home.Position)
				fish:SetAttribute("Radius", inner.Z * 0.25)
				fish:SetAttribute("Speed", rng:NextNumber(0.4, 0.9))
				fish:SetAttribute("Phase", rng:NextNumber(0, math.pi * 2))
				CollectionService:AddTag(fish, "Swimmer")
				fish.Parent = model
			end
		end
		model.Parent = workspace
		shown = model
		-- walk the visitor over to look at it
		local standAt = marker:GetAttribute("StandAt")
		local character = player.Character
		if typeof(standAt) == "Vector3" and character and player:GetAttribute("Diving") ~= true then
			character:PivotTo(CFrame.lookAt(standAt, Vector3.new(center.X, standAt.Y, center.Z)))
		end
	end

	local function show(snap, message: string)
		visiting = snap
		build(snap)
		title.Text = snap.name .. "'s Aquarium"
		sub.Text = ("%d creatures  |  %s/s  |  %s likes"):format(#snap.creatures, Format.cash(snap.income or 0), Format.number(snap.likes or 0))
		bar.Visible = true
		if message ~= "" then
			hud.toast(message, PURPLE)
		end
		Juice.flash(PURPLE, 0.3)
	end

	local busy = false
	local function go(mode: string)
		if busy then
			return
		end
		if player:GetAttribute("Diving") == true then
			hud.toast("Finish your dive first!", Color3.fromRGB(255, 150, 120))
			return
		end
		busy = true
		local snap, message = visitRemote:InvokeServer(mode)
		busy = false
		if snap then
			show(snap, message or "")
		else
			hud.toast(message or "No aquariums to visit yet!", Color3.fromRGB(255, 150, 120))
		end
	end

	button.Activated:Connect(function()
		go("random")
	end)
	randomButton.Activated:Connect(function()
		go("random")
	end)
	topButton.Activated:Connect(function()
		go("top")
	end)
	leaveButton.Activated:Connect(function()
		bar.Visible = false
		visiting = nil
		clear()
	end)
	likeButton.Activated:Connect(function()
		if not visiting then
			return
		end
		local ok, message, likes = likeRemote:InvokeServer(visiting.userId)
		hud.toast(message, if ok then Color3.fromRGB(255, 130, 190) else Color3.fromRGB(255, 180, 140))
		if ok then
			visiting.likes = likes
			sub.Text = ("%d creatures  |  %s/s  |  %s likes"):format(#visiting.creatures, Format.cash(visiting.income or 0), Format.number(likes or 0))
			Juice.bigText("♥", Color3.fromRGB(255, 90, 150), { y = 0.4, hold = 0.6, width = 160, height = 160 })
			Juice.play("Ping", 0.7, 1.5)
		end
	end)
end

return Visit
