-- Juice = the over-the-top feedback that makes a game feel good:
-- camera shake, zoom punches, screen flashes, pop-up text, bouncy UI and sounds.
-- Every other client script calls these helpers, so tuning them here changes the feel everywhere.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Juice = {}

local screen: ScreenGui? = nil
Juice.baseFov = 70

-- Player settings (the SETTINGS panel changes these).
Juice.settings = { sound = true, shake = true, flashes = true }

-- Sounds that ship inside every Roblox install (no uploads needed).
-- To use your own: upload a sound and put "rbxassetid://<id>" here.
Juice.Sounds = {
	Whoosh = "rbxasset://sounds/swordlunge.wav",
	Land = "rbxasset://sounds/action_jump_land.mp3",
	Ping = "rbxasset://sounds/electronicpingshort.wav",
	Jump = "rbxasset://sounds/action_jump.mp3",
}

function Juice.init(hudScreen: ScreenGui)
	screen = hudScreen
	local camera = workspace.CurrentCamera
	Juice.baseFov = camera.FieldOfView
	RunService:BindToRenderStep("DeepDiveShake", Enum.RenderPriority.Camera.Value + 1, Juice._step)
end

function Juice.play(name: string, volume: number?, pitch: number?)
	local id = Juice.Sounds[name]
	if not id or not Juice.settings.sound then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(5, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

----------------------------------------------------------------------------
-- Camera shake (trauma style: big hits shake more, then it calms down)
----------------------------------------------------------------------------
local trauma = 0
function Juice.shake(amount: number)
	if not Juice.settings.shake then
		return
	end
	trauma = math.min(trauma + amount, 1.5)
end

function Juice._step(dt: number)
	if trauma <= 0 then
		return
	end
	trauma = math.max(trauma - dt * 1.8, 0)
	local power = trauma * trauma
	local t = os.clock() * 25
	local camera = workspace.CurrentCamera
	local rx = (math.noise(t, 0.3) * 2) * power * 0.04
	local ry = (math.noise(t, 1.7) * 2) * power * 0.04
	local rz = (math.noise(t, 3.1) * 2) * power * 0.03
	camera.CFrame = camera.CFrame * CFrame.Angles(rx, ry, rz)
end

-- Quick zoom "punch": the field of view jumps then eases back.
function Juice.fovPunch(extra: number, time: number?)
	if not Juice.settings.shake then
		return
	end
	local camera = workspace.CurrentCamera
	local base = Juice.baseFov or 70
	camera.FieldOfView = base + extra
	TweenService:Create(camera, TweenInfo.new(time or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play()
end

----------------------------------------------------------------------------
-- Screen effects
----------------------------------------------------------------------------
function Juice.flash(color: Color3, strength: number?)
	if not screen or not Juice.settings.flashes then
		return
	end
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - (strength or 0.5)
	frame.BorderSizePixel = 0
	frame.ZIndex = 50
	frame.Parent = screen
	local tween = TweenService:Create(frame, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
	tween.Completed:Once(function()
		frame:Destroy()
	end)
	tween:Play()
end

local function label(props): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do
		(l :: any)[k] = v
	end
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = l
	return l
end

-- Big bouncy text in the middle of the screen ("PERFECT!", "MAPLE STREET!").
-- y: 0..1 how far down the screen. Returns when done animating in (does not wait).
function Juice.bigText(text: string, color: Color3, options: { [string]: any }?)
	if not screen then
		return
	end
	local opts = options or {}
	local l = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, opts.y or 0.3),
		Size = UDim2.fromOffset(opts.width or 600, opts.height or 90),
		Text = text,
		TextColor3 = color,
		Rotation = opts.rotation or math.random(-6, 6),
		ZIndex = 40,
		Parent = screen,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = l
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
	task.delay(opts.hold or 0.9, function()
		local out = TweenService:Create(l, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
			Position = UDim2.fromScale(0.5, (opts.y or 0.3) - 0.06),
		})
		TweenService:Create(scale, TweenInfo.new(0.3), { Scale = 1.3 }):Play()
		local stroke = l:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		end
		out.Completed:Once(function()
			l:Destroy()
		end)
		out:Play()
	end)
end

-- Small text that floats up and fades out from a screen position ("+$25").
function Juice.floatText(text: string, color: Color3, position: UDim2, size: Vector2?)
	if not screen then
		return
	end
	local s = size or Vector2.new(140, 40)
	local l = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(s.X, s.Y),
		Text = text,
		TextColor3 = color,
		ZIndex = 30,
		Parent = screen,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 0.5
	scale.Parent = l
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local drift = math.random(-30, 30)
	local tween = TweenService:Create(l, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = position + UDim2.fromOffset(drift, -70),
		TextTransparency = 1,
	})
	local stroke = l:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end
	tween.Completed:Once(function()
		l:Destroy()
	end)
	tween:Play()
end

-- Make any GUI object "punch": grow quickly then spring back.
function Juice.punch(gui: GuiObject, amount: number?)
	local scale = gui:FindFirstChild("JuiceScale") :: UIScale?
	if not scale then
		local s = Instance.new("UIScale")
		s.Name = "JuiceScale"
		s.Parent = gui
		scale = s
	end
	local sc = scale :: UIScale
	sc.Scale = 1 + (amount or 0.2)
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Rain of colorful confetti pieces over the whole screen (for rare items).
function Juice.confetti(count: number?)
	if not screen then
		return
	end
	local colors = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(120, 200, 255), Color3.fromRGB(140, 255, 140), Color3.fromRGB(200, 130, 255) }
	for _ = 1, count or 40 do
		local piece = Instance.new("Frame")
		piece.BorderSizePixel = 0
		piece.BackgroundColor3 = colors[math.random(1, #colors)]
		piece.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.new(math.random(), 0, -0.05, 0)
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 45
		piece.Parent = screen
		local fall = math.random(12, 22) / 10
		local tween = TweenService:Create(piece, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(piece.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0),
			Rotation = piece.Rotation + math.random(-540, 540),
		})
		tween.Completed:Once(function()
			piece:Destroy()
		end)
		tween:Play()
	end
end

return Juice
