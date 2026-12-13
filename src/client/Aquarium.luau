-- Two panels fed by the same data from the server:
--   MY AQUARIUM: every creature earning for you, best first, with a SELL button
--   BOOK (collection book): a page per world with every creature ("???" until found) and
--   the mutations you've seen. Finishing a page gives +10% cash forever.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Rolls = require(Shared:WaitForChild("Rolls"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Aquarium = {}

function Aquarium.init(player: Player, hud, remotes: Folder, aquariumButton: TextButton, bookButton: TextButton)
	local action = remotes:WaitForChild("AquariumAction") :: RemoteFunction
	local snapshot = { creatures = {}, slots = Config.AQUARIUM_SLOTS, discovered = {}, mutations = {}, pages = {}, level = 1 }

	------------------------------------------------------------------------
	-- MY AQUARIUM
	------------------------------------------------------------------------
	local panel = UiKit.panel(hud.screen, "MY AQUARIUM", Vector2.new(540, 480), Color3.fromRGB(90, 220, 255))
	local header = UiKit.label({ Size = UDim2.new(1, 0, 0, 28), TextColor3 = Color3.fromRGB(190, 230, 255), ZIndex = 32, Parent = panel.body })
	-- upgrade bar: your tank now, the next one and its price
	local upgradeBar = UiKit.new("Frame", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = Color3.fromRGB(25, 45, 75), ZIndex = 31, Parent = panel.body }, { UiKit.corner(12), UiKit.stroke(2, Color3.fromRGB(90, 220, 255)) })
	local tierLabel = UiKit.label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -200, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 230, 120), ZIndex = 32, Parent = upgradeBar })
	local nextLabel = UiKit.label({ Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -200, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 230, 255), ZIndex = 32, Parent = upgradeBar })
	local upgradeButton = UiKit.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(180, 50), Text = "UPGRADE", BackgroundColor3 = Color3.fromRGB(60, 180, 75), ZIndex = 32, Parent = upgradeBar })
	upgradeButton.Activated:Connect(function()
		local ok, message = action:InvokeServer("upgrade")
		hud.toast(message, if ok then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(255, 150, 120))
		if ok then
			Juice.confetti(50)
			Juice.flash(Color3.fromRGB(120, 220, 255), 0.3)
			Juice.play("Ping", 0.8, 1.1)
		end
	end)
	local function renderUpgrade()
		local tier = Config.AQUARIUM_TIERS[snapshot.level] or Config.AQUARIUM_TIERS[1]
		local nextTier = Config.AQUARIUM_TIERS[snapshot.level + 1]
		tierLabel.Text = ("%s  (x%s income)"):format(tier.name:upper(), tostring(tier.income))
		if nextTier then
			nextLabel.Text = ("Next: %s, +%d slots, x%s income"):format(nextTier.name, nextTier.slots - tier.slots, tostring(nextTier.income))
			upgradeButton.Text = Format.cash(nextTier.cost)
			local afford = (player:GetAttribute("Cash") or 0) >= nextTier.cost
			upgradeButton.BackgroundColor3 = if afford then Color3.fromRGB(60, 180, 75) else Color3.fromRGB(110, 110, 130)
			upgradeButton.Visible = true
		else
			nextLabel.Text = "The best aquarium in the ocean!"
			upgradeButton.Visible = false
		end
	end
	player:GetAttributeChangedSignal("Cash"):Connect(function()
		if panel.frame.Visible then
			renderUpgrade()
		end
	end)
	local holder = UiKit.new("Frame", { Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 1, -104), BackgroundTransparency = 1, ZIndex = 31, Parent = panel.body })
	local list = UiKit.scroll(holder)

	local function renderAquarium()
		renderUpgrade()
		UiKit.clear(list)
		header.Text = ("%d / %d slots   |   %s/s"):format(#snapshot.creatures, snapshot.slots, Format.cash(player:GetAttribute("CashPerSecond") or 0))
		if #snapshot.creatures == 0 then
			UiKit.label({ Size = UDim2.new(1, 0, 0, 60), Text = "Empty! Dive and harpoon creatures to fill it.", ZIndex = 32, Parent = list })
			return
		end
		for i, c in snapshot.creatures do
			local def = Worlds.creatures[c.id]
			local name = if def then def.name else c.id
			local rarity = Rolls.get(c.rarity)
			local row = UiKit.row(list, i, Rolls.title(name, c.rarity, c.size, c.mutation), "+" .. Format.cash(c.income) .. "/s", "SELL " .. Format.cash(c.sell), Color3.fromRGB(200, 90, 60))
			row.title.TextColor3 = if c.mutation then Rolls.get(c.mutation).color else rarity.color
			row.button.Activated:Connect(function()
				local ok, message = action:InvokeServer("sell", i)
				hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 150, 120))
			end)
		end
	end

	------------------------------------------------------------------------
	-- COLLECTION BOOK
	------------------------------------------------------------------------
	local book = UiKit.panel(hud.screen, "COLLECTION BOOK", Vector2.new(600, 500), Color3.fromRGB(255, 200, 80))
	local pageTabs = UiKit.new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		ZIndex = 31,
		Parent = book.body,
	})
	UiKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = pageTabs })
	local pageInfo = UiKit.label({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 28), TextColor3 = Color3.fromRGB(255, 230, 150), ZIndex = 32, Parent = book.body })
	local grid = UiKit.new("ScrollingFrame", { Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 1, -90), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 31, Parent = book.body })
	UiKit.new("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 150), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	local currentPage = "Lake"
	local tabButtons = {}

	local function renderBook()
		UiKit.clear(grid)
		local world = Worlds.get(currentPage)
		local found = 0
		for i, def in world.creatures do
			local known = snapshot.discovered[def.id] == true
			if known then
				found += 1
			end
			local cell = UiKit.new("Frame", { BackgroundColor3 = if known then Color3.fromRGB(40, 70, 110) else Color3.fromRGB(30, 35, 50), LayoutOrder = i, ZIndex = 32, Parent = grid }, { UiKit.corner(12), UiKit.stroke(2) })
			UiKit.label({ Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 34), Text = if known then def.name else "???", TextColor3 = if known then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 140), ZIndex = 33, Parent = cell })
			UiKit.label({ Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 0, 22), Text = if known then ("Base %s/s"):format(Format.cash(def.income * world.lootMult)) else "Not found yet", TextColor3 = Color3.fromRGB(170, 200, 230), ZIndex = 33, Parent = cell })
			-- mutation badges
			local row = UiKit.new("Frame", { Position = UDim2.fromOffset(8, 72), Size = UDim2.new(1, -16, 0, 34), BackgroundTransparency = 1, ZIndex = 33, Parent = cell })
			UiKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = row })
			local seen = snapshot.mutations[def.id] or {}
			for _, m in Rolls.Mutations do
				local has = seen[m.id] == true
				local badge = UiKit.label({ Size = UDim2.new(0.25, -4, 1, 0), Text = if has then m.id else "?", TextColor3 = if has then m.color else Color3.fromRGB(90, 90, 110), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(20, 25, 40), ZIndex = 34, Parent = row })
				UiKit.corner(8).Parent = badge
			end
			UiKit.label({ Position = UDim2.fromOffset(8, 112), Size = UDim2.new(1, -16, 0, 22), Text = if known then ("Deeper than %d%%"):format(def.minDepth * 100) else "", TextColor3 = Color3.fromRGB(150, 170, 200), ZIndex = 33, Parent = cell })
		end
		local done = snapshot.pages[currentPage] == true
		pageInfo.Text = if done then ("%s: COMPLETE! +%d%% cash forever"):format(world.name, Config.PAGE_BONUS * 100) else ("%s: %d/%d found. Find them all for +%d%% cash forever!"):format(world.name, found, #world.creatures, Config.PAGE_BONUS * 100)
		for id, b in tabButtons do
			b.BackgroundColor3 = if id == currentPage then Color3.fromRGB(230, 160, 30) elseif snapshot.pages[id] then Color3.fromRGB(60, 160, 80) else Color3.fromRGB(60, 70, 100)
		end
	end
	for _, world in Worlds.list do
		local b = UiKit.button({ Size = UDim2.fromOffset(110, 44), Text = world.name, ZIndex = 32, Parent = pageTabs })
		tabButtons[world.id] = b
		b.Activated:Connect(function()
			currentPage = world.id
			renderBook()
		end)
	end

	------------------------------------------------------------------------
	local event = remotes:WaitForChild("Aquarium") :: RemoteEvent
	local firstSnapshot = true
	event.OnClientEvent:Connect(function(data)
		local pagesBefore = snapshot.pages
		snapshot = data
		if panel.frame.Visible then
			renderAquarium()
		end
		if book.frame.Visible then
			renderBook()
		end
		if not firstSnapshot then
			for id in data.pages do
				if not pagesBefore[id] then
					Juice.bigText(Worlds.get(id).name:upper() .. " PAGE COMPLETE!", Color3.fromRGB(255, 215, 80), { y = 0.28, hold = 1.6, width = 700 })
					Juice.confetti(80)
				end
			end
		end
		firstSnapshot = false
	end)
	panel.opened:Connect(renderAquarium)
	book.opened:Connect(renderBook)
	aquariumButton.Activated:Connect(panel.toggle)
	bookButton.Activated:Connect(book.toggle)

	-- "+$12" floats up over your tank every second, so you can see it earning
	task.spawn(function()
		local TweenService = game:GetService("TweenService")
		while true do
			task.wait(1)
			local cps = player:GetAttribute("CashPerSecond") or 0
			local world = workspace:FindFirstChild("World")
			local plots = world and world:FindFirstChild("Plots", true)
			local camera = workspace.CurrentCamera
			if cps > 0 and plots and camera then
				for _, plot in plots:GetChildren() do
					if plot:GetAttribute("OwnerUserId") == player.UserId then
						local post = plot:FindFirstChild("SignPost") :: BasePart?
						if post and (post.Position - camera.CFrame.Position).Magnitude < 160 then
							local gui = Instance.new("BillboardGui")
							gui.Size = UDim2.fromOffset(160, 50)
							gui.StudsOffset = Vector3.new(math.random(-30, 30) / 10, -4, 0)
							gui.LightInfluence = 0
							gui.Adornee = post
							local label = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = "+" .. Format.cash(cps), TextColor3 = Color3.fromRGB(120, 255, 120), Parent = gui })
							gui.Parent = hud.screen
							local rise = TweenService:Create(gui, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = gui.StudsOffset + Vector3.new(0, 4, 0) })
							TweenService:Create(label, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
							rise.Completed:Once(function()
								gui:Destroy()
							end)
							rise:Play()
						end
						break
					end
				end
			end
		end
	end)

	------------------------------------------------------------------------
	-- Carrying your catch home: a note on screen, a marker over YOUR tank, and a
	-- little party when the creatures jump in.
	------------------------------------------------------------------------
	local carryLabel = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -84),
		Size = UDim2.fromOffset(520, 40),
		TextColor3 = Color3.fromRGB(255, 240, 140),
		Visible = false,
		Parent = hud.screen,
	})
	local marker = Instance.new("BillboardGui")
	marker.Name = "MyAquariumMarker"
	marker.Size = UDim2.fromOffset(300, 60)
	marker.StudsOffset = Vector3.new(0, 15, 0)
	marker.MaxDistance = 700
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.Enabled = false
	local markerLabel = UiKit.label({ Size = UDim2.fromScale(1, 1), Text = "⬇ YOUR AQUARIUM ⬇", TextColor3 = Color3.fromRGB(255, 240, 140), Parent = marker })
	marker.Parent = hud.screen
	local function refreshCarry()
		local carrying = player:GetAttribute("Carrying") or 0
		local limit = player:GetAttribute("CarryLimit") or Config.CARRY_LIMIT
		local diving = player:GetAttribute("Diving") == true
		carryLabel.Visible = carrying > 0 and not diving
		carryLabel.Text = ("🐠 %d/%d in your net. Carry them to YOUR AQUARIUM!"):format(carrying, limit)
		markerLabel.Text = if carrying > 0 then "⬇ BRING YOUR CATCH HERE ⬇" else "⬇ YOUR AQUARIUM ⬇"
		markerLabel.TextColor3 = if carrying > 0 then Color3.fromRGB(120, 255, 160) else Color3.fromRGB(255, 240, 140)
	end
	for _, name in { "Carrying", "CarryLimit", "Diving" } do
		player:GetAttributeChangedSignal(name):Connect(refreshCarry)
	end
	refreshCarry()
	task.spawn(function()
		while true do
			-- keep the marker on your own tank (it can change when you rejoin)
			local world = workspace:FindFirstChild("World")
			local plots = world and world:FindFirstChild("Plots", true)
			local mine: BasePart? = nil
			if plots then
				for _, plot in plots:GetChildren() do
					if plot:GetAttribute("OwnerUserId") == player.UserId then
						mine = plot:FindFirstChild("SignPost") :: BasePart?
					end
				end
			end
			marker.Adornee = mine
			marker.Enabled = mine ~= nil
			task.wait(2)
		end
	end)
	local deposited = remotes:WaitForChild("Deposited") :: RemoteEvent
	deposited.OnClientEvent:Connect(function(info)
		Juice.bigText(("%d CREATURE%s IN YOUR AQUARIUM!"):format(info.count, if info.count == 1 then "" else "S"), Color3.fromRGB(120, 220, 255), { y = 0.3, hold = 1.3, width = 720 })
		Juice.confetti(25 + info.count * 6)
		Juice.play("Ping", 0.8, 1.2)
		if info.income > 0 then
			hud.toast("+" .. Format.cash(info.income) .. " every second!", Color3.fromRGB(120, 255, 120))
		end
		if info.sold > 0 then
			task.delay(1.6, function()
				hud.toast(("Aquarium full: sold %d weaker creature%s. Upgrade your aquarium for more room!"):format(info.sold, if info.sold == 1 then "" else "s"), Color3.fromRGB(255, 200, 120))
			end)
		end
	end)

	return { panel = panel, book = book }
end

return Aquarium
