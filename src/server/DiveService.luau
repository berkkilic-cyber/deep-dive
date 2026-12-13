-- Diving: the heart of the game.
--
-- Jump into a world's water and you're diving. Your air drains (faster the deeper you are),
-- your Lungs decide how deep you can go, and the water is full of glowing treasure and
-- creatures that only you can see (every dive gets fresh ones).
--   * tap treasure to grab it (instant cash once you're back up)
--   * tap a creature to harpoon it: bigger ones need a few taps (a better harpoon = fewer)
--     and every catch rolls rarity, size and maybe a mutation
--   * get back to the surface to keep everything. Run out of air and you black out and
--     drop half of this dive's loot (unless you buy an Air Refill in time).
-- The server checks every grab (distance, air, taps) so nobody can cheat it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Rolls = require(ReplicatedStorage.Shared.Rolls)
local Format = require(ReplicatedStorage.Shared.Format)
local ModelLib = require(ReplicatedStorage.Shared.ModelLib)
local Gear = require(ReplicatedStorage.Shared.Gear)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)
local AquariumService = require(script.Parent.AquariumService)

local DiveService = {}
DiveService.hubSpawn = nil :: CFrame? -- set in init

local remotes
local worldPlaces = {}
local dives: { [Player]: any } = {}
local grabWindow: { [Player]: { start: number, count: number } } = {}
local TICK = 0.2

local function root(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humanoid(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Which world's water is this position in (nil if none)?
function DiveService.worldAt(position: Vector3)
	for _, world in Worlds.list do
		local place = worldPlaces[world.id]
		if place then
			local offset = position - place.center
			if math.abs(offset.X) <= place.half and math.abs(offset.Z) <= place.half and position.Y < Config.WATER_LEVEL + 2 and position.Y > place.center.Y - world.depth - 20 then
				return world
			end
		end
	end
	return nil
end

function DiveService.isDiving(player: Player): boolean
	return dives[player] ~= nil
end

----------------------------------------------------------------------------
-- Spawning loot for one dive
----------------------------------------------------------------------------
local function floorY(x: number, z: number): number?
	local params = RaycastParams.new()
	params.IgnoreWater = true
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, Config.WATER_LEVEL - 1, z), Vector3.new(0, -1000, 0), params)
	return hit and hit.Position.Y
end

-- Pick a definition that lives at this depth share, leaning toward the deepest ones allowed.
local RARE_CHANCE = 0.08 -- how often a rare creature (whales, crocodile...) shows up where it can

local netFullNotice: { [Player]: number } = {}

local function pickDef(list, share: number, rng: Random)
	local eligible, rare = {}, {}
	for _, def in list do
		if def.minDepth <= share then
			table.insert(if def.rare then rare else eligible, def)
		end
	end
	if #rare > 0 and rng:NextNumber() < RARE_CHANCE then
		return rare[rng:NextInteger(1, #rare)]
	end
	if #eligible == 0 then
		return list[1]
	end
	-- every kind that lives here gets a fair chance (so you see lots of different ones),
	-- with the deeper, more valuable kinds a little more likely
	local total = 0
	for _, def in eligible do
		total += 1 + def.minDepth * 1.5
	end
	local roll = rng:NextNumber() * total
	for _, def in eligible do
		roll -= 1 + def.minDepth * 1.5
		if roll <= 0 then
			return def
		end
	end
	return eligible[#eligible]
end

-- Most loot is put where this diver can actually get it: within the depth their Lungs
-- allow, and a good share of it close to where they jumped in. The rest sits deeper and
-- further away, as something to come back for.
local function makeSpawns(world, place, harpoonLevel: number, depthLimit: number, origin: Vector3, starters: number)
	local rng = Random.new()
	local spawns = {}
	local forClient = {}
	local margin = 8
	local function spot(): (Vector3?, number)
		for _ = 1, 6 do
			local x = place.center.X + rng:NextNumber(-place.half + margin, place.half - margin)
			local z = rng:NextNumber(-place.half + margin, place.half - margin)
			if rng:NextNumber() < Config.LOOT_NEAR_SHARE then
				x = math.clamp(origin.X + rng:NextNumber(-Config.LOOT_NEAR_RANGE, Config.LOOT_NEAR_RANGE), place.center.X - place.half + margin, place.center.X + place.half - margin)
				z = math.clamp(origin.Z + rng:NextNumber(-Config.LOOT_NEAR_RANGE, Config.LOOT_NEAR_RANGE), -place.half + margin, place.half - margin)
			end
			local bottom = floorY(x, z) or (Config.WATER_LEVEL - world.depth)
			local top = Config.WATER_LEVEL - 4
			if top - bottom > 4 then
				-- a little more loot deeper down
				local t = math.sqrt(rng:NextNumber())
				local y = top - (top - (bottom + 2)) * t
				if rng:NextNumber() < Config.LOOT_REACHABLE_SHARE then
					local deepest = math.max(bottom + 2, Config.WATER_LEVEL - depthLimit + 1)
					y = top - (top - deepest) * t
				end
				local share = math.clamp((Config.WATER_LEVEL - y) / world.depth, 0, 1)
				return Vector3.new(x, y, z), share
			end
		end
		return nil, 0
	end
	-- an easy creature right beside where you jumped in, on the way down
	local function starterSpot(): (Vector3?, number)
		for _ = 1, 6 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local away = rng:NextNumber(5, Config.STARTER_RANGE)
			local x = math.clamp(origin.X + math.cos(angle) * away, place.center.X - place.half + margin, place.center.X + place.half - margin)
			local z = math.clamp(origin.Z + math.sin(angle) * away, -place.half + margin, place.half - margin)
			local bottom = floorY(x, z) or (Config.WATER_LEVEL - world.depth)
			local top = Config.WATER_LEVEL - 6
			local deepest = math.max(bottom + 2, Config.WATER_LEVEL - math.min(depthLimit - 1, 16))
			if top > deepest then
				local y = rng:NextNumber(deepest, top)
				return Vector3.new(x, y, z), math.clamp((Config.WATER_LEVEL - y) / world.depth, 0, 1)
			end
		end
		return nil, 0
	end
	local nextId = 0
	local function add(kind: string, starter: boolean?)
		local pos, share
		if starter then
			pos, share = starterSpot()
		else
			pos, share = spot()
		end
		if not pos then
			return
		end
		nextId += 1
		local id = tostring(nextId)
		local list = if kind == "treasure" then world.treasures else world.creatures
		-- starters are always one of the shallow, common kinds
		local def = pickDef(list, if starter then 0 else share, rng)
		local entry = {
			id = id,
			kind = kind,
			def = def,
			pos = pos,
			share = share,
			radius = if starter then rng:NextNumber(3, 5) elseif kind == "creature" then rng:NextNumber(4, 10) else 0,
			hits = 0,
			needed = if kind == "creature" then Formulas.tapsNeeded(def, harpoonLevel) else 1,
		}
		spawns[id] = entry
		table.insert(forClient, {
			id = id,
			kind = kind,
			def = def.id,
			pos = pos,
			radius = entry.radius,
			needed = entry.needed,
		})
	end
	for _ = 1, Config.TREASURES_PER_DIVE do
		add("treasure")
	end
	for i = 1, Config.CREATURES_PER_DIVE do
		add("creature", i <= starters)
	end
	return spawns, forClient
end

----------------------------------------------------------------------------
-- Starting and ending a dive
----------------------------------------------------------------------------
local function startDive(player: Player, data, world)
	local place = worldPlaces[world.id]
	local maxAir = Formulas.airSeconds(data.tank)
	local diver = root(player)
	local starters = if (data.stats.dives or 0) < Config.FIRST_DIVES then Config.FIRST_DIVE_STARTERS else Config.STARTER_CREATURES
	local spawns, forClient = makeSpawns(world, place, data.harpoon, Formulas.depthLimit(world, data.lungs), if diver then diver.Position else Vector3.new(place.center.X, 0, 0), starters)
	local dive = {
		id = HttpService:GenerateGUID(false),
		world = world,
		started = os.clock(),
		air = maxAir,
		maxAir = maxAir,
		depthLimit = Formulas.depthLimit(world, data.lungs),
		deepest = 0,
		spawns = spawns,
		bag = { cash = 0, treasures = {}, creatures = {} },
		gasping = false,
		gaspEnds = 0,
		lastAirSent = 0,
	}
	dives[player] = dive
	data.world = world.id
	local hum = humanoid(player)
	if hum then
		hum.WalkSpeed = Formulas.swimSpeed(data.flippers)
	end
	player:SetAttribute("Diving", true)
	remotes.DiveStarted:FireClient(player, {
		diveId = dive.id,
		world = world.id,
		spawns = forClient,
		air = maxAir,
		maxAir = maxAir,
		depthLimit = dive.depthLimit,
		harpoonRange = Formulas.harpoon(data.harpoon).range,
		grabRange = Config.GRAB_RANGE,
		swimSpeed = Formulas.swimSpeed(data.flippers),
		refillForSale = Config.Products.AirRefill.id ~= 0,
	})
end

-- Drops `share` of the bag's items at random. Returns how many were lost.
local function dropLoot(bag, share: number): number
	local items = {}
	for i in bag.treasures do
		table.insert(items, { kind = "treasures", index = i })
	end
	for i in bag.creatures do
		table.insert(items, { kind = "creatures", index = i })
	end
	local lose = math.ceil(#items * share)
	if lose <= 0 then
		return 0
	end
	local rng = Random.new()
	for i = #items, 2, -1 do
		local j = rng:NextInteger(1, i)
		items[i], items[j] = items[j], items[i]
	end
	local drop = { treasures = {}, creatures = {} }
	for i = 1, lose do
		drop[items[i].kind][items[i].index] = true
	end
	for _, kind in { "treasures", "creatures" } do
		local kept = {}
		for i, item in bag[kind] do
			if not drop[kind][i] then
				table.insert(kept, item)
			end
		end
		bag[kind] = kept
	end
	bag.cash = 0
	for _, t in bag.treasures do
		bag.cash += t.value
	end
	return lose
end

local function endDive(player: Player, reason: string)
	local dive = dives[player]
	dives[player] = nil
	player:SetAttribute("Diving", false)
	local data = DataService.get(player)
	local hum = humanoid(player)
	if hum then
		hum.WalkSpeed = Config.WALK_SPEED
	end
	if not dive or not data then
		return
	end
	local lost = 0
	if reason == "blackout" then
		lost = dropLoot(dive.bag, Config.BLACKOUT_LOSS)
		data.stats.blackouts += 1
		local place = worldPlaces[dive.world.id]
		local character = player.Character
		if character and place then
			character:PivotTo(place.arrive)
		end
	end
	-- bank what's left
	data.cash += dive.bag.cash
	data.stats.dives += 1
	data.stats.treasures += #dive.bag.treasures
	local meters = Formulas.meters(dive.world, dive.deepest)
	local newRecord = meters > (data.stats.deepest or 0)
	if newRecord then
		data.stats.deepest = meters
	end
	-- creatures go in your net: carry them to your aquarium to make them earn
	local results = {}
	for _, entry in dive.bag.creatures do
		table.insert(data.carry, entry)
		table.insert(results, { id = entry.id, rarity = entry.rarity, size = entry.size, mutation = entry.mutation, income = entry.income, placed = "carried" })
	end
	PlayerState.sync(player)
	AquariumService.showCarry(player)
	remotes.DiveEnded:FireClient(player, {
		reason = reason,
		cash = dive.bag.cash,
		treasures = #dive.bag.treasures,
		creatures = results,
		lost = lost,
		meters = meters,
		record = newRecord,
	})
end

-- Air Refill (Robux) or a stored refill: fills your air back up mid-dive.
function DiveService.refill(player: Player): boolean
	local dive = dives[player]
	if not dive then
		return false
	end
	dive.air = dive.maxAir
	dive.gasping = false
	remotes.DiveAir:FireClient(player, dive.air, dive.maxAir, false)
	return true
end

local function outOfAir(player: Player, dive, data)
	if data.refills and data.refills > 0 then
		data.refills -= 1
		DiveService.refill(player)
		remotes.Notify:FireClient(player, "Used a saved Air Refill!", Color3.fromRGB(120, 220, 255))
		return
	end
	if Config.Products.AirRefill.id ~= 0 then
		dive.gasping = true
		dive.gaspEnds = os.clock() + Config.REFILL_OFFER_SECONDS
		remotes.OutOfAir:FireClient(player, Config.REFILL_OFFER_SECONDS)
	else
		endDive(player, "blackout")
	end
end

----------------------------------------------------------------------------
-- Every tick: start dives, drain air, notice surfacing
----------------------------------------------------------------------------
local function tick(dt: number)
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local r = root(player)
		local dive = dives[player]
		if not data then
			continue
		end
		if not r then
			if dive then
				endDive(player, "blackout")
			end
			continue
		end
		local pos = r.Position
		local depth = Config.WATER_LEVEL - pos.Y
		if not dive then
			local world = DiveService.worldAt(pos)
			if world and depth >= Config.DIVE_START_DEPTH then
				if Worlds.canEnter(world, data.rebirths, data.lungs, data.highestLungs) then
					startDive(player, data, world)
				else
					remotes.Notify:FireClient(player, ("%s needs %d rebirths and %s Lungs!"):format(world.name, world.rebirths, Format.number(world.lungs)), Color3.fromRGB(255, 120, 120))
					local character = player.Character
					if character and DiveService.hubSpawn then
						character:PivotTo(DiveService.hubSpawn)
					end
				end
			end
			continue
		end

		-- diving
		local world = dive.world
		dive.deepest = math.max(dive.deepest, math.min(depth, dive.depthLimit + 2))
		if depth <= Config.SURFACE_DEPTH and os.clock() - dive.started > 1 then
			endDive(player, "surfaced")
			continue
		end
		if DiveService.worldAt(pos) ~= world and depth > Config.SURFACE_DEPTH then
			endDive(player, "blackout") -- somehow left the water mid-dive
			continue
		end
		if dive.gasping then
			if os.clock() >= dive.gaspEnds then
				endDive(player, "blackout")
			end
			continue
		end
		dive.air -= dt * Formulas.airDrain(depth / world.depth)
		if os.clock() - dive.lastAirSent > 0.5 then
			dive.lastAirSent = os.clock()
			remotes.DiveAir:FireClient(player, math.max(dive.air, 0), dive.maxAir, false)
		end
		if dive.air <= 0 then
			dive.air = 0
			outOfAir(player, dive, data)
		end
	end
end

----------------------------------------------------------------------------
-- Grabbing treasure and harpooning creatures
----------------------------------------------------------------------------
local function rateOk(player: Player): boolean
	local now = os.clock()
	local w = grabWindow[player]
	if not w or now - w.start >= 1 then
		w = { start = now, count = 0 }
		grabWindow[player] = w
	end
	w.count += 1
	return w.count <= 10
end

local function checkPage(player: Player, data, worldId: string)
	if data.pages[worldId] then
		return
	end
	local world = Worlds.get(worldId)
	for _, creature in world.creatures do
		if not data.discovered[creature.id] then
			return
		end
	end
	data.pages[worldId] = true
	remotes.Notify:FireClient(player, ("%s PAGE COMPLETE! +%d%% cash forever!"):format(world.name:upper(), Config.PAGE_BONUS * 100), Color3.fromRGB(255, 215, 80))
end

local function onGrab(player: Player, lootId)
	if typeof(lootId) ~= "string" or not rateOk(player) then
		return
	end
	local dive = dives[player]
	local data = DataService.get(player)
	local r = root(player)
	if not dive or not data or not r or dive.gasping then
		return
	end
	local spawn = dive.spawns[lootId]
	if not spawn or spawn.taken then
		return
	end
	local range = if spawn.kind == "treasure" then Config.GRAB_RANGE else Formulas.harpoon(data.harpoon).range
	local distance = (r.Position - spawn.pos).Magnitude - spawn.radius
	if distance > range + 8 then
		remotes.GrabResult:FireClient(player, { id = lootId, tooFar = true })
		return
	end
	local world = dive.world
	local luck = PlayerState.luck(player, data)

	if spawn.kind == "treasure" then
		spawn.taken = true
		local roll = Rolls.roll(luck, nil, false)
		local value = math.floor(Formulas.treasureValue(spawn.def, world, roll.rarity, spawn.share) * PlayerState.cashMult(data))
		table.insert(dive.bag.treasures, { id = spawn.def.id, value = value, rarity = roll.rarity })
		dive.bag.cash += value
		remotes.GrabResult:FireClient(player, {
			id = lootId,
			kind = "treasure",
			done = true,
			name = spawn.def.name,
			rarity = roll.rarity,
			value = value,
			bagCash = dive.bag.cash,
			bagCreatures = #dive.bag.creatures,
		})
		return
	end

	-- creature: is there room in the net?
	if #data.carry + #dive.bag.creatures >= PlayerState.carryLimit(data) then
		remotes.GrabResult:FireClient(player, { id = lootId, kind = "creature", done = false, hits = spawn.hits, needed = spawn.needed })
		if (netFullNotice[player] or 0) < os.clock() then
			netFullNotice[player] = os.clock() + 4
			remotes.Notify:FireClient(player, "Your net is FULL! Carry your creatures to your aquarium.", Color3.fromRGB(255, 200, 120))
		end
		return
	end
	-- one harpoon hit
	spawn.hits += 1
	if spawn.hits == 1 and spawn.needed >= Config.HARPOON_TIP_TAPS and not dive.harpoonTip and data.harpoon < #Gear.Harpoons then
		dive.harpoonTip = true
		remotes.Notify:FireClient(player, "Tough one! A better HARPOON from the DIVE SHOP catches it in fewer taps.", Color3.fromRGB(160, 230, 255))
	end
	if spawn.hits < spawn.needed then
		remotes.GrabResult:FireClient(player, { id = lootId, kind = "creature", done = false, hits = spawn.hits, needed = spawn.needed })
		return
	end
	spawn.taken = true
	local roll = Rolls.roll(luck)
	local def = spawn.def
	local entry = {
		id = def.id,
		rarity = roll.rarity,
		size = roll.size,
		mutation = roll.mutation,
		income = Formulas.creatureIncome(def, world, roll, spawn.share),
	}
	table.insert(dive.bag.creatures, entry)
	data.stats.caught += 1
	local isNew = not data.discovered[def.id]
	data.discovered[def.id] = true
	if roll.mutation then
		data.mutations[def.id] = data.mutations[def.id] or {}
		data.mutations[def.id][roll.mutation] = true
	end
	checkPage(player, data, world.id)
	remotes.GrabResult:FireClient(player, {
		id = lootId,
		kind = "creature",
		done = true,
		name = def.name,
		def = def.id,
		rarity = roll.rarity,
		size = roll.size,
		mutation = roll.mutation,
		oneIn = roll.oneIn,
		income = PlayerState.creatureIncome(data, entry),
		isNew = isNew,
		bagCash = dive.bag.cash,
		bagCreatures = #dive.bag.creatures,
	})
	PlayerState.sync(player)
	-- tell the whole server about the really lucky ones
	if Rolls.rarityIndex(roll.rarity) >= Rolls.rarityIndex(Config.ANNOUNCE_RARITY) or roll.mutation then
		remotes.Announce:FireAllClients({
			text = ("%s caught a %s! [1 in %s]"):format(player.DisplayName, Rolls.title(def.name, roll.rarity, roll.size, roll.mutation), Format.number(roll.oneIn)),
			rarity = roll.rarity,
			mutation = roll.mutation,
		})
	end
	PlayerState.sync(player)
end

----------------------------------------------------------------------------
-- Gear you can see: an air tank on your back and a harpoon in your hand
----------------------------------------------------------------------------
local function weld(model: Model, to: BasePart, offset: CFrame)
	model:PivotTo(to.CFrame * offset)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = to
			w.Part1 = d
			w.Parent = d
		end
	end
end

function DiveService.equip(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	if not data or not character then
		return
	end
	for _, name in { "GearTank", "GearHarpoon" } do
		local old = character:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if torso and torso:IsA("BasePart") and data.tank >= 2 then
		local tank = ModelLib.template("ScubaTank")
		if tank then
			ModelLib.fit(tank, 2.5)
		else
			local m = Instance.new("Model")
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(2.4, 1, 1)
			p.Color = Color3.fromRGB(255, 200, 40)
			p.Material = Enum.Material.Metal
			p.Parent = m
			m.PrimaryPart = p
			tank = m
		end
		local t = tank :: Model
		t.Name = "GearTank"
		weld(t, torso, CFrame.new(0, 0, 0.9) * CFrame.Angles(0, 0, math.pi / 2))
		t.Parent = character
	end
	if hand and hand:IsA("BasePart") then
		local harpoon = ModelLib.template("Harpoon")
		if harpoon then
			ModelLib.fit(harpoon, 4)
		else
			local m = Instance.new("Model")
			local shaft = Instance.new("Part")
			shaft.Size = Vector3.new(0.25, 0.25, 4)
			shaft.Color = Color3.fromRGB(120, 90, 60)
			shaft.Parent = m
			local tip = Instance.new("WedgePart")
			tip.Size = Vector3.new(0.3, 0.5, 0.7)
			tip.CFrame = shaft.CFrame * CFrame.new(0, 0, -2.3) * CFrame.Angles(math.pi / 2, 0, 0)
			tip.Color = Color3.fromRGB(200, 200, 210)
			tip.Material = Enum.Material.Metal
			tip.Parent = m
			m.PrimaryPart = shaft
			harpoon = m
		end
		local h = harpoon :: Model
		h.Name = "GearHarpoon"
		weld(h, hand, CFrame.new(0, -0.3, -1))
		h.Parent = character
	end
end

function DiveService.removePlayer(player: Player)
	if dives[player] then
		endDive(player, "surfaced") -- leaving mid-dive keeps the loot (it saves right after)
	end
	grabWindow[player] = nil
	netFullNotice[player] = nil
end

function DiveService.init(remoteTable, places, hubSpawn: CFrame)
	remotes = remoteTable
	worldPlaces = places
	DiveService.hubSpawn = hubSpawn
	remotes.Grab.OnServerEvent:Connect(onGrab)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(TICK)
			local now = os.clock()
			local dt = now - last
			last = now
			local ok, err = pcall(tick, dt)
			if not ok then
				warn("[DiveService] " .. tostring(err))
			end
		end
	end)
end

return DiveService
