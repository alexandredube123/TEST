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
local STEP, SIDE, LIFE = 9, 3, 4 -- écart entre deux pas, écart gauche-droite, durée d'une trace (s)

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
local walkers = {} -- [UserId] = { at, last, left, label, row, name }
local on, revealed = false, false
local function name(p)
	local first, family = p:GetAttribute("FirstName"), p:GetAttribute("Family")
	return if first and family then first .. " " .. family else p.DisplayName
end
local function mark(at, angle, left, colour)
	local p = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.round(at.X) * k, math.round(at.Y) * k), Size = UDim2.fromOffset(5 * k, 12 * k), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(if left then 622 else 630, 0), ImageRectSize = Vector2.new(5, 12), ResampleMode = Enum.ResamplerMode.Pixelated, Rotation = math.deg(angle), ZIndex = 1 }, feet)
	if colour then p.ImageColor3 = colour end
	return p
end
local function drop(w)
	for _, x in { w.label, w.row, w.a, w.b } do x:Destroy() end
end
local function walk(id, x, z)
	local at, inside = onMap(x, z)
	local p = Players:GetPlayerByUserId(id)
	local w = walkers[id]
	if not inside or not p then
		if w then
			drop(w)
			walkers[id] = nil
		end
		return
	end
	local mine = p == player
	local mate = not mine and p:GetAttribute("Party") ~= nil and p:GetAttribute("Party") == player:GetAttribute("Party")
	local tone = if mine then RED elseif mate then GREEN else INK
	if not w then
		local label = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Image = SHEET, ImageRectOffset = Vector2.new(if mine then 706 elseif mate then 664 else 622, 60), ImageRectSize = Vector2.new(38, 13), ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(6, 5, 32, 8), SliceScale = k, ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = 3 }, feet)
		local str = name(p)
		local t = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = FONT, Text = str, TextColor3 = Color3.fromRGB(240, 226, 198), TextScaled = true }, label)
		new("UIPadding", { PaddingLeft = UDim.new(0, 5 * k), PaddingRight = UDim.new(0, 5 * k), PaddingTop = UDim.new(0, 2 * k), PaddingBottom = UDim.new(0, 2 * k) }, label)
		label.Size = UDim2.fromOffset((#str * 4 + 12) * k, 13 * k)
		w = { at = at, last = at, left = true, angle = 0, label = label, order = if mine then 0 else 1 }
		w.a, w.b = mark(at, 0, true), mark(at, 0, false) -- les deux pieds, là où il est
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
	local move = at - w.last
	if move.Magnitude > 60 then
		w.last = at -- téléporté : pas de traces entre les deux
	elseif move.Magnitude >= STEP then
		w.angle = math.atan2(move.X, -move.Y)
		local across = Vector2.new(math.cos(w.angle), math.sin(w.angle)) * SIDE
		for i = 1, move.Magnitude // STEP do
			w.last += move.Unit * STEP
			w.left = not w.left
			local print = mark(w.last + across * (if w.left then -1 else 1), w.angle, w.left)
			TweenService:Create(print, TweenInfo.new(LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
			task.delay(LIFE, print.Destroy, print)
		end
	end
	local across = Vector2.new(math.cos(w.angle), math.sin(w.angle)) * SIDE
	for foot, s in { [w.a] = -1, [w.b] = 1 } do
		local f = at + across * s
		foot.Position, foot.Rotation = UDim2.fromOffset(math.round(f.X * k), math.round(f.Y * k)), math.deg(w.angle)
	end
	w.label.Position = UDim2.fromOffset(math.round(at.X * k), math.round((at.Y + 8) * k))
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
	for i = 1, #all, 3 do
		seen[all[i]] = true
		if all[i] ~= player.UserId then walk(all[i], all[i + 1], all[i + 2]) end
	end
	for id, w in walkers do
		if not seen[id] then
			drop(w)
			walkers[id] = nil
		end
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
		local wait = 0
		beat = RunService.Heartbeat:Connect(function(dt)
			wait -= dt
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if wait > 0 or not root then return end
			wait = 0.1
			walk(player.UserId, root.Position.X, root.Position.Z)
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
