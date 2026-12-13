-- SETTINGS: switch sounds, camera shake and screen flashes on or off.
-- (Flashes off is kinder to players sensitive to bright flashing.)

local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Settings = {}

local OPTIONS = {
	{ key = "sound", text = "Sounds" },
	{ key = "shake", text = "Camera shake" },
	{ key = "flashes", text = "Screen flashes" },
}

function Settings.init(hud, button: TextButton)
	local panel = UiKit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(340, 80 + #OPTIONS * 60),
		BackgroundColor3 = Color3.fromRGB(40, 40, 55),
		Visible = false,
		ZIndex = 30,
		Parent = hud.screen,
	}, { UiKit.corner(16), UiKit.stroke(4) })
	local scale = UiKit.new("UIScale", { Scale = 1, Parent = panel })
	UiKit.label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -70, 0, 40), Text = "SETTINGS", ZIndex = 31, Parent = panel })
	local close = UiKit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(220, 60, 60),
		ZIndex = 31,
		Parent = panel,
	})
	for i, option in OPTIONS do
		local y = 60 + (i - 1) * 60
		UiKit.label({ Position = UDim2.fromOffset(16, y + 8), Size = UDim2.new(1, -150, 0, 34), Text = option.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31, Parent = panel })
		local toggle = UiKit.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, y),
			Size = UDim2.fromOffset(100, 48),
			ZIndex = 31,
			Parent = panel,
		})
		local function refresh()
			local on = Juice.settings[option.key]
			toggle.Text = if on then "ON" else "OFF"
			toggle.BackgroundColor3 = if on then Color3.fromRGB(60, 180, 75) else Color3.fromRGB(200, 60, 60)
		end
		toggle.Activated:Connect(function()
			Juice.settings[option.key] = not Juice.settings[option.key]
			refresh()
		end)
		refresh()
	end
	button.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			scale.Scale = 0.3
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)
end

return Settings
