-- The DIVE SHOP: four tabs (trainers, air tanks, flippers, harpoons). Each shows what you
-- have and the next one to buy. Opens from the SHOP button or the stall in the hub.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gear = require(Shared:WaitForChild("Gear"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Shop = {}

local ATTRIBUTE = { trainer = "Trainer", tank = "Tank", flippers = "Flippers", harpoon = "Harpoon" }

function Shop.init(player: Player, hud, remotes: Folder, button: TextButton)
	local buyGear = remotes:WaitForChild("BuyGear") :: RemoteFunction
	local panel = UiKit.panel(hud.screen, "DIVE SHOP", Vector2.new(560, 470))
	local tabs = UiKit.new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 31, Parent = panel.body })
	UiKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })
	local listHolder = UiKit.new("Frame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1, ZIndex = 31, Parent = panel.body })
	local list = UiKit.scroll(listHolder)

	local currentKind = "trainer"
	local tabButtons = {}

	local function render()
		UiKit.clear(list)
		local kind = nil
		for _, k in Gear.Kinds do
			if k.key == currentKind then
				kind = k
			end
		end
		if not kind then
			return
		end
		local level = player:GetAttribute(ATTRIBUTE[kind.key]) or 1
		local cash = player:GetAttribute("Cash") or 0
		for i, item in kind.list do
			local owned = i <= level
			local nextOne = i == level + 1
			local buttonText = if owned then (if i == level then "EQUIPPED" else "OWNED") elseif nextOne then Format.cash(item.price) else "LOCKED"
			local color = if owned then Color3.fromRGB(110, 110, 120) elseif nextOne and cash >= item.price then Color3.fromRGB(60, 180, 75) elseif nextOne then Color3.fromRGB(200, 140, 40) else Color3.fromRGB(80, 80, 90)
			local row = UiKit.row(list, i, item.name, Gear.describe(kind.key, item), buttonText, color)
			if nextOne then
				row.button.Activated:Connect(function()
					local ok, message = buyGear:InvokeServer(kind.key, i)
					hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 150, 120))
					if ok then
						Juice.bigText(item.name:upper() .. "!", Color3.fromRGB(120, 255, 200), { y = 0.25, hold = 0.9 })
						Juice.confetti(30)
						Juice.play("Ping", 0.8, 1.3)
					end
					render()
				end)
			end
		end
		for key, b in tabButtons do
			b.BackgroundColor3 = if key == currentKind then Color3.fromRGB(40, 150, 255) else Color3.fromRGB(60, 70, 100)
		end
	end

	for _, kind in Gear.Kinds do
		local b = UiKit.button({ Size = UDim2.new(0.25, -5, 1, 0), Text = kind.title, ZIndex = 32, Parent = tabs })
		tabButtons[kind.key] = b
		b.Activated:Connect(function()
			currentKind = kind.key
			render()
		end)
	end

	panel.opened:Connect(render)
	-- the SHOP button walks you over to the stall in the hub, then opens the shop there
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	button.Activated:Connect(function()
		if panel.frame and panel.frame.Visible then
			panel.toggle()
			return
		end
		local ok, message = travel:InvokeServer("Shop")
		if not ok and message and message ~= "" then
			hud.toast(message, Color3.fromRGB(255, 120, 120))
		end
		panel.show()
	end)
	for _, name in { "Cash", "Trainer", "Tank", "Flippers", "Harpoon" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if panel.frame.Visible and name ~= "Cash" then
				render()
			end
		end)
	end

	-- the shop stall in the hub opens it too (works whenever the stall's prompt is used)
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
		if who == player and prompt.Name == "ShopPrompt" then
			panel.show()
		end
	end)

	-- a little "!" on the SHOP button when you can afford something new
	local badge = UiKit.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(28, 28), Text = "!", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(230, 50, 50), Visible = false, ZIndex = 5, Parent = button })
	UiKit.corner(8).Parent = badge
	local function refreshBadge()
		local cash = player:GetAttribute("Cash") or 0
		local can = false
		for _, kind in Gear.Kinds do
			local level = player:GetAttribute(ATTRIBUTE[kind.key]) or 1
			local item = kind.list[level + 1]
			if item and cash >= item.price then
				can = true
			end
		end
		badge.Visible = can
	end
	player:GetAttributeChangedSignal("Cash"):Connect(refreshBadge)
	refreshBadge()

	return panel
end

return Shop
