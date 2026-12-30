-- Le sang, dessiné comme de l'encre : des formes franches, jamais une matière réaliste. Vu chez chaque joueur, rien n'est décidé ici.
-- Plaies qui coulent sur le corps, gouttes, taches au sol. Pour changer la couleur : INK.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Sang = { INK = Color3.fromRGB(116, 9, 14), DROP = Color3.fromRGB(86, 6, 11) }
local SPLAT, DRIP = "rbxassetid://74329763538108", "rbxassetid://130876263208937" -- quatre taches ; la même plaie à quatre moments
local STREAK = "rbxassetid://78954961740372"
local NS, NR, K = NumberSequence.new, NumberRange.new, NumberSequenceKeypoint.new
local QUART = { Vector2.new(0, 0), Vector2.new(0.5, 0), Vector2.new(0, 0.5), Vector2.new(0.5, 0.5) }
local HALF = Vector2.new(0.5, 0.5)
local SPOTS, LIFE = 56, 22 -- taches au sol en même temps, et leur durée
local rng = Random.new()

local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Blood", workspace

local function plate(size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, size
	return p
end
local function picture(parent, face, image)
	local d = Instance.new("Decal")
	d.Face, d.Texture, d.Color3, d.UVScale, d.Parent = face, image, Sang.INK, HALF, parent
	return d
end

---------------------------------------------------------------- les taches au sol
local spots, turn = {}, 0
local down = RaycastParams.new()
down.FilterType, down.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
-- size : largeur en studs ; grow : secondes pour s'étaler ; shape : 1 et 3 grandes flaques, 2 moyenne, 4 éclaboussure
function Sang.spot(at, size, grow, shape)
	local skip = CollectionService:GetTagged("Fighter")
	table.insert(skip, folder)
	for _, n in { "CutBodies", "SpellFX", "Smoke" } do table.insert(skip, workspace:FindFirstChild(n)) end
	down.FilterDescendantsInstances = skip
	local r = workspace:Raycast(at + Vector3.new(0, 0.5, 0), Vector3.new(0, -16, 0), down)
	if not r or r.Normal.Y < 0.3 then return end
	turn = turn % SPOTS + 1
	local s = spots[turn]
	if not s then
		local p = plate(Vector3.one)
		s = { p = p, d = picture(p, Enum.NormalId.Top, SPLAT) }
		p.Parent = folder
		spots[turn] = s
	end
	local mark = {}
	s.mark = mark
	if s.fade then s.fade:Cancel() end
	s.d.Transparency, s.d.UVOffset = 0.04, QUART[shape or rng:NextInteger(1, 4)]
	local side = if math.abs(r.Normal.X) > 0.9 then Vector3.zAxis else Vector3.xAxis
	local x = (side - r.Normal * side:Dot(r.Normal)).Unit
	-- chaque tache est un cheveu plus haut que la précédente : deux flaques l'une sur l'autre ne clignotent pas
	s.p.CFrame = CFrame.fromMatrix(r.Position + r.Normal * (0.012 + turn % 12 * 0.0025), x, r.Normal) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	s.p.Size = Vector3.new(size * 0.25, 0.01, size * 0.25)
	TweenService:Create(s.p, TweenInfo.new(grow, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size, 0.01, size) }):Play()
	task.delay(LIFE, function()
		if s.mark ~= mark then return end
		s.fade = TweenService:Create(s.d, TweenInfo.new(3), { Transparency = 1 })
		s.fade:Play()
	end)
end

---------------------------------------------------------------- les gouttes
local function drops(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence = STREAK, ColorSequence.new(Sang.DROP), 0, 1
	e.Orientation, e.Lifetime, e.Speed, e.SpreadAngle = Enum.ParticleOrientation.VelocityParallel, NR(0.35, 0.8), NR(6, 19), Vector2.new(32, 32)
	e.Acceleration, e.Size, e.Squash, e.Transparency, e.Enabled = Vector3.new(0, -64, 0), NS({ K(0, 0.34), K(1, 0.14) }), NS(0.15), NS({ K(0, 0), K(0.85, 0), K(1, 1) }), false
	e.EmissionDirection = Enum.NormalId.Front
	for k, v in props or {} do e[k] = v end
	e.Parent = parent
	return e
end
local function clots(parent, props) -- des paquets plus gros, dessinés comme les taches
	local all = { Texture = SPLAT, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookFramerate = NR(0), FlipbookStartRandom = true,
		Orientation = Enum.ParticleOrientation.FacingCamera, Rotation = NR(0, 360), Size = NS({ K(0, 0.35), K(0.3, 1), K(1, 0.6) }), Squash = NS(0), Speed = NR(3, 11), Lifetime = NR(0.3, 0.6) }
	for k, v in props or {} do all[k] = v end
	return drops(parent, all)
end
local jets, ji = {}, 0
function Sang.spray(at, way, n)
	ji = ji % 6 + 1
	local j = jets[ji]
	if not j then
		local p = plate(Vector3.one * 0.2)
		p.Parent = folder
		j = { p = p, a = drops(p), b = clots(p) }
		jets[ji] = j
	end
	j.p.CFrame = CFrame.lookAlong(at, way)
	j.a:Emit(n)
	j.b:Emit(n // 5)
end
-- une coupure qui coule : posée sur une pièce, forte au début, puis goutte à goutte. Rend de quoi l'arrêter
function Sang.leak(part, at, way, time, strong)
	local a = Instance.new("Attachment")
	a.CFrame, a.Parent = CFrame.lookAlong(at, way), part
	local e = drops(a, { Speed = NR(2, 7), SpreadAngle = Vector2.new(48, 48), Acceleration = Vector3.new(0, -46, 0), Enabled = true })
	local began, on = os.clock(), true
	task.spawn(function()
		while on and a.Parent do
			local x = (os.clock() - began) / time
			if x >= 1 then break end
			e.Rate = strong * (1 - x) ^ 2 + 3
			task.wait(0.1)
		end
		e.Enabled = false
	end)
	return function() on = false end
end

---------------------------------------------------------------- les coulures sur un corps, ou sur un morceau
-- quatre dessins de la même plaie, de plus en plus longs : le sang descend vraiment
local STAGE = { 0, 0.3, 1.1, 2.4 }
local flows = {} -- [plaque] = coulure en cours
-- follow : rend la place de la plaque, à chaque image ; mirror : la plaie penche de l'autre côté
function Sang.flow(follow, size, faces, mirror)
	local p = plate(size)
	local f = { p = p, follow = follow, t = 0, pics = {} }
	for i, face in faces do
		f.pics[i] = { d = picture(p, face, DRIP), flip = if i % 2 == 0 then not mirror else mirror }
	end
	p.CFrame, p.Parent = follow() or CFrame.new(0, -500, 0), folder
	flows[p] = f
	return f
end
local function drawFlow(f)
	local stage = 1
	for i, t in STAGE do if f.t >= t then stage = i end end
	if stage == f.stage then return end
	f.stage = stage
	for _, x in f.pics do
		local q = QUART[stage]
		x.d.UVScale = if x.flip then Vector2.new(-0.5, 0.5) else HALF
		x.d.UVOffset = if x.flip then q + Vector2.new(0.5, 0) else q
	end
end
function Sang.dry(f) f.gone = f.gone or f.t end

---------------------------------------------------------------- les plaies de Sectumsempra
local hurt = {} -- [personnage] = { plaies }
-- une lame vient de le traverser. La plaie se montre quand le serveur confirme (attribut Bleed, ou mort)
function Sang.slash(char, dir, tilt)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local h = hurt[char] or { list = {}, wait = {}, at = torso.Position, next = 0 }
	hurt[char] = h
	h.wait[if tilt > 0 then 1 else 2] = { t = os.clock(), front = dir:Dot(torso.CFrame.LookVector) < 0, dir = dir }
end
local function open(char, h, side, w)
	local torso = char:FindFirstChild("Torso")
	if not torso or h.list[side] then return end
	local deep = if char:GetAttribute("Coat") then 1.5 else 1.07
	h.list[side] = Sang.flow(function() return torso.Parent and torso.CFrame end, Vector3.new(2.03, 2.06, deep + side * 0.006), { if w.front then Enum.NormalId.Front else Enum.NormalId.Back }, (side == 1) == w.front)
	Sang.spray(torso.Position - w.dir * 0.6 + Vector3.new(0, 0.3, 0), (-w.dir + Vector3.new(0, 0.35, 0)).Unit, 34)
	Sang.spot(torso.Position + w.dir * 1.6, rng:NextNumber(2.2, 3), 0.2, if side == 1 then 2 else 4)
end

task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({ SPLAT, DRIP }) end)
function Sang.step(dt)
	for p, f in flows do
		local cf = f.follow()
		f.t += dt
		local fade = if f.gone then (f.t - f.gone) / 1.4 else 0
		if not cf or fade >= 1 then
			flows[p] = nil
			p:Destroy()
			continue
		end
		p.CFrame = cf
		drawFlow(f)
		if fade > 0 then for _, x in f.pics do x.d.Transparency = fade end end
	end
	local now = os.clock()
	for char, h in hurt do
		local torso = char:FindFirstChild("Torso")
		if not char.Parent or not torso then
			hurt[char] = nil
			continue
		end
		local dead, bleeding = char:GetAttribute("Slain"), char:GetAttribute("Bleed")
		for side, w in h.wait do
			if bleeding or dead == "Slain" then
				open(char, h, side, w)
				h.wait[side] = nil
			elseif now - w.t > 0.8 then
				h.wait[side] = nil
			end
		end
		if dead then
			-- mort de ses blessures : la flaque s'agrandit sous lui
			if not h.pool and next(h.list) then
				h.pool = true
				task.delay(0.9, function() if torso.Parent then Sang.spot(torso.Position, 5.2, 7, 1) end end)
			end
			if dead ~= "Slain" then for _, f in h.list do Sang.dry(f) end end -- effacé ou coupé en deux : la plaque ne suit plus rien de bon
		elseif bleeding then
			-- il laisse une trace : une goutte tous les deux ou trois pas
			if (torso.Position - h.at).Magnitude > 2.4 or now > h.next then
				h.at, h.next = torso.Position, now + 1.2
				Sang.spot(torso.Position + Vector3.new(rng:NextNumber(-0.6, 0.6), -1, rng:NextNumber(-0.6, 0.6)), rng:NextNumber(0.8, 1.9), 0.12, if rng:NextNumber() < 0.65 then 2 else 4)
			end
		elseif next(h.list) then
			for side, f in h.list do
				if f.t > 9 then -- la plaie est refermée, le tissu reste taché un moment
					Sang.dry(f)
					h.list[side] = nil
				end
			end
		elseif not next(h.wait) then
			hurt[char] = nil
		end
	end
end
return Sang
