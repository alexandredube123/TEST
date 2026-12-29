-- La cabine : décrocher, lire la fiche, choisir. « Go to » compose le numéro d'une autre cabine : on est aspiré dans le combiné et recraché là-bas.
-- « Missions » est sur la fiche mais ne fait rien pour l'instant. Le serveur décide de tout : qui tient le combiné, si la ligne est libre, et le déplacement.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Son = require(WZ:WaitForChild("Son"))
local Corps = require(WZ:WaitForChild("Corps"))
local Remote = WZ:WaitForChild("Phone")
local player = Players.LocalPlayer
local SHEET = "rbxassetid://137386074415885"
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local INK, CREAM, SOFT, RED = Color3.fromRGB(44, 48, 58), Color3.fromRGB(224, 212, 190), Color3.fromRGB(150, 140, 124), Color3.fromRGB(150, 44, 38)
local W, H = 93, 160 -- en pixels de dessin : la fiche, puis le bouton pour raccrocher
local T = Cfg.Travel

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local gui = new("ScreenGui", { Name = "Telephone", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
new("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Modal = true, Selectable = false, ZIndex = 0 }, gui)
local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.9, 0.5), BackgroundTransparency = 1 }, gui)
local function at(x, y, w, h, pw, ph) return { Position = UDim2.fromScale(x / (pw or W), y / (ph or H)), Size = UDim2.fromScale(w / (pw or W), h / (ph or H)) } end
local function piece(x, y, rx, ry, w, h, parent, class, pw, ph)
	local p = new(class or "ImageLabel", { BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(w, h), ResampleMode = Enum.ResamplerMode.Pixelated }, parent or box)
	for k, v in at(x, y, w, h, pw, ph) do p[k] = v end
	return p
end
local function text(parent, str, x, y, w, h, pw, ph, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextColor3 = INK, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for k, v in at(x, y, w, h, pw, ph) do t[k] = v end
	for k, v in props or {} do t[k] = v end
	return t
end
local paper = piece(0, 0, 183, 0, 93, 137)
local page = new("Frame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, paper)
local hang = piece(24.5, 141, 266, 139, 44, 17, nil, "ImageButton")
hang.Name, hang.AutoButtonColor = "Hang up", false
text(hang, "Hang up", 5, 4.5, 34, 8, 44, 17, { TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Center })
do
	local function lit(on) hang.ImageRectOffset = Vector2.new(if on then 312 else 266, 139) end
	hang.MouseEnter:Connect(function() lit(true) end) hang.MouseLeave:Connect(function() lit(false) end)
	hang.SelectionGained:Connect(function() lit(true) end) hang.SelectionLost:Connect(function() lit(false) end)
end
-- la voix au bout du fil
local voice = new("Frame", { Name = "Voice", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.3, 0.95), BackgroundTransparency = 1, Visible = false }, gui)
local words = text(piece(0, 0, 0, 139, 129, 40, voice, nil, 129, 40), "", 38, 12, 82, 16, 129, 40, { TextColor3 = CREAM })
new("UITextSizeConstraint", { MaxTextSize = 30 }, words)
local dark = new("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0 }, new("ScreenGui", { Name = "TelephoneNoir", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }, player.PlayerGui))
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	local k = math.min(vp.X * 0.34 / W, vp.Y * 0.74 / H)
	if k > 1 then k = math.floor(k) end
	box.Size = UDim2.fromOffset(W * k, H * k)
	local j = math.max(1, k - 2)
	voice.Size = UDim2.fromOffset(129 * j, 40 * j)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

---------------------------------------------------------------- l'appel
local Telephone = {}
local booth -- la cabine où l'on est
local call = 0 -- change à chaque fois qu'on raccroche : arrête tout ce qui attendait
local dialling, travel = false, false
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

---------------------------------------------------------------- caméra
local PHONE = { eye = Vector3.new(-0.15, 5.75, -1.75), look = Vector3.new(-0.95, 5.3, 1.2), fov = 52 } -- dans la cabine, devant l'appareil ; la fiche se met à droite
local STREET = { eye = Vector3.new(3.2, 6, -9.8), look = Vector3.new(-1.2, 4.8, 0), fov = 52 } -- depuis la rue, pour voir partir et arriver
local view, frame, blend, watching = PHONE, nil, 0, false
local function ghosted(on) -- vu de ses yeux : son propre corps ne se voit pas
	local char = player.Character
	for _, x in char and char:GetDescendants() or {} do
		if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = if on then 1 else 0 end
	end
end
local hid = false
local function watch(cf, shot, cut)
	frame, view, watching = cf, shot, true
	if cut then blend = 1 end
	RunService:UnbindFromRenderStep("TelephoneVue")
	RunService:BindToRenderStep("TelephoneVue", Enum.RenderPriority.Camera.Value + 20, function(dt)
		blend = if watching then math.min(1, blend + dt / 0.5) else blend - dt / 0.35
		local cam = workspace.CurrentCamera
		local near = view == PHONE and blend > 0.55
		if near or hid then ghosted(near) hid = near end
		if blend <= 0 then
			blend, cam.FieldOfView = 0, 70
			return RunService:UnbindFromRenderStep("TelephoneVue")
		end
		local k = blend * blend * (3 - 2 * blend)
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(frame * view.eye, frame * view.look), k)
		cam.FieldOfView = 70 + (view.fov - 70) * k
	end)
end

---------------------------------------------------------------- raccrocher
local function finish() -- rend la main au joueur
	travel = false
	watching = false
	GuiService.SelectedObject = nil
	player:SetAttribute("Reading", nil)
	local s = who and who()
	if s and s.thing == "Phone" then s.book = nil end
end
local function leave()
	if not booth then return end
	local old = booth
	call += 1
	quiet()
	say(nil)
	dialling = false
	Son.Cue("PhoneDrop", ear())
	booth = nil
	gui.Enabled = false
	Remote:FireServer(old, false)
	finish()
end
Telephone.leave = leave

---------------------------------------------------------------- composer un numéro : les vraies touches s'enfoncent
local home = setmetatable({}, { __mode = "k" })
local function press(key)
	local k = booth and booth:FindFirstChild("Touche" .. key)
	if not k then return end
	home[k] = home[k] or k.CFrame
	k.CFrame = home[k] + booth:GetAttribute("Origine").LookVector * -0.045
	Son.Cue("PhoneKey" .. key, k)
	task.delay(0.13, function() if k.Parent then k.CFrame = home[k] end end)
end
local menu
local function go(i)
	if not booth or dialling then return end
	dialling = true
	quiet()
	box.Visible = false
	local mine = call
	task.wait(0.15)
	for d in Cfg.Booths[i].number:gmatch("%d") do
		if call ~= mine then return end
		press(d)
		task.wait(0.21)
	end
	task.wait(0.25)
	if call ~= mine then return end
	Remote:FireServer(booth, "go", i)
end

---------------------------------------------------------------- la fiche
local ROW = { 24.3, 48.5, 72.6, 97.6 } -- chaque ligne écrite se pose sur un trait du papier
local function clean(title)
	page:ClearAllChildren()
	text(page, title, 10, 8, 73, 12, W, 137, { TextXAlignment = Enum.TextXAlignment.Center })
end
local first
local function row(i, str, sub, f)
	local b = new("TextButton", { Name = str, Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Selectable = f ~= nil }, page)
	for k, v in at(8, ROW[i], 77, 22, W, 137) do b[k] = v end
	local t = text(b, str, 3, 1.5, 62, 11, 77, 22, { TextColor3 = if f then INK else SOFT })
	if sub then text(b, sub, 3, 14.6, 71, 8.2, 77, 22, { TextColor3 = SOFT }) end
	if not f then return end
	local mark = text(b, ">", 67, 1.5, 8, 11, 77, 22, { TextColor3 = RED, Visible = false })
	local function lit(on) t.TextColor3, mark.Visible = if on then RED else INK, on end
	b.MouseEnter:Connect(function() lit(true) end) b.MouseLeave:Connect(function() lit(false) end)
	b.SelectionGained:Connect(function() lit(true) end) b.SelectionLost:Connect(function() lit(false) end)
	b.Activated:Connect(f)
	first = first or b
end
local function pad() if UIS.GamepadEnabled and not UIS.MouseEnabled then GuiService.SelectedObject = first end end
local function places()
	first = nil
	clean("Go to")
	for i, b in Cfg.Booths do
		local here = booth and booth:GetAttribute("Booth") == i
		row(i, b.name, if here then "You are here" else "No. " .. b.number, if here then nil else function() go(i) end)
	end
	row(4, "Back", nil, function() menu() end)
	pad()
end
function menu()
	first = nil
	clean("Telephone")
	row(1, "Missions", "Nothing on the line yet", nil)
	row(2, "Go to", "Travel to another booth", places)
	pad()
end

---------------------------------------------------------------- décrocher
local function pick(model)
	local s = who and who()
	local now = os.clock()
	if booth or travel or not s or s.book or s.move or s.hum.Health <= 0 or now < s.busy or now < s.stun or player:GetAttribute("Reading") or player:GetAttribute("Choosing") then return end
	booth = model
	s.book, s.thing = "read", "Phone" -- pas de sort ni de grimoire avec un combiné à la main
	player:SetAttribute("Reading", true)
	Remote:FireServer(model, true)
	-- il se tourne vers l'appareil, à la bonne distance
	local cf = model:GetAttribute("Origine")
	local spot = cf * Vector3.new(0, 0, -0.55)
	s.root.CFrame = CFrame.lookAlong(Vector3.new(spot.X, s.root.Position.Y, spot.Z), -cf.LookVector * Vector3.new(1, 0, 1))
	s.root.AssemblyLinearVelocity = Vector3.zero
	watch(cf, PHONE)
	local mine = call
	task.delay(0.3, function()
		if call == mine and booth then Son.Cue("PhoneLift", ear()) end
	end)
	task.delay(0.75, function()
		if call ~= mine or not booth then return end
		fit()
		menu()
		box.Visible, gui.Enabled = true, true
		tone = Son.Hold("PhoneTone", ear())
	end)
end
hang.Activated:Connect(leave)
UIS.InputBegan:Connect(function(input)
	if not booth or not gui.Enabled or UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonB then leave() end
end)
-- il s'éloigne, tombe ou prend un coup : le combiné retourne à sa place
RunService.Heartbeat:Connect(function()
	if not booth then return end
	local s = who()
	local cf = booth.Parent and booth:GetAttribute("Origine")
	if not s or not cf or s.hum.Health <= 0 or s.move or s.book ~= "read" or s.thing ~= "Phone" or (cf:PointToObjectSpace(s.root.Position) * Vector3.new(1, 0, 1)).Magnitude > 2 then leave() end
end)

---------------------------------------------------------------- aspiré, recraché : visible par tout le monde
-- Une copie du corps, pièce par pièce, s'étire et tourne jusqu'à l'écouteur ; le vrai corps est caché pendant ce temps.
local Folder = new("Folder", { Name = "PhoneTravel" }, workspace)
local hidden = {} -- [personnage] = vrai tant que son vrai corps ne doit pas se voir
RunService:BindToRenderStep("TelephoneCorps", Enum.RenderPriority.Last.Value, function()
	for char in hidden do
		if not char.Parent then hidden[char] = nil continue end
		for _, x in char:GetDescendants() do
			if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = 1 end
		end
	end
end)
local function show(char)
	hidden[char] = nil
	for _, x in char:GetDescendants() do
		if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = 0 end
	end
end
local function copy(char)
	local was = char.Archivable
	char.Archivable = true
	local g = char:Clone()
	char.Archivable = was
	local list = {}
	for _, x in g:GetDescendants() do
		for _, t in x:GetTags() do x:RemoveTag(t) end
		if x:IsA("LuaSourceContainer") or x:IsA("JointInstance") or x:IsA("Constraint") or x:IsA("Sound") or x:IsA("ParticleEmitter") or x:IsA("Light") or x:IsA("Animator") then x:Destroy() end
	end
	for _, t in g:GetTags() do g:RemoveTag(t) end
	local hum = g:FindFirstChildOfClass("Humanoid")
	if hum then hum.BreakJointsOnDeath, hum.RequiresNeck, hum.EvaluateStateMachine, hum.DisplayDistanceType = false, false, false, Enum.HumanoidDisplayDistanceType.None end
	for _, x in g:GetDescendants() do
		if x:IsA("Decal") then x.LocalTransparencyModifier = 0 end
		if not x:IsA("BasePart") then continue end
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.LocalTransparencyModifier = true, false, false, false, 0
		if x.Transparency >= 1 then continue end
		local mesh = x:FindFirstChildWhichIsA("FileMesh")
		table.insert(list, { p = x, cf = x.CFrame, size = x.Size, mesh = mesh, scale = mesh and mesh.Scale })
	end
	-- chaque pièce suit le membre dont elle est le plus près : la tête garde ses cheveux, le torse sa ceinture
	local limbs = {}
	for _, n in { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local m = g:FindFirstChild(n)
		if m then table.insert(limbs, { cf = m.CFrame, head = n == "Head" }) end
	end
	for _, l in list do
		local best = math.huge
		for _, m in limbs do
			local d = (l.cf.Position - m.cf.Position).Magnitude * (if m.head then 0.7 else 1)
			if d < best then best, l.limb = d, m end
		end
		l.rel = l.limb.cf:ToObjectSpace(l.cf)
	end
	g.Name = "Copy"
	return g, list, limbs
end
-- hole : fonction qui donne l'endroit où tout s'engouffre. back : dans l'autre sens
local function swirl(char, hole, time, back)
	local g, list, limbs = copy(char)
	local far = 0.1
	for _, m in limbs do
		m.d = (m.cf.Position - hole()).Magnitude
		far = math.max(far, m.d)
	end
	hidden[char] = true
	local function pose(t)
		local to = hole()
		for _, m in limbs do
			local late = 0.4 * m.d / far -- la tête d'abord, les pieds en dernier
			local u = math.clamp((t - late) / 0.6, 0, 1)
			local e = u * u * (2.1 - 1.1 * u)
			local way = m.cf.Position - to
			local axis = if way.Magnitude > 0.05 then way.Unit else Vector3.yAxis
			local turn = CFrame.fromAxisAngle(axis, 5 * e)
			local side = axis:Cross(Vector3.xAxis)
			side = if side.Magnitude > 0.1 then side.Unit else Vector3.zAxis
			m.at = turn * m.cf.Rotation + to + way * (1 - e) + turn * side * 0.3 * math.sin(math.pi * e)
			m.wide = math.max(0.015, (1 - e) ^ 1.1)
			m.long = if m.head then m.wide else math.max(0.015, (1 - e) * (1 + 1.2 * math.sin(math.pi * e))) -- les membres s'étirent
			m.gone = u >= 1
		end
		for _, l in list do
			local m, r = l.limb, l.rel
			l.p.CFrame = m.at * (r.Rotation + r.Position * Vector3.new(m.wide, m.long, m.wide))
			local function k(axis) return m.wide + (m.long - m.wide) * axis.Y * axis.Y end -- étiré le long du membre, quelle que soit la façon dont la pièce est tournée
			local by = Vector3.new(k(r.RightVector), k(r.UpVector), k(r.LookVector))
			if l.mesh then l.mesh.Scale = l.scale * by else l.p.Size = l.size * by end
			l.p.LocalTransparencyModifier = if m.gone then 1 else 0
		end
	end
	pose(if back then 1 else 0)
	g.Parent = Folder
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / time)
		pose(if back then 1 - t else t)
	end
	g:Destroy()
	if back then show(char) end
end
local function shake(phone, base, time) -- le combiné tremble pendant que quelqu'un passe dedans
	local t0 = os.clock()
	while os.clock() - t0 < time and phone.Parent do
		local t = os.clock() * 46
		Corps.hang(phone, base * CFrame.new(math.sin(t) * 0.025, math.sin(t * 1.3) * 0.02, 0) * CFrame.Angles(0, 0, math.sin(t * 0.9) * 0.07))
		RunService.RenderStepped:Wait()
	end
end
local function putBack(phone)
	local from, rest = phone.CFrame, phone:GetAttribute("Repos")
	local t = 0
	while t < 1 and phone.Parent do
		t = math.min(1, t + RunService.RenderStepped:Wait() / 0.32)
		Corps.hang(phone, from:Lerp(rest, t * t * (3 - 2 * t)) + Vector3.new(0, 0.15 * math.sin(math.pi * t), 0))
	end
	Son.Cue("PhoneDrop", phone)
end
local gone = {} -- combinés occupés par un voyage : ils ne suivent plus la main
local function away(char, model)
	local phone = model and model:FindFirstChild("Combine")
	local me = char == player.Character
	if me then
		local cf = model:GetAttribute("Origine")
		booth = nil -- plus de surveillance : le serveur s'occupe de lui
		travel, dialling = true, false
		call += 1
		gui.Enabled = false
		say(nil)
		watch(cf, STREET, true)
		ghosted(false)
		hid = false
		task.delay(T.suck - 0.12, function()
			TweenService:Create(dark, TweenInfo.new(0.14), { BackgroundTransparency = 0 }):Play()
		end)
	end
	if not phone then return end
	gone[model] = true
	Corps.dropPhone(char)
	local base = phone.CFrame
	Son.Cue("PhoneSuck", phone)
	task.spawn(shake, phone, base, T.suck)
	swirl(char, function() return (phone.CFrame * CFrame.new(0, 0.55, 0.2)).Position end, T.suck, false)
	putBack(phone)
	gone[model] = nil
end
local function back(char, i, cf)
	local me = char == player.Character
	local t0, root = os.clock(), char:FindFirstChild("HumanoidRootPart")
	while root and (root.Position - cf.Position).Magnitude > 8 and os.clock() - t0 < 2 do task.wait() end
	local model
	repeat
		for _, m in CollectionService:GetTagged("Cabine") do
			if m:GetAttribute("Booth") == i and m:FindFirstChild("Combine") then model = m end
		end
	until model or os.clock() - t0 > 2.5 or not task.wait(0.05)
	if me then
		watch(cf, STREET, true)
		task.delay(0.05, function() TweenService:Create(dark, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play() end)
	end
	task.wait(0.08)
	local phone = model and model.Combine
	local base = phone and phone:GetAttribute("Repos") * CFrame.new(0, 0.1, -0.35)
	if phone then
		Son.Cue("PhoneSpit", phone)
		gone[model] = true
		task.spawn(shake, phone, base, T.spit)
	end
	local mouth = if phone then (base * CFrame.new(0, 0.55, 0.2)).Position else cf * Vector3.new(0, 5, 1)
	if char.Parent then swirl(char, function() return mouth end, T.spit, true) end
	if phone then task.spawn(function() putBack(phone) gone[model] = nil end) end
	if me then
		task.wait(0.15)
		finish()
	end
end
Remote.OnClientEvent:Connect(function(what, a, b, c)
	if what == "in" then
		if a and a.Parent and b then away(a, b) end
	elseif what == "out" then
		if a and a.Parent then back(a, b, c) end
	elseif what == "cancel" then -- il est tombé en route
		if a then show(a) end
		if a == player.Character then
			dark.BackgroundTransparency = 1
			finish()
		end
	elseif what == "busy" and booth then
		local mine = call
		say("Line busy.")
		task.wait(1.6)
		if call ~= mine or not booth then return end
		say(nil)
		dialling = false
		menu()
		box.Visible = true
		tone = Son.Hold("PhoneTone", ear())
	end
end)
player.CharacterAdded:Connect(function()
	dark.BackgroundTransparency = 1
	if travel then finish() end
end)

-- pour tout le monde : qui tient ce combiné
local function booths(model)
	local prompt = model:FindFirstChild("ProximityPrompt", true)
	if prompt then prompt.Triggered:Connect(function() pick(model) end) end
	local held
	local function see()
		local p = Players:GetPlayerByUserId(model:GetAttribute("Caller") or 0)
		local char = p and p.Character
		if held and held ~= char and not gone[model] then Corps.phone(held, nil) end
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
