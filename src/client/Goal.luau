-- "NEXT:" line under the Lungs bar. Once the tutorial is over it always tells you the one
-- most useful thing to do right now, so there is never a moment with no goal.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Gear = require(Shared:WaitForChild("Gear"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)

local Goal = {}

local TUTORIAL_STEPS = 9 -- the tutorial (Tutorial.luau) owns the screen until it is done
local GEAR_ATTRIBUTE = { trainer = "Trainer", tank = "Tank", flippers = "Flippers", harpoon = "Harpoon" }

function Goal.init(player: Player, hud)
	local label = UiKit.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		Size = UDim2.fromOffset(440, 28),
		TextColor3 = Color3.fromRGB(140, 255, 180),
		BackgroundTransparency = 0.25,
		BackgroundColor3 = Color3.fromRGB(15, 20, 40),
		Visible = false,
		Parent = hud.screen,
	})
	UiKit.corner(8).Parent = label
	UiKit.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = label })

	local function attr(name: string): number
		local value = player:GetAttribute(name)
		return if typeof(value) == "number" then value else 0
	end

	local function nextGoal(): string
		local rebirths, lungs, cash = attr("Rebirths"), attr("Lungs"), attr("Cash")
		local limit = player:GetAttribute("LungLimit")
		limit = if typeof(limit) == "number" then limit else 1000
		if attr("Carrying") > 0 then
			return "Carry your catch to YOUR AQUARIUM"
		end
		if limit > 0 and lungs >= limit and rebirths < Config.MAX_REBIRTHS then
			return "Your Lungs are full: press REBIRTH!"
		end
		-- the cheapest piece of gear you can pay for right now
		local best, bestPrice = nil, math.huge
		for _, kind in Gear.Kinds do
			local item = kind.list[attr(GEAR_ATTRIBUTE[kind.key]) + 1]
			if item and cash >= item.price and item.price < bestPrice then
				best, bestPrice = item, item.price
			end
		end
		if best then
			return ("Buy the %s at the DIVE SHOP"):format(best.name)
		end
		local nextTier = Config.AQUARIUM_TIERS[attr("AquariumLevel") + 1]
		if nextTier and cash >= nextTier.cost then
			return ("Upgrade to the %s (AQUARIUM button)"):format(nextTier.name)
		end
		-- a world you have the rebirths for but not the Lungs yet
		local highest = math.max(lungs, attr("HighestLungs"))
		for _, world in Worlds.list do
			if rebirths >= world.rebirths and highest < world.lungs then
				return ("Train to %s Lungs to open the %s (%s to go)"):format(Format.number(world.lungs), world.name:upper(), Format.number(world.lungs - highest))
			end
		end
		if attr("CashPerSecond") <= 0 then
			return "Dive and catch a creature for your aquarium"
		end
		if limit > 0 and rebirths < Config.MAX_REBIRTHS then
			return ("Train to %s Lungs to REBIRTH (%s to go)"):format(Format.number(limit), Format.number(limit - lungs))
		end
		return "Dive deep for rare creatures and fill your BOOK"
	end

	local function refresh()
		local tutorialDone = attr("TutorialStep") > TUTORIAL_STEPS
		label.Visible = tutorialDone and player:GetAttribute("Diving") ~= true
		if label.Visible then
			label.Text = "NEXT: " .. nextGoal()
		end
	end
	for _, name in { "TutorialStep", "Diving", "Carrying", "Lungs", "LungLimit", "Rebirths", "Cash", "AquariumLevel", "Trainer", "Tank", "Flippers", "Harpoon", "CashPerSecond" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return Goal
