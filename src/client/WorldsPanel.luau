-- WORLDS: every world, what it needs, and a GO button. (The portals in the hub do the same.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Worlds = require(Shared:WaitForChild("Worlds"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local WorldsPanel = {}

function WorldsPanel.init(player: Player, hud, remotes: Folder, button: TextButton)
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	local panel = UiKit.panel(hud.screen, "WORLDS", Vector2.new(560, 500), Color3.fromRGB(120, 255, 180))
	local list = UiKit.scroll(panel.body)

	local function go(target: string)
		local ok, message = travel:InvokeServer(target)
		hud.toast(message, if ok then Color3.fromRGB(140, 255, 200) else Color3.fromRGB(255, 140, 120))
		if ok then
			panel.hide()
			Juice.flash(Color3.new(1, 1, 1), 0.5)
			if target ~= "Hub" then
				Juice.bigText(Worlds.get(target).name:upper(), Worlds.get(target).waterColor:Lerp(Color3.new(1, 1, 1), 0.4), { y = 0.3, hold = 1.2, width = 600 })
			end
		end
	end

	local function render()
		UiKit.clear(list)
		local hubRow = UiKit.row(list, 0, "HUB ISLAND", "Your aquarium, shop, portals and leaderboards", "GO", Color3.fromRGB(60, 180, 75))
		hubRow.button.Activated:Connect(function()
			go("Hub")
		end)
		local rebirths = player:GetAttribute("Rebirths") or 0
		local lungs = player:GetAttribute("Lungs") or 0
		local highest = player:GetAttribute("HighestLungs") or 0
		for i, world in Worlds.list do
			local open = Worlds.canEnter(world, rebirths, lungs, highest)
			local need = if open then ("Loot x%s, training pool x%s"):format(Format.number(world.lootMult), tostring(world.trainMult)) else ("Needs 🔄 %d rebirths + %s Lungs"):format(world.rebirths, Format.number(world.lungs))
			local row = UiKit.row(list, i, world.name:upper(), need, if open then "GO" else "LOCKED", if open then Color3.fromRGB(40, 150, 255) else Color3.fromRGB(90, 90, 100))
			row.frame.BackgroundColor3 = world.waterColor:Lerp(Color3.fromRGB(20, 30, 50), 0.6)
			row.button.Activated:Connect(function()
				go(world.id)
			end)
		end
	end
	panel.opened:Connect(render)
	button.Activated:Connect(panel.toggle)
	return panel
end

return WorldsPanel
