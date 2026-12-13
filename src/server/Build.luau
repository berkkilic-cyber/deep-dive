-- Helpers for making placeholder parts and floating labels from code.
-- Everything in the world is built by scripts so the game runs in an empty place.

local Build = {}

Build.FONT = Enum.Font.FredokaOne

function Build.part(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if key ~= "Parent" then
			(part :: any)[key] = value
		end
	end
	part.Parent = props.Parent
	return part
end

function Build.label(adornee: BasePart, text: string, options: { [string]: any }?): (BillboardGui, TextLabel)
	local opts = options or {}
	local gui = Instance.new("BillboardGui")
	gui.Size = opts.size or UDim2.fromOffset(220, 60)
	gui.StudsOffset = Vector3.new(0, opts.offsetY or 3, 0)
	gui.MaxDistance = opts.maxDistance or 150
	gui.LightInfluence = 0
	gui.Adornee = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Build.FONT
	label.Text = text
	label.TextColor3 = opts.color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Parent = gui

	gui.Parent = adornee
	return gui, label
end

-- A flat sign with big text on one face (front = -Z of the CFrame).
function Build.sign(parent: Instance, text: string, cframe: CFrame, size: Vector2, color: Color3?, textColor: Color3?): Part
	local part = Build.part({
		Name = "Sign",
		Size = Vector3.new(size.X, size.Y, 0.6),
		CFrame = cframe,
		Color = color or Color3.fromRGB(40, 60, 90),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = Build.FONT
	label.Text = text
	label.TextColor3 = textColor or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	gui.Parent = part
	return part
end

-- Places a real model if one was loaded for `name` (see Shared/Assets.luau), else calls fallback().
-- The real model is scaled to `length` and its bottom placed at `cframe`.
function Build.prop(parent: Instance, name: string, cframe: CFrame, length: number?, fallback: () -> Instance?): Instance?
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ModelLib = require(ReplicatedStorage.Shared.ModelLib)
	local Assets = require(ReplicatedStorage.Shared.Assets)
	local model = ModelLib.template(name)
	if model then
		local fitTo = length or Assets.SceneryLength[name]
		if fitTo then
			ModelLib.fit(model, fitTo)
		end
		local size = model:GetExtentsSize()
		model:PivotTo(cframe * CFrame.new(0, size.Y / 2, 0))
		model.Parent = parent
		return model
	end
	return fallback()
end

return Build
