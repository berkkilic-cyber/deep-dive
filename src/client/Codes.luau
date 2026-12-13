-- CODES: type a code (from social media or update notes) for a free reward.
-- The codes themselves live in Shared/Config.luau (Config.Codes).

local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Codes = {}

function Codes.init(hud, remotes: Folder, button: TextButton)
	local redeem = remotes:WaitForChild("RedeemCode") :: RemoteFunction
	local panel = UiKit.panel(hud.screen, "CODES", Vector2.new(420, 260), Color3.fromRGB(255, 180, 60))
	UiKit.label({ Size = UDim2.new(1, 0, 0, 26), Text = "Follow the game for new codes!", TextColor3 = Color3.fromRGB(200, 220, 255), ZIndex = 32, Parent = panel.body })
	local box = UiKit.new("TextBox", {
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = Color3.fromRGB(15, 25, 45),
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "Type a code...",
		PlaceholderColor3 = Color3.fromRGB(130, 140, 160),
		Font = UiKit.FONT,
		TextScaled = true,
		ClearTextOnFocus = false,
		Text = "",
		ZIndex = 32,
		Parent = panel.body,
	}, { UiKit.corner(10), UiKit.stroke(2, Color3.fromRGB(80, 120, 180)) })
	local submit = UiKit.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(200, 56), Text = "REDEEM", ZIndex = 32, Parent = panel.body })
	local function send()
		if box.Text == "" then
			return
		end
		local ok, message = redeem:InvokeServer(box.Text)
		hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 150, 120))
		if ok then
			box.Text = ""
			Juice.bigText(message, Color3.fromRGB(255, 220, 100), { y = 0.3, hold = 1.2 })
			Juice.confetti(50)
			panel.hide()
		end
	end
	submit.Activated:Connect(send)
	box.FocusLost:Connect(function(enter)
		if enter then
			send()
		end
	end)
	button.Activated:Connect(panel.toggle)
end

return Codes
