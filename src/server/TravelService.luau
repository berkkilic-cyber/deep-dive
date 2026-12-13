-- Getting around: the portals in the hub, the WORLDS menu, and the "back to hub" portals.
-- A world opens with enough rebirths AND Lungs (see Shared/Worlds.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local DiveService = require(script.Parent.DiveService)

local TrainingService = require(script.Parent.TrainingService)
local AquariumService = require(script.Parent.AquariumService)

local TravelService = {}

local places = {}
local hubSpawn: CFrame = CFrame.new()
local cooldown: { [Player]: number } = {}

function TravelService.travel(player: Player, target): (boolean, string)
	local data = DataService.get(player)
	local character = player.Character
	if not data or not character then
		return false, "Still loading..."
	end
	if DiveService.isDiving(player) then
		return false, "Swim back up first!"
	end
	if (cooldown[player] or 0) > os.clock() then
		return false, ""
	end
	cooldown[player] = os.clock() + 1
	if target == "Train" then
		local spot = TrainingService.bestSpot(data)
		if not spot then
			return false, "No training station found."
		end
		-- stand on the pad, facing the sign
		character:PivotTo(CFrame.lookAt(spot.position + Vector3.new(0, 3.5, -1), spot.position + Vector3.new(0, 3.5, 10)))
		return true, ("Training at the x%d station!"):format(spot.mult)
	end
	if target == "Shop" then
		local world = workspace:FindFirstChild("World")
		local stall = world and world:FindFirstChild("ShopStall", true)
		if not stall or not stall:IsA("BasePart") then
			return false, "Shop not found."
		end
		-- just in front of the counter, facing it
		local front = stall.Position + Vector3.new(0, 3.5, 11)
		character:PivotTo(CFrame.lookAt(front, Vector3.new(stall.Position.X, front.Y, stall.Position.Z)))
		return true, ""
	end
	if target == "Base" then
		-- a short walk in front of your own aquarium (so you still carry your catch in)
		character:PivotTo(AquariumService.baseSpot(player) or hubSpawn)
		return true, "Back at your base"
	end
	if target == "Hub" then
		character:PivotTo(hubSpawn)
		return true, "Back to the hub"
	end
	local world = typeof(target) == "string" and Worlds.get(target)
	if not world then
		return false, "Unknown world."
	end
	if data.rebirths < world.rebirths then
		return false, ("%s opens at %d rebirths!"):format(world.name, world.rebirths)
	end
	if not Worlds.canEnter(world, data.rebirths, data.lungs, data.highestLungs) then
		return false, ("%s needs %s Lungs!"):format(world.name, Format.number(world.lungs))
	end
	local place = places[world.id]
	character:PivotTo(place.arrive)
	data.world = world.id
	return true, "Welcome to the " .. world.name .. "!"
end

function TravelService.removePlayer(player: Player)
	cooldown[player] = nil
end

function TravelService.init(remotes, worldPlaces, spawn: CFrame)
	places = worldPlaces
	hubSpawn = spawn
	remotes.Travel.OnServerInvoke = TravelService.travel

	-- walking into a portal
	local root = workspace:WaitForChild("World")
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Target") then
			local target = d:GetAttribute("Target")
			d.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if player then
					local ok, message = TravelService.travel(player, target)
					if message ~= "" then
						remotes.Notify:FireClient(player, message, if ok then Color3.fromRGB(140, 255, 200) else Color3.fromRGB(255, 120, 120))
					end
				end
			end)
		end
	end
end

return TravelService
