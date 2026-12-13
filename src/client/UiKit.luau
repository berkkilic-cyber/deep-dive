-- Tiny helpers for building UI from code.

local TweenService = game:GetService("TweenService")

local UiKit = {}

UiKit.FONT = Enum.Font.FredokaOne

function UiKit.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UiKit.corner(radius: number?)
	return UiKit.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UiKit.stroke(thickness: number?, color: Color3?)
	return UiKit.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Color3.new(0, 0, 0),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UiKit.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = UiKit.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
	}
	for key, value in props do
		defaults[key] = value
	end
	local label = UiKit.new("TextLabel", defaults)
	UiKit.new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Parent = label })
	return label
end

-- The rebirth icon: a chunky two-color circular arrow with a dark outline, drawn from
-- little shapes so it needs no image. Set Config.REBIRTH_ICON to an image id to use a picture.
function UiKit.rebirthIcon(props: { [string]: any }): GuiObject
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
	local icon
	if Config.REBIRTH_ICON ~= "" then
		icon = UiKit.new("ImageLabel", { Image = Config.REBIRTH_ICON, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	else
		icon = UiKit.new("Frame", { BackgroundTransparency = 1 })
		UiKit.new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = icon })
		local PINK = Color3.fromRGB(240, 60, 110)
		local WHITE = Color3.fromRGB(235, 250, 255)
		local DARK = Color3.fromRGB(35, 25, 60)
		local z = props.ZIndex or 1
		local function dot(x: number, y: number, size: number, color: Color3, layer: number)
			UiKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(size, size),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z + layer,
				Parent = icon,
			}, { UiKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		local function slab(x: number, y: number, w: number, h: number, angle: number, color: Color3, layer: number)
			UiKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(w, h),
				Rotation = angle,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z + layer,
				Parent = icon,
			}, { UiKit.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }) })
		end
		-- the arc: from the top-right, clockwise almost all the way round
		local RADIUS, THICK, STEPS = 0.3, 0.22, 26
		local startAngle, sweep = -50, 265
		for pass = 1, 2 do
			for i = 0, STEPS do
				local a = math.rad(startAngle + sweep * i / STEPS)
				local x, y = 0.5 + math.cos(a) * RADIUS, 0.5 + math.sin(a) * RADIUS
				if pass == 1 then
					dot(x, y, THICK + 0.1, DARK, 0)
				else
					dot(x, y, THICK, if i < STEPS / 2 then PINK else WHITE, 1)
				end
			end
		end
		-- the arrow head at the end of the arc, pointing along it
		local endAngle = startAngle + sweep
		local a = math.rad(endAngle)
		local tx, ty = -math.sin(a), math.cos(a) -- direction of travel
		local hx, hy = 0.5 + math.cos(a) * RADIUS, 0.5 + math.sin(a) * RADIUS
		for pass = 1, 2 do
			for j = 0, 7 do
				local width = 0.46 - j * 0.055
				local grow = if pass == 1 then 0.1 else 0
				slab(hx + tx * (0.01 + j * 0.036), hy + ty * (0.01 + j * 0.036), width + grow, 0.05 + grow, endAngle, if pass == 1 then DARK else WHITE, pass - 1)
			end
		end
	end
	for key, value in props do
		if key ~= "ZIndex" or icon:IsA("ImageLabel") then
			icon[key] = value
		end
	end
	return icon
end

-- A HUD button in the usual simulator style: a big icon with its name underneath.
-- `icon` is an emoji, or "rebirth" for the drawn rebirth arrow.
function UiKit.iconButton(props: { [string]: any }, icon: string): TextButton
	local defaults = {
		Size = UDim2.fromOffset(84, 84),
		BackgroundTransparency = 1,
		Font = UiKit.FONT,
		TextSize = 16,
		TextColor3 = Color3.new(1, 1, 1),
		TextYAlignment = Enum.TextYAlignment.Bottom,
		AutoButtonColor = false,
	}
	for key, value in props do
		defaults[key] = value
	end
	local button = UiKit.new("TextButton", defaults)
	UiKit.new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(20, 15, 40), Parent = button })
	if icon == "rebirth" then
		UiKit.rebirthIcon({ Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(62, 62), Parent = button })
	else
		UiKit.new("TextLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 2),
			Size = UDim2.fromOffset(58, 58),
			BackgroundTransparency = 1,
			Font = UiKit.FONT,
			TextScaled = true,
			Text = icon,
			Parent = button,
		})
	end
	UiKit.bouncy(button)
	return button
end

function UiKit.button(props: { [string]: any }): TextButton
	local defaults = {
		Font = UiKit.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(60, 180, 75),
		AutoButtonColor = true,
	}
	for key, value in props do
		defaults[key] = value
	end
	local button = UiKit.new("TextButton", defaults)
	UiKit.corner(12).Parent = button
	UiKit.stroke(3).Parent = button
	UiKit.gloss(button)
	UiKit.bouncy(button)
	return button
end

-- A soft top-to-bottom shine, so flat colors look like chunky candy buttons.
function UiKit.gloss(gui: GuiObject)
	UiKit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.new(0.92, 0.92, 0.92)),
			ColorSequenceKeypoint.new(1, Color3.new(0.68, 0.68, 0.68)),
		}),
		Parent = gui,
	})
end

-- Buttons grow a little when hovered, squish when pressed and spring back when released.
function UiKit.bouncy(button: GuiButton)
	local scale = UiKit.new("UIScale", { Scale = 1, Parent = button })
	local function to(value: number, style: Enum.EasingStyle?, time: number?)
		TweenService:Create(scale, TweenInfo.new(time or 0.12, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.07)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.88, nil, 0.06)
	end)
	button.MouseButton1Up:Connect(function()
		to(1, Enum.EasingStyle.Elastic, 0.45)
	end)
	button.Activated:Connect(function()
		to(1, Enum.EasingStyle.Elastic, 0.45)
	end)
end

-- A popup panel with a title and a close button. Only one panel is open at a time.
-- Returns { frame, body, show(), hide(), toggle(), opened (event) }.
local openPanel = nil
function UiKit.panel(screen: ScreenGui, title: string, size: Vector2, strokeColor: Color3?)
	local theme = strokeColor or Color3.fromRGB(80, 200, 255)
	local frame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Color3.fromRGB(22, 32, 60),
		Visible = false,
		ZIndex = 30,
		Parent = screen,
	}, { UiKit.corner(18), UiKit.stroke(5, Color3.fromRGB(15, 10, 30)) })
	-- shrink to fit small (phone) screens; also used for the bounce in / out
	local scale = UiKit.new("UIScale", { Scale = 1, Parent = frame })
	local fitScale = 1
	local function refit()
		local view = screen.AbsoluteSize
		if view.X > 0 and view.Y > 0 then
			fitScale = math.min(1, (view.X - 20) / size.X, (view.Y - 20) / size.Y)
			scale.Scale = fitScale
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	-- bright title bar in the panel's own color
	local bar = UiKit.new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = theme, ZIndex = 30, Parent = frame }, { UiKit.corner(18) })
	UiKit.gloss(bar)
	local barFoot = UiKit.new("Frame", { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = theme, BorderSizePixel = 0, ZIndex = 30, Parent = frame })
	UiKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(0.82, 0.82, 0.82), Color3.new(0.68, 0.68, 0.68)), Parent = barFoot })
	UiKit.new("Frame", { Position = UDim2.new(0, 0, 0, 54), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(15, 10, 30), BorderSizePixel = 0, ZIndex = 30, Parent = frame })
	UiKit.label({ Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -84, 0, 42), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Parent = frame })
	local close = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 7),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(235, 50, 70),
		ZIndex = 32,
		Parent = frame,
	})
	local body = UiKit.new("Frame", { Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 1, -76), BackgroundTransparency = 1, ZIndex = 31, Parent = frame })
	local opened = Instance.new("BindableEvent")
	local panel = { frame = frame, body = body, opened = opened.Event }
	local token = 0
	function panel.show()
		if openPanel and openPanel ~= panel then
			openPanel.hide()
		end
		openPanel = panel
		token += 1
		frame.Visible = true
		refit()
		-- bounce in: pops up small, overshoots a little, settles
		scale.Scale = fitScale * 0.4
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitScale }):Play()
		opened:Fire()
	end
	function panel.hide()
		if openPanel == panel then
			openPanel = nil
		end
		if not frame.Visible then
			return
		end
		-- bounce out: swells a touch, then shrinks away
		token += 1
		local mine = token
		local out = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = fitScale * 0.4 })
		out.Completed:Once(function()
			if token == mine then
				frame.Visible = false
				scale.Scale = fitScale
			end
		end)
		out:Play()
	end
	function panel.toggle()
		if frame.Visible and openPanel == panel then
			panel.hide()
		else
			panel.show()
		end
	end
	close.Activated:Connect(panel.hide)
	return panel
end

-- A vertical scrolling list inside a parent.
function UiKit.scroll(parent: GuiObject, padding: number?): ScrollingFrame
	local list = UiKit.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 31,
		Parent = parent,
	})
	UiKit.new("UIListLayout", { Padding = UDim.new(0, padding or 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	return list
end

function UiKit.clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A row in a list: dark box with a picture tile, a title, a subtitle and a button on the right.
-- icon: an emoji drawn big on a colored tile (iconColor), so every item has a picture.
function UiKit.row(parent: Instance, order: number, title: string, subtitle: string, buttonText: string, color: Color3?, icon: string?, iconColor: Color3?)
	local frame = UiKit.new("Frame", {
		Size = UDim2.new(1, -12, 0, 76),
		BackgroundColor3 = Color3.fromRGB(40, 60, 95),
		LayoutOrder = order,
		ZIndex = 32,
		Parent = parent,
	}, { UiKit.corner(10), UiKit.stroke(2) })
	local left = 12
	if icon and icon ~= "" then
		left = 82
		local tile = UiKit.new("Frame", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(60, 60),
			BackgroundColor3 = iconColor or Color3.fromRGB(70, 120, 200),
			ZIndex = 33,
			Parent = frame,
		}, { UiKit.corner(12), UiKit.stroke(3, Color3.fromRGB(15, 10, 30)) })
		UiKit.gloss(tile)
		UiKit.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(46, 46),
			BackgroundTransparency = 1,
			Font = UiKit.FONT,
			TextScaled = true,
			Text = icon,
			ZIndex = 34,
			Parent = tile,
		})
	end
	local titleLabel = UiKit.label({ Position = UDim2.fromOffset(left, 8), Size = UDim2.new(1, -(left + 150), 0, 32), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, Parent = frame })
	local subLabel = UiKit.label({ Position = UDim2.fromOffset(left, 42), Size = UDim2.new(1, -(left + 150), 0, 24), Text = subtitle, TextColor3 = Color3.fromRGB(190, 220, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, Parent = frame })
	local button = UiKit.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(130, 52),
		Text = buttonText,
		BackgroundColor3 = color or Color3.fromRGB(60, 180, 75),
		ZIndex = 33,
		Parent = frame,
	})
	return { frame = frame, title = titleLabel, subtitle = subLabel, button = button }
end

-- Tier colors for picture tiles: grey, green, blue, purple, gold, red (better = fancier).
UiKit.TIER_COLORS = {
	Color3.fromRGB(120, 125, 140),
	Color3.fromRGB(70, 190, 100),
	Color3.fromRGB(60, 150, 255),
	Color3.fromRGB(170, 90, 255),
	Color3.fromRGB(255, 190, 40),
	Color3.fromRGB(255, 80, 90),
}

-- Room around the words on a tab, so neighbours never touch.
function UiKit.tabPadding(button: GuiObject)
	UiKit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), Parent = button })
end

return UiKit.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UiKit.stroke(thickness: number?, color: Color3?)
	return UiKit.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Color3.new(0, 0, 0),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UiKit.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = UiKit.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
	}
	for key, value in props do
		defaults[key] = value
	end
	local label = UiKit.new("TextLabel", defaults)
	UiKit.new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Parent = label })
	return label
end

-- The rebirth icon: a chunky two-color circular arrow with a dark outline, drawn from
-- little shapes so it needs no image. Set Config.REBIRTH_ICON to an image id to use a picture.
function UiKit.rebirthIcon(props: { [string]: any }): GuiObject
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
	local icon
	if Config.REBIRTH_ICON ~= "" then
		icon = UiKit.new("ImageLabel", { Image = Config.REBIRTH_ICON, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	else
		icon = UiKit.new("Frame", { BackgroundTransparency = 1 })
		UiKit.new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = icon })
		local PINK = Color3.fromRGB(240, 60, 110)
		local WHITE = Color3.fromRGB(235, 250, 255)
		local DARK = Color3.fromRGB(35, 25, 60)
		local z = props.ZIndex or 1
		local function dot(x: number, y: number, size: number, color: Color3, layer: number)
			UiKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(size, size),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z + layer,
				Parent = icon,
			}, { UiKit.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		local function slab(x: number, y: number, w: number, h: number, angle: number, color: Color3, layer: number)
			UiKit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(w, h),
				Rotation = angle,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = z + layer,
				Parent = icon,
			}, { UiKit.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }) })
		end
		-- the arc: from the top-right, clockwise almost all the way round
		local RADIUS, THICK, STEPS = 0.3, 0.22, 26
		local startAngle, sweep = -50, 265
		for pass = 1, 2 do
			for i = 0, STEPS do
				local a = math.rad(startAngle + sweep * i / STEPS)
				local x, y = 0.5 + math.cos(a) * RADIUS, 0.5 + math.sin(a) * RADIUS
				if pass == 1 then
					dot(x, y, THICK + 0.1, DARK, 0)
				else
					dot(x, y, THICK, if i < STEPS / 2 then PINK else WHITE, 1)
				end
			end
		end
		-- the arrow head at the end of the arc, pointing along it
		local endAngle = startAngle + sweep
		local a = math.rad(endAngle)
		local tx, ty = -math.sin(a), math.cos(a) -- direction of travel
		local hx, hy = 0.5 + math.cos(a) * RADIUS, 0.5 + math.sin(a) * RADIUS
		for pass = 1, 2 do
			for j = 0, 7 do
				local width = 0.46 - j * 0.055
				local grow = if pass == 1 then 0.1 else 0
				slab(hx + tx * (0.01 + j * 0.036), hy + ty * (0.01 + j * 0.036), width + grow, 0.05 + grow, endAngle, if pass == 1 then DARK else WHITE, pass - 1)
			end
		end
	end
	for key, value in props do
		if key ~= "ZIndex" or icon:IsA("ImageLabel") then
			icon[key] = value
		end
	end
	return icon
end

-- A HUD button in the usual simulator style: a big icon with its name underneath.
-- `icon` is an emoji, or "rebirth" for the drawn rebirth arrow.
function UiKit.iconButton(props: { [string]: any }, icon: string): TextButton
	local defaults = {
		Size = UDim2.fromOffset(84, 84),
		BackgroundTransparency = 1,
		Font = UiKit.FONT,
		TextSize = 16,
		TextColor3 = Color3.new(1, 1, 1),
		TextYAlignment = Enum.TextYAlignment.Bottom,
		AutoButtonColor = false,
	}
	for key, value in props do
		defaults[key] = value
	end
	local button = UiKit.new("TextButton", defaults)
	UiKit.new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(20, 15, 40), Parent = button })
	if icon == "rebirth" then
		UiKit.rebirthIcon({ Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(62, 62), Parent = button })
	else
		UiKit.new("TextLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 2),
			Size = UDim2.fromOffset(58, 58),
			BackgroundTransparency = 1,
			Font = UiKit.FONT,
			TextScaled = true,
			Text = icon,
			Parent = button,
		})
	end
	UiKit.bouncy(button)
	return button
end

function UiKit.button(props: { [string]: any }): TextButton
	local defaults = {
		Font = UiKit.FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.fromRGB(60, 180, 75),
		AutoButtonColor = true,
	}
	for key, value in props do
		defaults[key] = value
	end
	local button = UiKit.new("TextButton", defaults)
	UiKit.corner(12).Parent = button
	UiKit.stroke(3).Parent = button
	UiKit.gloss(button)
	UiKit.bouncy(button)
	return button
end

-- A soft top-to-bottom shine, so flat colors look like chunky candy buttons.
function UiKit.gloss(gui: GuiObject)
	UiKit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.new(0.92, 0.92, 0.92)),
			ColorSequenceKeypoint.new(1, Color3.new(0.68, 0.68, 0.68)),
		}),
		Parent = gui,
	})
end

-- Buttons grow a little when hovered, squish when pressed and spring back when released.
function UiKit.bouncy(button: GuiButton)
	local scale = UiKit.new("UIScale", { Scale = 1, Parent = button })
	local function to(value: number, style: Enum.EasingStyle?, time: number?)
		TweenService:Create(scale, TweenInfo.new(time or 0.12, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.07)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.88, nil, 0.06)
	end)
	button.MouseButton1Up:Connect(function()
		to(1, Enum.EasingStyle.Elastic, 0.45)
	end)
	button.Activated:Connect(function()
		to(1, Enum.EasingStyle.Elastic, 0.45)
	end)
end

-- A popup panel with a title and a close button. Only one panel is open at a time.
-- Returns { frame, body, show(), hide(), toggle(), opened (event) }.
local openPanel = nil
function UiKit.panel(screen: ScreenGui, title: string, size: Vector2, strokeColor: Color3?)
	local theme = strokeColor or Color3.fromRGB(80, 200, 255)
	local frame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Color3.fromRGB(22, 32, 60),
		Visible = false,
		ZIndex = 30,
		Parent = screen,
	}, { UiKit.corner(18), UiKit.stroke(5, Color3.fromRGB(15, 10, 30)) })
	-- shrink to fit small (phone) screens; also used for the bounce in / out
	local scale = UiKit.new("UIScale", { Scale = 1, Parent = frame })
	local fitScale = 1
	local function refit()
		local view = screen.AbsoluteSize
		if view.X > 0 and view.Y > 0 then
			fitScale = math.min(1, (view.X - 20) / size.X, (view.Y - 20) / size.Y)
			scale.Scale = fitScale
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	-- bright title bar in the panel's own color
	local bar = UiKit.new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = theme, ZIndex = 30, Parent = frame }, { UiKit.corner(18) })
	UiKit.gloss(bar)
	local barFoot = UiKit.new("Frame", { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = theme, BorderSizePixel = 0, ZIndex = 30, Parent = frame })
	UiKit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(0.82, 0.82, 0.82), Color3.new(0.68, 0.68, 0.68)), Parent = barFoot })
	UiKit.new("Frame", { Position = UDim2.new(0, 0, 0, 54), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(15, 10, 30), BorderSizePixel = 0, ZIndex = 30, Parent = frame })
	UiKit.label({ Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -84, 0, 42), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Parent = frame })
	local close = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 7),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(235, 50, 70),
		ZIndex = 32,
		Parent = frame,
	})
	local body = UiKit.new("Frame", { Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 1, -76), BackgroundTransparency = 1, ZIndex = 31, Parent = frame })
	local opened = Instance.new("BindableEvent")
	local panel = { frame = frame, body = body, opened = opened.Event }
	local token = 0
	function panel.show()
		if openPanel and openPanel ~= panel then
			openPanel.hide()
		end
		openPanel = panel
		token += 1
		frame.Visible = true
		refit()
		-- bounce in: pops up small, overshoots a little, settles
		scale.Scale = fitScale * 0.4
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitScale }):Play()
		opened:Fire()
	end
	function panel.hide()
		if openPanel == panel then
			openPanel = nil
		end
		if not frame.Visible then
			return
		end
		-- bounce out: swells a touch, then shrinks away
		token += 1
		local mine = token
		local out = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = fitScale * 0.4 })
		out.Completed:Once(function()
			if token == mine then
				frame.Visible = false
				scale.Scale = fitScale
			end
		end)
		out:Play()
	end
	function panel.toggle()
		if frame.Visible and openPanel == panel then
			panel.hide()
		else
			panel.show()
		end
	end
	close.Activated:Connect(panel.hide)
	return panel
end

-- A vertical scrolling list inside a parent.
function UiKit.scroll(parent: GuiObject, padding: number?): ScrollingFrame
	local list = UiKit.new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 31,
		Parent = parent,
	})
	UiKit.new("UIListLayout", { Padding = UDim.new(0, padding or 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	return list
end

function UiKit.clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A row in a list: dark box with a title, a subtitle and a button on the right.
function UiKit.row(parent: Instance, order: number, title: string, subtitle: string, buttonText: string, color: Color3?)
	local frame = UiKit.new("Frame", {
		Size = UDim2.new(1, -12, 0, 72),
		BackgroundColor3 = Color3.fromRGB(40, 60, 95),
		LayoutOrder = order,
		ZIndex = 32,
		Parent = parent,
	}, { UiKit.corner(10), UiKit.stroke(2) })
	local titleLabel = UiKit.label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -160, 0, 32), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, Parent = frame })
	local subLabel = UiKit.label({ Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -160, 0, 24), Text = subtitle, TextColor3 = Color3.fromRGB(190, 220, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, Parent = frame })
	local button = UiKit.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(130, 52),
		Text = buttonText,
		BackgroundColor3 = color or Color3.fromRGB(60, 180, 75),
		ZIndex = 33,
		Parent = frame,
	})
	return { frame = frame, title = titleLabel, subtitle = subLabel, button = button }
end

return UiKit
