-- REBIRTH panel: what you lose, what you keep, what you get. Plus a big celebration.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Rebirth = {}

local PINK = Color3.fromRGB(255, 120, 220)

function Rebirth.init(player: Player, hud, remotes: Folder, button: TextButton)
	local rebirth = remotes:WaitForChild("Rebirth") :: RemoteFunction
	local panel = UiKit.panel(hud.screen, "REBIRTH", Vector2.new(520, 430), PINK)
	local text = UiKit.label({ Size = UDim2.new(1, 0, 0, 250), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, TextScaled = false, TextSize = 22, ZIndex = 32, Parent = panel.body })
	UiKit.rebirthIcon({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(84, 84), ZIndex = 33, Parent = panel.body })
	local go = UiKit.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(280, 64), Text = "REBIRTH!", BackgroundColor3 = PINK, ZIndex = 32, Parent = panel.body })
	local progress = UiKit.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -74), Size = UDim2.new(1, 0, 0, 30), TextColor3 = Color3.fromRGB(190, 230, 255), ZIndex = 32, Parent = panel.body })

	local function render()
		local rebirths = player:GetAttribute("Rebirths") or 0
		local lungs = player:GetAttribute("Lungs") or 0
		if rebirths >= Config.MAX_REBIRTHS then
			text.Text = "You reached the <b>MAX REBIRTH</b> (10)!\nTraining x10, no Lung limit, and the Lost City is yours."
			go.Visible = false
			progress.Text = ""
			return
		end
		local limit = Formulas.lungLimit(rebirths)
		local nextInfo = Formulas.rebirthInfo(rebirths + 1)
		local unlock = ""
		for _, world in Worlds.list do
			if world.rebirths == rebirths + 1 then
				unlock = ("\n<font color='#7CFFB0'>Opens the %s</font> (at %s Lungs)"):format(world.name:upper(), Format.number(world.lungs))
			end
		end
		text.Text = ("<b>Rebirth %d gives you:</b>\n<font color='#FFE066'>Training x%s</font> (now x%s)\nLung limit %s%s\n\n<b>You lose:</b> Lungs, cash and gear\n<b>You keep:</b> your aquarium, Luck Potions and collection book"):format(
			rebirths + 1,
			tostring(nextInfo.mult),
			tostring(Formulas.rebirthMult(rebirths)),
			if nextInfo.limit == math.huge then "NONE" else Format.number(nextInfo.limit),
			unlock
		)
		local ready = lungs >= limit
		progress.Text = ("Lungs %s / %s"):format(Format.number(lungs), Format.number(limit))
		go.Visible = true
		go.Text = if ready then "REBIRTH!" else "FILL YOUR LUNGS"
		go.BackgroundColor3 = if ready then PINK else Color3.fromRGB(90, 90, 110)
	end
	go.Activated:Connect(function()
		local ok, message = rebirth:InvokeServer()
		hud.toast(message, if ok then PINK else Color3.fromRGB(255, 150, 120))
		if ok then
			panel.hide()
		end
	end)
	panel.opened:Connect(render)
	button.Activated:Connect(panel.toggle)

	-- a red "!" on the REBIRTH button when you're ready
	local badge = UiKit.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(28, 28), Text = "!", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(230, 50, 50), Visible = false, ZIndex = 5, Parent = button })
	UiKit.corner(8).Parent = badge
	local function refreshButton()
		local rebirths = player:GetAttribute("Rebirths") or 0
		local ready = rebirths < Config.MAX_REBIRTHS and (player:GetAttribute("Lungs") or 0) >= Formulas.lungLimit(rebirths)
		badge.Visible = ready
		if ready then
			Juice.punch(button, 0.05)
		end
		if panel.frame.Visible then
			render()
		end
	end
	player:GetAttributeChangedSignal("Lungs"):Connect(refreshButton)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refreshButton)
	refreshButton()

	-- celebrate (yours is big, others get a toast from the server)
	local rebirthed = remotes:WaitForChild("Rebirthed") :: RemoteEvent
	rebirthed.OnClientEvent:Connect(function(userId: number, count: number)
		if userId == Players.LocalPlayer.UserId then
			Juice.flash(PINK, 0.7)
			Juice.bigText(("REBIRTH %d!"):format(count), PINK, { y = 0.3, hold = 2, width = 700, height = 110 })
			Juice.confetti(120)
			Juice.shake(0.8)
			Juice.play("Ping", 1, 0.8)
		end
	end)
	return panel
end

return Rebirth
