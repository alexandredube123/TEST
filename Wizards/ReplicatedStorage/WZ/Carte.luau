-- L'écran de la carte : le papier, l'encre qui apparaît, les pas et les noms. Ta carte, calée sur le vrai plan du quartier.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Ping = WZ:WaitForChild("MapPing")
local player = Players.LocalPlayer
local SHEET = "rbxassetid://112918250639278"
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local GREEN = Color3.fromRGB(44, 84, 52)
local INK, RED = Color3.fromRGB(36, 42, 62), Color3.fromRGB(128, 38, 32)
local W, H = 619, 400 -- en pixels de dessin
local WORLD = { sx = 1.0417, ox = 256.34, sz = 1.0195, oz = -240.6 } -- pixels par stud, et où tombe l'origine du monde
local STEP, TURN, SIDE, LIFE = 3.2, math.rad(16), 3, 3.5 -- un pied se lève quand il est à STEP pixels de sa place, ou tourné de TURN ; écart gauche-droite ; durée d'une trace (s)

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local gui = new("ScreenGui", { Name = "Carte", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local dim = new("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false }, gui)
local function layer(name, y, z)
	return new("ImageLabel", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(0, y), ImageRectSize = Vector2.new(W, H), ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = z }, dim)
end
local paper, ink = layer("Paper", 402, 1), layer("Ink", 0, 2)
local sweep = new("UIGradient", {}, ink)
local feet = new("Frame", { Name = "Feet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3 }, dim)
local side = new("Frame", { Name = "Side", Position = UDim2.fromScale(504 / W, 0), Size = UDim2.fromScale(90 / W, 1), BackgroundTransparency = 1, ZIndex = 4 }, feet)
local function text(parent, str, y, h, props)
	local t = new("TextLabel", { Position = UDim2.fromScale(0, y / H), Size = UDim2.fromScale(1, h / H), BackgroundTransparency = 1, FontFace = FONT, Text = str, TextColor3 = INK, TextScaled = true }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end
local title = text(side, "The Quarter", 27, 15)
local list = new("Frame", { Name = "Names", Position = UDim2.fromScale(0, 56 / H), Size = UDim2.fromScale(1, 200 / H), BackgroundTransparency = 1, ClipsDescendants = true }, side)

local k = 2 -- pixels d'écran par pixel de dessin : toujours un nombre entier
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	k = math.min(vp.X * 0.97 / W, vp.Y * 0.95 / H)
	if k > 1 then k = math.floor(k) end -- petit écran : on la rétrécit un peu
	for _, x in { paper, ink, feet } do x.Size = UDim2.fromOffset(W * k, H * k) end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
local function onMap(x, z)
	local px, py = x * WORLD.sx + WORLD.ox, z * WORLD.sz + WORLD.oz
	return Vector2.new(px, py), px > 24 and px < 484 and py > 23 and py < 378
end

---------------------------------------------------------------- les marcheurs
local walkers = {} -- [UserId] = { at, angle : où il est dessiné ; to, face : où il est vraiment ; feet : ses deux pieds }
local on, revealed = false, false
local function name(p)
	local first, family = p:GetAttribute("FirstName"), p:GetAttribute("Family")
	return if first and family then first .. " " .. family else p.DisplayName
end
local function spot(at) return UDim2.fromOffset(math.round(at.X * k), math.round(at.Y * k)) end -- au pixel d'écran près : le mouvement reste doux
local function mark(at, angle, left, z)
	return new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = spot(at), Size = UDim2.fromOffset(5 * k, 12 * k), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(if left then 622 else 630, 0), ImageRectSize = Vector2.new(5, 12), ResampleMode = Enum.ResamplerMode.Pixelated, Rotation = math.deg(angle), ZIndex = z }, feet)
end
local function drop(w)
	for _, x in { w.label, w.row, w.feet[1].image, w.feet[2].image } do x:Destroy() end
end
local function forget(id)
	if walkers[id] then
		drop(walkers[id])
		walkers[id] = nil
	end
end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function place(at, angle, s) return at + Vector2.new(math.cos(angle), math.sin(angle)) * SIDE * s end
-- x, z : dans le monde ; lx, lz : où il regarde
local function walk(id, x, z, lx, lz)
	local at, inside = onMap(x, z)
	local p = Players:GetPlayerByUserId(id)
	if not inside or not p then return forget(id) end
	local face = math.atan2(lx * WORLD.sx, -lz * WORLD.sz)
	local mine = p == player
	local w = walkers[id]
	if not w then
		local mate = not mine and p:GetAttribute("Party") ~= nil and p:GetAttribute("Party") == player:GetAttribute("Party")
		local tone = if mine then RED elseif mate then GREEN else INK
		local label = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(if mine then 706 elseif mate then 664 else 622, 60), ImageRectSize = Vector2.new(38, 13), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(6, 5, 32, 8), SliceScale = k, ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = 3 }, feet)
		local str = name(p)
		new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = FONT, Text = str, TextColor3 = Color3.fromRGB(240, 226, 198), TextScaled = true }, label)
		new("UIPadding", { PaddingLeft = UDim.new(0, 5 * k), PaddingRight = UDim.new(0, 5 * k), PaddingTop = UDim.new(0, 2 * k), PaddingBottom = UDim.new(0, 2 * k) }, label)
		label.Size = UDim2.fromOffset((#str * 4 + 12) * k, 13 * k)
		w = { at = at, angle = face, speed = Vector2.zero, wait = 0, label = label, order = if mine then 0 else 1, feet = {} }
		for i, s in { -1, 1 } do
			local f = place(at, face, s)
			w.feet[i] = { s = s, at = f, from = f, to = f, angle = face, a0 = face, a1 = face, t = 1, image = mark(f, face, s < 0, 2) }
		end
		w.row = text(list, str, 0, 10, { TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Center })
		w.row.Size = UDim2.new(1, 0, 0, 10 * k)
		walkers[id] = w
		local n = 1
		for _, o in walkers do
			if o ~= w and o.order > 0 then
				o.row.Position = UDim2.fromOffset(0, n * 13 * k)
				n += 1
			end
		end
		w.row.Position = UDim2.fromOffset(0, if mine then 0 else n * 13 * k)
	end
	w.to, w.face, w.mine = at, face, mine
end
-- à chaque image : il glisse vers sa vraie place, et ses pieds le suivent l'un après l'autre
local function stride(w, dt)
	local before = w.at
	if (w.to - w.at).Magnitude > 60 then -- téléporté : pas de traces entre les deux
		w.at, w.angle = w.to, w.face
		for _, f in w.feet do
			f.at = place(w.at, w.angle, f.s)
			f.from, f.to, f.a0, f.a1, f.angle, f.t = f.at, f.at, w.angle, w.angle, w.angle, 1
		end
		before = w.at
	else
		local e = if w.mine then 1 else 1 - math.exp(-7 * dt) -- les autres arrivent par petits paquets : on lisse
		w.at = w.at:Lerp(w.to, e)
		w.angle += wrap(w.face - w.angle) * e
	end
	w.speed = w.speed:Lerp((w.at - before) / math.max(dt, 1 / 500), 1 - math.exp(-10 * dt))
	local pace = w.speed.Magnitude
	w.wait -= dt
	local time = math.clamp(0.16 - pace * 0.004, 0.07, 0.16) -- durée d'un pas
	local pick, worst
	for _, f in w.feet do
		if f.t < 1 then
			f.t = math.min(1, f.t + dt / time)
			local u = f.t * f.t * (3 - 2 * f.t)
			f.at, f.angle = f.from:Lerp(f.to, u), f.a0 + wrap(f.a1 - f.a0) * u
			f.image.Position, f.image.Rotation = spot(f.at), math.deg(f.angle)
		else
			local off = (place(w.at, w.angle, f.s) - f.at).Magnitude / (STEP + pace * 0.07) + math.abs(wrap(w.angle - f.angle)) / TURN
			if off > 1 and (not worst or off > worst) then pick, worst = f, off end
		end
	end
	-- un seul pied à la fois, et jamais deux fois de suite le même quand il marche
	if pick and w.wait <= 0 and not (w.last == pick and w.feet[if pick.s < 0 then 2 else 1].t < 1) then
		if (pick.at - w.at).Magnitude > SIDE * 0.5 then
			local print = mark(pick.at, pick.angle, pick.s < 0, 1)
			print.ImageTransparency = 0.35
			TweenService:Create(print, TweenInfo.new(LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 }):Play()
			task.delay(LIFE, print.Destroy, print)
		end
		pick.from, pick.a0, pick.a1, pick.t = pick.at, pick.angle, w.angle, 0
		pick.to = place(w.at + w.speed * (time + 0.07), w.angle, pick.s) -- un peu devant lui
		w.last, w.wait = pick, time * 0.8
	end
	-- l'étiquette va du côté où il marche : elle ne cache pas ses traces
	local up = math.cos(w.angle)
	if math.abs(up) > 0.3 then w.over = up > 0 end
	w.high = (w.high or 10) + ((if w.over then -23 else 10) - (w.high or 10)) * (1 - math.exp(-9 * dt))
	w.label.Position = spot(w.at + Vector2.new(0, w.high))
end
-- les cabines (la boutique est déjà dessinée)
local places = new("Frame", { Name = "Places", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, feet)
local function pin(x, z, rx, ry, w, h)
	local at = onMap(x, z)
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(math.round(at.X) / W, math.round(at.Y) / H), Size = UDim2.fromScale(w / W, h / H), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(w, h), ResampleMode = Enum.ResamplerMode.Pixelated }, places)
end
for _, b in Cfg.Booths do pin(b.at.X, b.at.Z, 656, 16, 16, 16) end
Ping.OnClientEvent:Connect(function(all)
	if not on or not revealed then return end
	local seen = { [player.UserId] = true }
	for i = 1, #all, 4 do
		seen[all[i]] = true
		local a = math.rad(all[i + 3])
		if all[i] ~= player.UserId then walk(all[i], all[i + 1], all[i + 2], math.sin(a), math.cos(a)) end
	end
	for id in walkers do
		if not seen[id] then forget(id) end
	end
end)

---------------------------------------------------------------- ouvrir, fermer
local Carte = {}
local wave = Instance.new("NumberValue")
-- l'encre part du milieu et gagne les bords
wave.Changed:Connect(function(v)
	local a, b = math.clamp(0.5 - v * 0.62, 0.001, 0.499), math.clamp(0.5 + v * 0.62, 0.501, 0.999)
	local soft = 0.1
	local out = if v >= 1 then 0 else 1
	sweep.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if a <= 0.001 then 0 else out), NumberSequenceKeypoint.new(math.max(a - soft, 0.0005), if a <= 0.001 then 0 else out), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(math.min(b + soft, 0.9995), if b >= 0.999 then 0 else out), NumberSequenceKeypoint.new(1, if b >= 0.999 then 0 else out) })
end)
-- la caméra descend regarder le papier dans ses mains, puis revient derrière lui
local EYE, AT = CFrame.new(0.2, 2.2, -0.35), Vector3.new(0.12, 0.2, -1.62)
local looking, blend, hidden = nil, 0, {}
local function stopLook()
	RunService:UnbindFromRenderStep("CarteVue")
	for p in hidden do p.LocalTransparencyModifier = 0 end
	table.clear(hidden)
	workspace.CurrentCamera.FieldOfView = 70
	blend = 0
end
function Carte.look(char)
	stopLook()
	local root, head = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Head")
	if not root or not head then return end
	looking = true
	local t = 0
	RunService:BindToRenderStep("CarteVue", Enum.RenderPriority.Camera.Value + 20, function(dt)
		if not root.Parent then return stopLook() end
		t += dt
		if looking then
			blend = if t < 0.4 then 0 else math.min(1, blend + dt / 0.6)
		else
			blend -= dt / 0.35
			if blend <= 0 then return stopLook() end
		end
		local k = blend * blend * (3 - 2 * blend)
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt((root.CFrame * EYE).Position, root.CFrame * AT), k)
		cam.FieldOfView = 70 - 10 * k
		-- sa tête est entre la caméra et la carte : elle s'efface, seulement pour lui
		local near = (cam.CFrame.Position - head.Position).Magnitude < 2.2 and blend > 0
		for _, p in char:GetChildren() do
			if p:IsA("BasePart") and (p == head or (p.Position - head.Position).Magnitude < 0.95) and p.Name ~= "Torso" then
				p.LocalTransparencyModifier = if near then 1 else 0
				hidden[p] = true
			end
		end
	end)
end
function Carte.leave() looking = false end
local beat
function Carte.open()
	if on then return end
	on, revealed = true, false
	player:SetAttribute("Reading", true)
	fit()
	gui.Enabled = true
	wave.Value = 0
	feet.Visible = false
	paper.ImageTransparency = 1
	TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 0.4 }):Play()
	TweenService:Create(paper, TweenInfo.new(0.2), { ImageTransparency = 0 }):Play()
	TweenService:Create(wave, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = 1 }):Play()
	Ping:FireServer(true)
	task.delay(0.6, function()
		if not on then return end
		revealed, feet.Visible = true, true
		beat = RunService.RenderStepped:Connect(function(dt)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then walk(player.UserId, root.Position.X, root.Position.Z, root.CFrame.LookVector.X, root.CFrame.LookVector.Z) end
			for _, w in walkers do stride(w, math.min(dt, 0.1)) end
		end)
	end)
end
function Carte.close()
	if not on then return end
	on, revealed = false, false
	Ping:FireServer(false)
	if beat then
		beat:Disconnect()
		beat = nil
	end
	player:SetAttribute("Reading", nil)
	dim.BackgroundTransparency = 1
	gui.Enabled = false
	for id, w in walkers do drop(w) end
	table.clear(walkers)
	for _, x in feet:GetChildren() do if x ~= side and x ~= places then x:Destroy() end end
end
return Carte
