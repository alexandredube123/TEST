-- La cabine : décrocher, composer un numéro sur le cadran, raccrocher. Le serveur dit seulement qui tient quel combiné.
-- Il n'y a encore personne à appeler : le numéro sonne dans le vide.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local WZ = script.Parent
local Art = require(WZ:WaitForChild("Art"))
local Son = require(WZ:WaitForChild("Son"))
local Corps = require(WZ:WaitForChild("Corps"))
local Remote = WZ:WaitForChild("Phone")
local player = Players.LocalPlayer
local SHEET = "rbxassetid://137386074415885"
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local INK, CREAM, SOFT = Color3.fromRGB(44, 48, 58), Color3.fromRGB(224, 212, 190), Color3.fromRGB(116, 108, 96)
local W, H, DIGITS = 230, 156, 6 -- en pixels de dessin
local RING, RINGS = 3.0, 2 -- durée d'une sonnerie, et combien de fois

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local gui = new("ScreenGui", { Name = "Telephone", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
new("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Modal = true, Selectable = false, ZIndex = 0 }, gui)
local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.95, 0.5), BackgroundTransparency = 1 }, gui)
-- tout est placé en proportion de la boîte, qui mesure un nombre entier de pixels d'écran par pixel de dessin
local function at(x, y, w, h, pw, ph) return { Position = UDim2.fromScale(x / (pw or W), y / (ph or H)), Size = UDim2.fromScale(w / (pw or W), h / (ph or H)) } end
local function piece(x, y, rx, ry, w, h, parent, class, pw, ph)
	local p = new(class or "ImageLabel", { BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(w, h), ResampleMode = Enum.ResamplerMode.Pixelated }, parent or box)
	for k, v in at(x, y, w, h, pw, ph) do p[k] = v end
	return p
end
local function text(parent, str, x, y, w, h, pw, ph, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextColor3 = INK, TextScaled = true }, parent)
	for k, v in at(x, y, w, h, pw, ph) do t[k] = v end
	for k, v in props or {} do t[k] = v end
	return t
end

-- le carnet
local pad = piece(0, 9, 183, 0, 93, 137)
text(pad, "Numbers", 10, 9, 73, 12, 93, 137)
text(pad, "None written yet.", 10, 27, 73, 8, 93, 137, { TextColor3 = SOFT })
-- les chiffres composés
local strip = piece(101, 0, 278, 0, 129, 33)
local cells = {}
for i = 1, DIGITS do cells[i] = text(strip, "", 8 + (i - 1) * 19.3, 8, 17, 18, 129, 33) end
-- le cadran : la roue tourne au-dessus des chiffres
local DX, DY = 119, 38
local face = piece(DX, DY, 0, 0, 93, 93)
local wheel = piece(3.5, 3.5, 95, 0, 86, 86, face, nil, 93, 93)
wheel.ZIndex = 3
local R, FIRST, GAP, STOP = 33.4, -38, 25.9, 62 -- rayon des trous, angle du 1, écart entre deux chiffres, butée
local holes = {}
local function angleOf(d) return FIRST - ((if d == 0 then 10 else d) - 1) * GAP end
for d = 0, 9 do
	local a = math.rad(angleOf(d))
	local x, y = 46.5 + R * math.cos(a), 46.5 + R * math.sin(a)
	text(face, tostring(d), x - 4.5, y - 4.5, 9, 9, 93, 93, { TextColor3 = CREAM, ZIndex = 2 })
	local b = new("TextButton", { Name = "Digit" .. d, Text = "", BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 4 }, face)
	for k, v in at(x - 6.5, y - 6.5, 13, 13, 93, 93) do b[k] = v end
	holes[d] = b
end
local function button(name, x, y)
	local b = piece(x, y, 266, 139, 44, 17, nil, "ImageButton")
	b.Name, b.AutoButtonColor = name, false
	text(b, name, 5, 4.5, 34, 8, 44, 17, { TextColor3 = CREAM })
	local function lit(on) b.ImageRectOffset = Vector2.new(if on then 312 else 266, 139) end
	b.MouseEnter:Connect(function() lit(true) end) b.MouseLeave:Connect(function() lit(false) end)
	b.SelectionGained:Connect(function() lit(true) end) b.SelectionLost:Connect(function() lit(false) end)
	return b
end
local clear, hang = button("Clear", 119, 137), button("Hang up", 168, 137)
-- la voix au bout du fil
local voice = new("Frame", { Name = "Voice", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.26, 0.96), BackgroundTransparency = 1, Visible = false }, gui)
local panel = piece(0, 0, 0, 139, 129, 40, voice, nil, 129, 40)
local words = text(panel, "", 38, 12, 82, 16, 129, 40, { TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left })
new("UITextSizeConstraint", { MaxTextSize = 30 }, words)
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	local k = math.min(vp.X * 0.6 / W, vp.Y * 0.7 / H)
	if k > 1 then k = math.floor(k) end
	box.Size = UDim2.fromOffset(W * k, H * k)
	voice.Size = UDim2.fromOffset(129 * k, 40 * k)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

---------------------------------------------------------------- l'appel
local Telephone = {}
local booth -- la cabine où l'on est
local call = 0 -- change à chaque fois qu'on raccroche : arrête tout ce qui attendait
local dialled, turning, busy = {}, false, false
local tone
local who -- donne l'état du personnage (CombatClient)
local function ear() return booth:FindFirstChild("Combine") end
local function quiet()
	if tone then tone() tone = nil end
end
local function say(str)
	voice.Visible = str ~= nil
	words.Text = str or ""
end
local function wipe()
	table.clear(dialled)
	for _, c in cells do c.Text = "" end
end
local function ring()
	local mine = call
	busy = true
	task.wait(0.7)
	for _ = 1, RINGS do
		if call ~= mine then return end
		say("...")
		Son.Cue("PhoneRing", ear(), 1, 1)
		task.wait(RING)
	end
	if call ~= mine then return end
	say("No answer.")
	task.wait(1.8)
	if call ~= mine then return end
	say(nil)
	wipe()
	busy = false
	tone = Son.Hold("PhoneTone", ear())
end
local function dial(d)
	if not booth or turning or busy or #dialled >= DIGITS then return end
	turning = true
	quiet()
	local mine = call
	local sweep = (STOP - angleOf(d)) % 360
	local out, back = 0.16 + sweep / 900, 0.16 + sweep / 560
	Son.Cue("PhoneTurn", ear())
	TweenService:Create(wheel, TweenInfo.new(out, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Rotation = sweep }):Play()
	task.wait(out + 0.03)
	if call ~= mine then return end
	Son.Cue("PhoneBack", ear())
	TweenService:Create(wheel, TweenInfo.new(back, Enum.EasingStyle.Linear), { Rotation = 0 }):Play()
	table.insert(dialled, d)
	cells[#dialled].Text = tostring(d)
	task.wait(back)
	if call ~= mine then return end
	turning = false
	if #dialled == DIGITS then ring() end
end
for d, b in holes do b.Activated:Connect(function() dial(d) end) end
clear.Activated:Connect(function()
	if not booth or turning or busy then return end
	wipe()
	if not tone then tone = Son.Hold("PhoneTone", ear()) end
end)
local KEYS = {}
for i, n in { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" } do
	KEYS[Enum.KeyCode[n]], KEYS[Enum.KeyCode["Keypad" .. n]] = i - 1, i - 1
end

---------------------------------------------------------------- décrocher, raccrocher
local EYE, LOOK = Vector3.new(3.2, 6, -9.8), Vector3.new(-4.7, 5, 0) -- depuis la rue : la cabine à gauche de l'écran, le cadran à droite
local blend, watching = 0, false
local function watch()
	local cf = booth:GetAttribute("Origine")
	local char = player.Character
	watching = true
	RunService:UnbindFromRenderStep("TelephoneVue")
	RunService:BindToRenderStep("TelephoneVue", Enum.RenderPriority.Camera.Value + 20, function(dt)
		blend = if watching then math.min(1, blend + dt / 0.55) else blend - dt / 0.35
		if blend <= 0 then
			blend = 0
			workspace.CurrentCamera.FieldOfView = 70
			return RunService:UnbindFromRenderStep("TelephoneVue")
		end
		local k = blend * blend * (3 - 2 * blend)
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cf * EYE, cf * LOOK), k)
		cam.FieldOfView = 70 - 18 * k
	end)
end
local function leave(cut)
	if not booth then return end
	local old = booth
	call += 1
	quiet()
	say(nil)
	wipe()
	TweenService:Create(wheel, TweenInfo.new(0.1), { Rotation = 0 }):Play()
	turning, busy, watching = false, false, false
	Son.Cue("PhoneDrop", ear())
	booth = nil
	gui.Enabled = false
	GuiService.SelectedObject = nil
	player:SetAttribute("Reading", nil)
	Remote:FireServer(old, false)
	local s = who and who()
	if s and s.thing == "Phone" then s.book = nil end
end
Telephone.leave = leave
local function pick(model)
	local s = who and who()
	local now = os.clock()
	if booth or not s or s.book or s.move or s.hum.Health <= 0 or now < s.busy or now < s.stun or player:GetAttribute("Reading") or player:GetAttribute("Choosing") then return end
	booth = model
	s.book, s.thing = "read", "Phone" -- pas de sort ni de grimoire avec un combiné à la main
	player:SetAttribute("Reading", true)
	Remote:FireServer(model, true)
	-- il se tourne vers l'appareil, à la bonne distance
	local cf = model:GetAttribute("Origine")
	local spot = cf * Vector3.new(0, 0, -0.55)
	s.root.CFrame = CFrame.lookAlong(Vector3.new(spot.X, s.root.Position.Y, spot.Z), -cf.LookVector * Vector3.new(1, 0, 1))
	s.root.AssemblyLinearVelocity = Vector3.zero
	watch()
	local mine = call
	task.delay(0.3, function()
		if call == mine and booth then Son.Cue("PhoneLift", ear()) end
	end)
	task.delay(0.75, function()
		if call ~= mine or not booth then return end
		fit()
		gui.Enabled = true
		tone = Son.Hold("PhoneTone", ear())
		if UIS.GamepadEnabled and not UIS.MouseEnabled then GuiService.SelectedObject = holes[1] end
	end)
end
hang.Activated:Connect(function() leave() end)
UIS.InputBegan:Connect(function(input)
	if not booth or not gui.Enabled or UIS:GetFocusedTextBox() then return end
	if KEYS[input.KeyCode] then dial(KEYS[input.KeyCode])
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonB then leave() end
end)
-- il s'éloigne, tombe ou prend un coup : le combiné retourne à sa place
RunService.Heartbeat:Connect(function()
	if not booth then return end
	local s = who()
	local cf = booth.Parent and booth:GetAttribute("Origine")
	if not s or not cf or s.hum.Health <= 0 or s.move or s.book ~= "read" or s.thing ~= "Phone" or (cf:PointToObjectSpace(s.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 2 then leave(true) end
end)

-- pour tout le monde : qui tient ce combiné
local function booths(model)
	local prompt = model:FindFirstChild("ProximityPrompt", true)
	if prompt then prompt.Triggered:Connect(function() pick(model) end) end
	local held
	local function see()
		local p = Players:GetPlayerByUserId(model:GetAttribute("Caller") or 0)
		local char = p and p.Character
		if held and held ~= char then Corps.phone(held, nil) end
		held = char
		local h = model:FindFirstChild("Combine")
		if char and h then Corps.phone(char, h) end
	end
	model:GetAttributeChangedSignal("Caller"):Connect(see)
	see()
end
CollectionService:GetInstanceAddedSignal("Cabine"):Connect(booths)
for _, m in CollectionService:GetTagged("Cabine") do task.spawn(booths, m) end

function Telephone.start(f) who = f end
return Telephone
