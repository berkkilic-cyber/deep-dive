-- Loads the real 3D models listed in Shared/Assets.luau (Creator Store asset IDs) and any
-- models dropped into ServerStorage > Models, cleans them up and puts them in
-- ReplicatedStorage > Assets, where ModelLib finds them. Anything missing uses a placeholder.
--
-- Safety: every Script, LocalScript and ModuleScript inside a loaded model is deleted,
-- because free models sometimes hide harmful scripts.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assets = require(ReplicatedStorage.Shared.Assets)

local AssetLoader = {}

local SCRIPT_CLASSES = { "Script", "LocalScript", "ModuleScript" }

local function clean(model: Model, name: string)
	local removed = 0
	for _, d in model:GetDescendants() do
		for _, className in SCRIPT_CLASSES do
			if d:IsA(className) then
				removed += 1
				d:Destroy()
				break
			end
		end
	end
	if removed > 0 then
		warn(("[AssetLoader] Deleted %d hidden script(s) from the model for %s. That's normal, but prefer script-free models."):format(removed, name))
	end
	local biggest: BasePart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if not biggest or d.Size.Magnitude > biggest.Size.Magnitude then
				biggest = d
			end
		elseif d:IsA("Humanoid") then
			d:Destroy() -- creature rigs sometimes come with one; we move models ourselves
		end
	end
	if biggest then
		-- an invisible centre part, so the model turns and scales around its middle
		-- (Assets.Turn spins models that face the wrong way)
		local center = model:GetBoundingBox().Position
		local turn = math.rad(Assets.Turn[name] or 0)
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.one
		root.Transparency = 1
		root.Anchored = true
		root.CanCollide = false
		root.CanTouch = false
		root.CanQuery = false
		root.CFrame = CFrame.new(center) * CFrame.Angles(0, turn, 0)
		root.Parent = model
		model.PrimaryPart = root
	end
	model.Name = name
end

local function wrap(instance: Instance, name: string): Model?
	if instance:IsA("Model") then
		return instance
	end
	if instance:IsA("BasePart") then
		local model = Instance.new("Model")
		instance.Parent = model
		model.PrimaryPart = instance
		return model
	end
	return nil
end

local function store(folder: Folder, model: Model, name: string)
	clean(model, name)
	if not model.PrimaryPart then
		warn("[AssetLoader] The model for " .. name .. " has no parts, using the placeholder.")
		model:Destroy()
		return
	end
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	model.Parent = folder
end

function AssetLoader.load()
	local folder = Instance.new("Folder")
	folder.Name = "Assets"
	folder.Parent = ReplicatedStorage

	-- 1) asset IDs from the Creator Store
	local count = 0
	for name, id in Assets.Ids do
		if id ~= 0 then
			local ok, result = pcall(function()
				return InsertService:LoadAsset(id)
			end)
			if ok and result then
				local first = result:GetChildren()[1]
				local model = first and wrap(first, name)
				if model then
					store(folder, model, name)
					count += 1
				end
				result:Destroy()
			else
				warn(("[AssetLoader] Could not load asset %d for %s (did you click Get on it with the game owner's account?): %s"):format(id, name, tostring(result)))
			end
		end
	end

	-- 2) models placed in ServerStorage > Models in Studio (win over asset IDs)
	local manual = ServerStorage:FindFirstChild("Models")
	if manual then
		for _, child in manual:GetChildren() do
			local model = wrap(child:Clone(), child.Name)
			if model then
				store(folder, model, child.Name)
				count += 1
			end
		end
	end
	if count > 0 then
		print(("[AssetLoader] Using %d real model(s); everything else uses placeholders."):format(count))
	end
end

return AssetLoader
