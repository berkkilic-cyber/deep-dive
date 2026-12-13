-- Things you buy with cash. All of it resets when you rebirth.
-- Trainers: Lungs per tap. Air tank: extra seconds of air. Flippers: swim speed.
-- Harpoon: power (fewer taps per creature), range (studs) and luck.

local Gear = {}

Gear.Trainers = {
	{ name = "Bucket of Water", icon = "🪣", power = 1, price = 0 },
	{ name = "Bathtub", icon = "🛁", power = 3, price = 5000 },
	{ name = "Swimming Pool", icon = "🏊", power = 10, price = 100000 },
	{ name = "Diving Tank", icon = "🤿", power = 40, price = 2500000 },
	{ name = "Pressure Chamber", icon = "⚙️", power = 150, price = 50000000 },
}

Gear.Tanks = {
	{ name = "No Tank", icon = "💨", air = 0, price = 0 },
	{ name = "Snorkel", icon = "🤿", air = 8, price = 1000 },
	{ name = "Small Tank", icon = "🧯", air = 18, price = 15000 },
	{ name = "Scuba Tank", icon = "🛢️", air = 32, price = 250000 },
	{ name = "Twin Tanks", icon = "⛽", air = 55, price = 5000000 },
	{ name = "Rebreather", icon = "🫧", air = 90, price = 100000000 },
}

Gear.Flippers = {
	{ name = "Bare Feet", icon = "🦶", speed = 1, price = 0 },
	{ name = "Rubber Flippers", icon = "🩴", speed = 1.2, price = 1500 },
	{ name = "Pro Flippers", icon = "🐸", speed = 1.45, price = 25000 },
	{ name = "Jet Flippers", icon = "🚀", speed = 1.75, price = 400000 },
	{ name = "Turbo Fins", icon = "⚡", speed = 2.1, price = 8000000 },
	{ name = "Mermaid Tail", icon = "🧜", speed = 2.5, price = 150000000 },
}

Gear.Harpoons = {
	{ name = "Stick Spear", icon = "🥢", power = 1, range = 30, luck = 1, price = 0 },
	{ name = "Hand Harpoon", icon = "🪝", power = 3, range = 36, luck = 1.1, price = 2500 },
	{ name = "Spear Gun", icon = "🔫", power = 8, range = 44, luck = 1.2, price = 40000 },
	{ name = "Pro Harpoon", icon = "🎯", power = 20, range = 54, luck = 1.35, price = 600000 },
	{ name = "Laser Harpoon", icon = "🔆", power = 50, range = 66, luck = 1.5, price = 12000000 },
	{ name = "Trident Launcher", icon = "🔱", power = 120, range = 80, luck = 1.75, price = 250000000 },
}

-- The shop tabs, in order. `field` is where the level is saved in player data.
Gear.Kinds = {
	{ key = "trainer", title = "TRAINERS", list = Gear.Trainers },
	{ key = "tank", title = "AIR TANKS", list = Gear.Tanks },
	{ key = "flippers", title = "FLIPPERS", list = Gear.Flippers },
	{ key = "harpoon", title = "HARPOONS", list = Gear.Harpoons },
}

function Gear.list(key: string)
	for _, kind in Gear.Kinds do
		if kind.key == key then
			return kind.list
		end
	end
	return nil
end

-- One line describing what a gear level does, for the shop.
function Gear.describe(key: string, item): string
	if key == "trainer" then
		return ("+%s Lungs per tap"):format(tostring(item.power))
	elseif key == "tank" then
		return ("+%d seconds of air"):format(item.air)
	elseif key == "flippers" then
		return ("x%s swim speed"):format(tostring(item.speed))
	else
		return ("x%d power, %d range, x%s luck"):format(item.power, item.range, tostring(item.luck))
	end
end

return Gear
