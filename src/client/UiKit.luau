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

-- The rebirth icon (circular arrows): your image if Config.REBIRTH_ICON is set, else the 🔄 emoji.
function UiKit.rebirthIcon(props: { [string]: any }): GuiObject
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
	local icon
	if Config.REBIRTH_ICON ~= "" then
		icon = UiKit.new("ImageLabel", { Image = Config.REBIRTH_ICON, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	else
		icon = UiKit.new("TextLabel", { Text = "🔄", TextScaled = true, BackgroundTransparency = 1, Font = UiKit.FONT })
	end
	for key, value in props do
		icon[key] = value
	end
	return icon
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
	UiKit.bouncy(button)
	return button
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
	local frame = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Color3.fromRGB(25, 40, 70),
		Visible = false,
		ZIndex = 30,
		Parent = screen,
	}, { UiKit.corner(18), UiKit.stroke(5, strokeColor or Color3.fromRGB(80, 200, 255)) })
	-- shrink to fit small (phone) screens; also used for the pop-in animation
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
	UiKit.label({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -80, 0, 44), Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 230, 90), ZIndex = 31, Parent = frame })
	local close = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(42, 42),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(220, 60, 60),
		ZIndex = 32,
		Parent = frame,
	})
	local body = UiKit.new("Frame", { Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 1, -72), BackgroundTransparency = 1, ZIndex = 31, Parent = frame })
	local opened = Instance.new("BindableEvent")
	local panel = { frame = frame, body = body, opened = opened.Event }
	function panel.show()
		if openPanel and openPanel ~= panel then
			openPanel.hide()
		end
		openPanel = panel
		frame.Visible = true
		refit()
		scale.Scale = fitScale * 0.3
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitScale }):Play()
		opened:Fire()
	end
	function panel.hide()
		frame.Visible = false
		if openPanel == panel then
			openPanel = nil
		end
	end
	function panel.toggle()
		if frame.Visible then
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
