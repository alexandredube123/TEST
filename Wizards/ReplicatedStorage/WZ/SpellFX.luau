-- Visuel des sorts (client). Tout est recyclé : aucune création d'instance pendant le combat.
-- Pour changer une image : modifie TEX, rien d'autre.
local Cfg = require(script.Parent.Config)
local Son = require(script.Parent:WaitForChild("Son"))
local Folie = require(script.Parent:WaitForChild("Folie"))
local Sang = require(script.Parent:WaitForChild("Sang"))
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local function id(n) return "rbxassetid://" .. n end
local TEX = {
	glow = id(128526074931596),
	bolt = id(85424295859100), -- planche 4x4 : l'éclair du sort, la pointe vers le haut
	smoke = id(74389794139381), -- planche 4x4
	burst = id(86565982224031), -- planche 4x4
	arcs = id(77349530181954), -- planche 4x4
	ring = id(124506952842013),
	spark = id(78954961740372),
	blade = id(109872090779544), -- fil brillant, en longueur
}
local COLOR = {
	own = Color3.fromRGB(40, 200, 182),
	foe = Color3.fromRGB(255, 88, 18),
	parry = Color3.fromRGB(255, 206, 122),
}
local WHITE = Color3.new(1, 1, 1)
local AWAY = CFrame.new(0, -5000, 0)
local rng = Random.new()
local NS, NR, K, CS = NumberSequence.new, NumberRange.new, NumberSequenceKeypoint.new, ColorSequence.new

local folder = Instance.new("Folder")
folder.Name = "SpellFX"
folder.Parent = workspace

local function part(size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size, p.CFrame = 1, size, AWAY
	p.Parent = folder
	return p
end
local function new(class, parent, props)
	local i = Instance.new(class)
	for k, v in props do i[k] = v end
	i.Parent = parent
	return i
end
local function emitter(p, props)
	props.Enabled = false
	return new("ParticleEmitter", p, props)
end
local function sheet(props)
	props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	props.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	return props
end

-- ---------- projectiles ----------
local free = {}
local function newShot()
	local core = part(Vector3.one * 0.2)
	local mid = new("Attachment", core, {}) -- milieu de l'image : la pointe de l'éclair tombe sur le centre du sort
	return {
		core = core, mid = mid,
		-- l'éclair animé : une seule particule, qui vole à la même vitesse que le sort (c'est sa vitesse qui l'oriente)
		bolt = emitter(mid, {
			Texture = TEX.bolt, Lifetime = NR(3), EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.zero,
			Orientation = Enum.ParticleOrientation.VelocityParallel, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop,
			FlipbookFramerate = NR(24), Rotation = NR(-90), FlipbookStartRandom = true, LightEmission = 1, LightInfluence = 0, ZOffset = 0.3,
		}),
		glow = emitter(core, {
			Texture = TEX.glow, LockedToPart = true, Rate = 26, Lifetime = NR(0.07, 0.1), Speed = NR(0), Rotation = NR(0, 360),
			LightEmission = 1, LightInfluence = 0, ZOffset = 0.6, Transparency = NS(0.45),
		}),
		smoke = emitter(core, sheet({
			Texture = TEX.smoke, Rate = 22, Lifetime = NR(0.4, 0.7), Speed = NR(0.2, 1.6), SpreadAngle = Vector2.new(180, 180), Drag = 2,
			Rotation = NR(0, 360), RotSpeed = NR(-50, 50), LightEmission = 0.12, LightInfluence = 0.6,
			Transparency = NS({ K(0, 0.75), K(0.15, 0.45), K(1, 1) }), ZOffset = -0.4,
		})),
		ember = emitter(core, {
			Texture = TEX.spark, Rate = 26, Lifetime = NR(0.16, 0.42), Speed = NR(3, 10), SpreadAngle = Vector2.new(180, 180), Drag = 4,
			Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 1, LightInfluence = 0,
			Size = NS({ K(0, 0.5), K(1, 0) }), Squash = NS(0.8),
		}),
		light = new("PointLight", core, { Range = 11, Brightness = 1.6, Shadows = false, Enabled = false }),
	}
end
for _ = 1, 16 do table.insert(free, newShot()) end

-- ---------- lames (Sectumsempra) : un arc fin fait de deux rubans, toujours face à la caméra, avec une ombre derrière
local blades = {}
local function newBlade()
	local core = part(Vector3.one * 0.2)
	local v = { core = core, beams = {} }
	local function ribbon(back, width, tex, color, light, clear, z)
		for _, side in { 1, -1 } do
			local a = new("Attachment", core, { CFrame = if side == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0) })
			local b = new("Attachment", core, {})
			local beam = new("Beam", core, {
				Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 14, Texture = tex, TextureMode = Enum.TextureMode.Stretch,
				Color = CS(color), LightEmission = light, LightInfluence = 0, Brightness = if light > 0.5 then 2 else 1, Transparency = clear, ZOffset = z, Enabled = false,
			})
			table.insert(v.beams, { beam = beam, a = a, b = b, side = side, back = back, width = width, turn = a.CFrame.Rotation, clear = clear, color = color, light = light })
		end
	end
	ribbon(0.5, 1.7, TEX.blade, Color3.fromRGB(10, 12, 16), 0, NS({ K(0, 0.25), K(0.7, 0.5), K(1, 1) }), -0.2)
	ribbon(0.12, 0.8, TEX.blade, Color3.fromRGB(150, 176, 196), 0.8, NS({ K(0, 0.35), K(1, 0.75) }), 0)
	ribbon(0, 0.3, TEX.blade, Color3.fromRGB(240, 246, 250), 1, NS({ K(0, 0), K(0.8, 0.1), K(1, 0.6) }), 0.2)
	v.light = new("PointLight", core, { Range = 9, Brightness = 0.7, Shadows = false, Enabled = false, Color = Color3.fromRGB(200, 216, 228) })
	return v
end
for _ = 1, 4 do table.insert(blades, newBlade()) end
-- w : largeur ; k : 1 = arc de face qui vole, 0 = trait droit posé sur un corps
local function shape(v, w, k, thick)
	for _, r in v.beams do
		r.a.CFrame = CFrame.new(0, 0, r.back * k) * r.turn
		r.b.CFrame = CFrame.new(r.side * w / 2, 0, (0.34 * w + r.back) * k) * CFrame.Angles(0, -r.side * 1.05 * k + (if r.side == 1 then 0 else math.pi), 0)
		r.beam.CurveSize0, r.beam.CurveSize1 = w * 0.24, w * 0.18
		r.beam.Width0, r.beam.Width1 = r.width * thick, 0
	end
end
local function bladeTone(v, dark, tint) -- la folie du lanceur noircit les lames ; tint : la couleur du sort (Secarer)
	for _, r in v.beams do
		r.beam.Color, r.beam.LightEmission = CS((if tint then r.color:Lerp(tint, if r.light >= 1 then 0.35 else 0.9) else r.color):Lerp(Folie.BLACK, dark * 0.95)), r.light * (1 - dark)
	end
	v.light.Color = tint or Color3.fromRGB(200, 216, 228)
	v.light.Brightness = 0.7 * (1 - dark)
end
local function bladeOn(v, on)
	for _, r in v.beams do r.beam.Enabled = on end
	v.light.Enabled = on
end

local M = {}
local stepShields, stepLamps
local live = {}
local cuts = {} -- traits laissés un instant sur un corps coupé
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- dark : 0 = lumière, 1 = magie noire. Une lumière noire n'existe pas : l'image cesse de briller et devient de l'encre
local function paint(v, c, s, dark)
	local hot = c:Lerp(WHITE, 0.1 * (1 - dark))
	v.dark = dark
	v.bolt.LightEmission, v.glow.LightEmission, v.ember.LightEmission = 1 - dark, 1 - dark, 1 - dark
	v.light.Brightness = 1.6 * (1 - 0.9 * dark)
	v.glow.Transparency = NS(0.45 - 0.2 * dark)
	local w = 2.1 + s * 3.8 -- taille de l'image ; l'éclair en occupe les deux tiers
	v.mid.Position = Vector3.new(0, 0, w * 0.52)
	v.bolt.Color, v.bolt.Brightness = CS(c:Lerp(WHITE, 0.25 * (1 - dark))), 1.6
	v.bolt.Size = NS({ K(0, w * 0.25), K(0.02, w), K(1, w) })
	v.glow.Color, v.glow.Size, v.glow.Brightness = CS(hot), NS(s * 3.6), 0.8
	v.smoke.Color, v.smoke.Size = CS(c:Lerp(Color3.fromRGB(70, 74, 80), 0.72 * (1 - dark)), Color3.fromRGB(34, 36, 40):Lerp(Folie.BLACK, dark)), NS({ K(0, s * 1.6), K(1, s * 4.6) })
	v.ember.Color, v.ember.Brightness = CS(hot, c), 1.4
	v.light.Color = c
end
local function toggle(v, on)
	for _, k in { "glow", "smoke", "ember", "light" } do v[k].Enabled = on end
	v.bolt:Clear()
end
local function release(key)
	local p = live[key]
	if not p then return end
	live[key] = nil
	if p.blade then
		bladeOn(p.v, false)
		p.v.core.CFrame = AWAY
		table.insert(blades, p.v)
		return
	end
	toggle(p.v, false)
	task.delay(0.9, function()
		p.v.core.CFrame = AWAY
		table.insert(free, p.v)
	end)
end

-- le son d'un sort qui touche un ennemi (dans un mur : rien)
local LANDED = { Disarm = "ExarmoHit", Sectum = "SectumHit" }
local NOISE = { Parry = { "Parry", 1 } }
function M.shot(key, idx, pos, dir, speed, char, mine, parried, n)
	if live[key] then release(key) end
	local m = Cfg.M1[idx]
	if not parried and (n or 1) == 1 then Son.Cue("Shot", pos) end
	local tone, dark = Folie.shade(char, m.color)
	if parried then tone, dark = COLOR.parry, 0 end
	if m.blade then
		local v = table.remove(blades) or newBlade()
		bladeTone(v, dark, if m.kill then m.color else nil)
		local tilt = math.rad(m.blade.tilt[n or 1] or 0)
		shape(v, 1.4, 1, 1)
		v.core.CFrame = CFrame.lookAlong(pos, dir) * CFrame.Angles(0, 0, tilt)
		bladeOn(v, true)
		live[key] = { v = v, pos = pos, dir = dir, speed = speed or m.speed, char = char, t = os.clock(), blade = m.blade, kill = m.kill, tilt = tilt, life = m.life }
		return
	end
	local v = table.remove(free) or newShot()
	paint(v, tone or (if mine then COLOR.own else COLOR.foe), m.size, dark)
	v.core.CFrame = CFrame.lookAlong(pos, dir)
	toggle(v, true)
	speed = speed or m.speed
	v.smoke.Rate = if m.heavy then 60 else 22
	v.ember.Rate = if m.heavy then 90 else 26
	v.light.Range = if m.heavy then 26 else 11
	v.bolt.Speed = NR(speed)
	v.bolt:Emit(1)
	live[key] = { v = v, pos = pos, dir = dir, speed = speed, char = char, t = os.clock(), heavy = m.heavy, wake = 0 }
end

-- baguette arrachée : elle vole en tournant, tombe au sol, puis revient dans la main
local flights = {}
function M.disarm(char, dir, duration)
	local wand = char:FindFirstChild("Wand")
	if not wand then return end
	local p = wand:Clone()
	for _, x in p:GetChildren() do
		if x:IsA("JointInstance") or x:IsA("WeldConstraint") then x:Destroy() end
	end
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = "LostWand", true, false, false, false, 0
	p.Parent = folder
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
	table.insert(flights, {
		p = p, char = char, wand = wand, t = os.clock(), duration = duration, pos = wand.Position, turn = wand.CFrame.Rotation,
		v = dir * Vector3.new(1, 0, 1) * 15 + Vector3.new(0, 34, 0) + side * rng:NextNumber(-7, 7), spin = side * -17 + Vector3.new(0, rng:NextNumber(-5, 5), 0),
	})
	M.impact(wand.Position, Vector3.yAxis, "Disarm", Cfg.Spells.Disarm.color)
end

-- ---------- Crucio : un lien de foudre rouge, de la baguette au corps, qui change de forme sans arrêt
local links, spare = {}, {}
local JOINTS = 9
local function newLink()
	local core = part(Vector3.one * 0.2)
	core.CFrame = CFrame.identity
	local l = { core = core, at = {}, beams = {} }
	for s = 1, 2 do -- deux éclairs
		l.at[s] = {}
		for i = 1, JOINTS do l.at[s][i] = new("Attachment", core, {}) end
		for i = 1, JOINTS - 1 do
			for k, w in { 0.62, 0.13 } do
				table.insert(l.beams, new("Beam", core, {
					Attachment0 = l.at[s][i], Attachment1 = l.at[s][i + 1], FaceCamera = true, Segments = 1, Width0 = w / s, Width1 = w / s, Texture = TEX.blade,
					TextureMode = Enum.TextureMode.Stretch, LightEmission = 1, LightInfluence = 0, Brightness = if k == 1 then 1.4 else 2.4, Enabled = false,
					Color = CS(if k == 1 then Color3.fromRGB(190, 8, 30) else Color3.fromRGB(255, 150, 150)), Transparency = NS(if k == 1 then 0.35 else 0.1),
				}))
			end
		end
	end
	return l
end
spare[1] = newLink()
-- couleur d'un lien : halo coloré, coeur presque blanc
local function tint(l, c, soft)
	for i, b in l.beams do
		b.Color = CS(if i % 2 == 1 then c else c:Lerp(WHITE, 0.6))
		if i % 2 == 1 then b.Transparency = NS(soft or 0.35) end
	end
end
local function tipOf(char)
	local w = char:FindFirstChild("Wand")
	local tip = w and w:FindFirstChild("Tip")
	return tip and tip.WorldPosition
end
function M.hold(caster, victim)
	M.unhold(caster)
	local l = table.remove(spare) or newLink()
	l.victim, l.next, l.flash = victim, 0, 0
	tint(l, Color3.fromRGB(190, 8, 30))
	for _, b in l.beams do b.Enabled = true end
	links[caster] = l
	local torso = victim:FindFirstChild("Torso")
	l.hum = torso and Son.Hold("CrucioHold", torso)
end
function M.unhold(caster)
	local l = links[caster]
	if not l then return end
	links[caster] = nil
	if l.hum then l.hum() end
	l.hum = nil
	for _, b in l.beams do b.Enabled = false end
	table.insert(spare, l)
end
-- éclair en zigzag entre deux points
local function zigzag(l, a, b, thin, bow) -- bow : point vers lequel le fil se courbe
	local way = b - a
	if way.Magnitude < 0.05 then way = Vector3.yAxis * 0.05 end
	local cf = CFrame.lookAlong(a, way)
	for s, list in l.at do
		for i, at in list do
			local x = (i - 1) / (JOINTS - 1)
			local wide = math.sin(math.pi * x) * (0.18 + 0.018 * way.Magnitude) * (if s == 2 then 1.6 else 1) * thin
			local on = if bow then a:Lerp(bow, x):Lerp(bow:Lerp(b, x), x) else a + way * x
			at.WorldPosition = on + cf.RightVector * rng:NextNumber(-wide, wide) + cf.UpVector * rng:NextNumber(-wide, wide)
		end
	end
end
-- épaisseur d'un lien : 1 = normale ; tendu, il s'amincit
local function girth(l, k)
	for i, z in l.beams do
		local w = (if i % 2 == 1 then 0.62 else 0.13) / (if i <= #l.beams / 2 then 1 else 2) * k
		z.Width0, z.Width1 = w, w
	end
end

-- ---------- clash : deux éclairs qui se poussent, et une boule de lumière là où ils se touchent
local duels, snaps = {}, {}
function M.clash(key, a, b, idxA, idxB)
	local d = { a = a, b = b, x = 0.5, show = 0.5, next = 0, flash = 0, kick = 0, la = table.remove(spare) or newLink(), lb = table.remove(spare) or newLink() }
	d.ca, d.cb = Cfg.M1[idxA].color or COLOR.own, Cfg.M1[idxB].color or COLOR.foe
	tint(d.la, d.ca, 0.78) tint(d.lb, d.cb, 0.78)
	for _, l in { d.la, d.lb } do for _, z in l.beams do z.Enabled = true end end
	duels[key] = d
	return d
end
function M.push(key, x, good)
	local d = duels[key]
	if not d then return end
	d.x = math.clamp(x, 0, 1)
	d.kick = if good then 1 else 0.3
end
function M.unclash(key, winner, loser)
	local d = duels[key]
	if not d then return end
	duels[key] = nil
	for _, l in { d.la, d.lb } do
		for _, z in l.beams do z.Enabled = false end
		girth(l, 1)
		table.insert(spare, l)
	end
	local body = loser and loser:FindFirstChild("Torso")
	if body then
		local from = winner:FindFirstChild("Torso")
		M.impact(body.Position, from and (from.Position - body.Position).Unit or Vector3.yAxis, "Heavy", if winner == d.a then d.ca else d.cb)
	elseif d.at then
		M.impact(d.at, Vector3.yAxis, "Disarm", WHITE)
	end
end
-- trop tendus, les deux fils cassent : chaque bout fouette l'air et s'éteint
function M.snap(key, across)
	local d = duels[key]
	if not d then return end
	duels[key] = nil
	local p = d.at or d.a:GetPivot().Position:Lerp(d.b:GetPivot().Position, 0.5)
	for i, l in { d.la, d.lb } do
		local char = if i == 1 then d.a else d.b
		local tip = tipOf(char) or p
		table.insert(snaps, { l = l, char = char, p = p, t = os.clock(), v = across.Unit * 30 + (tip - p) * 2.6 + Vector3.new(0, 9, 0) })
	end
	for _, c in { d.ca, d.cb } do M.impact(p, across.Unit, "Disarm", c) end
	M.impact(p, Vector3.yAxis, "Ready", WHITE)
end
local function stepSnaps(now, dt)
	for i = #snaps, 1, -1 do
		local s = snaps[i]
		local x = (now - s.t) / 0.34
		local tip = tipOf(s.char)
		if x >= 1 or not tip then
			for _, z in s.l.beams do z.Enabled = false end
			girth(s.l, 1)
			table.insert(spare, s.l)
			table.remove(snaps, i)
			continue
		end
		s.v += Vector3.new(0, -46, 0) * dt
		s.p = (s.p + s.v * dt):Lerp(tip, 1 - math.exp(-7 * x * dt))
		girth(s.l, (1 - x) ^ 0.7)
		zigzag(s.l, tip, s.p, 2.6, tip:Lerp(s.p, 0.5) + Vector3.new(0, 2.4 * math.sin(x * 9), 0))
	end
end
local function pullOf(char) return char:GetAttribute("PullLocal") or char:GetAttribute("Pull") or 0 end
local function stepDuels(now, dt)
	stepSnaps(now, dt)
	for key, d in duels do
		local a, b = tipOf(d.a), tipOf(d.b)
		if not a or not b or not d.a.Parent or not d.b.Parent then
			M.unclash(key)
			continue
		end
		d.show += (d.x - d.show) * (1 - math.exp(-9 * dt))
		d.kick *= math.exp(-5 * dt)
		-- la souris tire le point de rencontre sur le côté : un ressort un peu mou, qui tremble quand il est près de casser
		local want = math.clamp(pullOf(d.a) - pullOf(d.b), -1.15, 1.15) -- ils se font face : leur droite est opposée
		d.bendV = ((d.bendV or 0) + (want - (d.bend or 0)) * 420 * dt) * math.exp(-24 * dt)
		d.bend = (d.bend or 0) + d.bendV * dt
		local tense = math.min(math.abs(d.bend), 1)
		if now < d.next then continue end
		d.next = now + 0.033
		local p = a:Lerp(b, 0.06 + 0.88 * d.show) + Vector3.new(0, rng:NextNumber(-0.12, 0.12), 0)
		local way = b - a
		local across = way:Cross(Vector3.yAxis)
		across = if across.Magnitude > 0.1 then across.Unit else Vector3.xAxis -- la droite de « a »
		local far = math.min(2.2 + 0.2 * way.Magnitude, 7.5) * d.bend
		p += across * far + Vector3.new(0, 0.9 * tense + rng:NextNumber(-0.3, 0.3) * tense ^ 3, 0)
		d.at = p
		local thin = 1 + d.kick + 1.5 * tense ^ 3
		for i, l in { d.la, d.lb } do
			local from = if i == 1 then a else b
			zigzag(l, from, p, thin, from:Lerp(p, 0.55) - across * far * 0.2)
			girth(l, (1 - 0.5 * tense) * (if tense > 0.7 and rng:NextNumber() < (tense - 0.6) * 0.8 then 0.25 else 1)) -- il s'amincit, puis grésille juste avant de casser
		end
		if now > d.flash then
			d.flash = now + 0.09 - 0.05 * tense
			M.impact(p, if rng:NextNumber() < 0.5 then (a - p).Unit else (b - p).Unit, "Clash", if rng:NextNumber() < 0.5 then d.ca else d.cb)
		end
	end
end

-- ---------- critique : la lumière se ramasse au bout de la baguette, puis un éclat juste avant le départ
local charges, rests = {}, {}
local function newCharge()
	local core = part(Vector3.one * 0.2)
	return {
		core = core,
		glow = emitter(core, { Texture = TEX.glow, LockedToPart = true, Rate = 34, Lifetime = NR(0.06, 0.09), Speed = NR(0), Rotation = NR(0, 360), LightEmission = 1, LightInfluence = 0, ZOffset = 0.7, Transparency = NS(0.35) }),
		pull = emitter(core, { Texture = TEX.spark, LockedToPart = true, Rate = 46, Lifetime = NR(0.2, 0.3), Speed = NR(-11, -7), Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, SpreadAngle = Vector2.zero,
			Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 1, LightInfluence = 0, Size = NS({ K(0, 0.1), K(1, 0.55) }), Squash = NS(1), Transparency = NS({ K(0, 1), K(0.4, 0.2), K(1, 0.6) }) }),
		light = new("PointLight", core, { Range = 12, Brightness = 0, Shadows = false, Enabled = false }),
	}
end
for i = 1, 3 do rests[i] = newCharge() end
function M.charge(char, time, color)
	for v in charges do if v.char == char then v.till = 0 end end
	local v = table.remove(rests) or newCharge()
	local c = color or Cfg.Spells.Critical.color
	v.color = c
	v.glow.Color, v.pull.Color, v.light.Color = CS(c), CS(c), c
	v.glow.Enabled, v.pull.Enabled, v.light.Enabled = true, true, true
	v.t, v.time, v.till, v.stun, v.char, v.flash = os.clock(), time, os.clock() + time, char:GetAttribute("Stun"), char, false
	charges[v] = v
end
local function stepCharges(now)
	for v in charges do
		local tip = tipOf(v.char)
		local x = (now - v.t) / v.time
		if not tip or now > v.till or v.char:GetAttribute("Stun") ~= v.stun then
			charges[v] = nil
			v.glow.Enabled, v.pull.Enabled, v.light.Enabled = false, false, false
			task.delay(0.35, function()
				v.core.CFrame = AWAY
				table.insert(rests, v)
			end)
			continue
		end
		v.core.CFrame = CFrame.new(tip)
		v.glow.Size = NS(0.5 + 2.4 * x * x)
		v.light.Brightness = 0.4 + 2.6 * x
		if x > 0.8 and not v.flash then
			v.flash = true
			M.impact(tip, Vector3.yAxis, "Ready", v.color)
		end
	end
end

local function stepLinks(now)
	for caster, l in links do
		local a, body = tipOf(caster), l.victim:FindFirstChild("Torso")
		if not a or not body or not caster.Parent then
			M.unhold(caster)
			continue
		end
		if now < l.next then continue end
		l.next = now + 0.035
		local b = body.Position + Vector3.new(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.7, 0.9), 0)
		local way = b - a
		local cf = CFrame.lookAlong(a, way)
		for s, list in l.at do
			for i, at in list do
				local x = (i - 1) / (JOINTS - 1)
				local wide = math.sin(math.pi * x) * (0.25 + 0.022 * way.Magnitude) * (if s == 2 then 1.7 else 1)
				at.WorldPosition = a + way * x + cf.RightVector * rng:NextNumber(-wide, wide) + cf.UpVector * rng:NextNumber(-wide, wide)
			end
		end
		if now > l.flash then
			l.flash = now + 0.16
			M.impact(b, -way.Unit, "Curse", Color3.fromRGB(200, 12, 34))
		end
	end
end

-- ---------- la plaie : des gouttes sombres, plus nombreuses quand la victime court
local wounds = {}
local function watch(char)
	local function change()
		local level = char:GetAttribute("Bleed")
		local torso = char:FindFirstChild("Torso")
		if level and torso and not wounds[char] then
			local at = new("Attachment", torso, { Position = Vector3.new(0, 0.2, -0.4) })
			wounds[char] = { at = at, drops = new("ParticleEmitter", at, {
				Texture = TEX.spark, Color = CS(Sang.INK), LightEmission = 0, LightInfluence = 0.6, Lifetime = NR(0.35, 0.7), Speed = NR(1, 4),
				SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -38, 0), Size = NS({ K(0, 0.34), K(1, 0.12) }), Squash = NS(0.5),
				Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = NS(0.05), Rate = 4,
			}) }
		elseif not level and wounds[char] then
			local w = wounds[char]
			wounds[char] = nil
			w.drops.Enabled = false
			task.delay(1, function() w.at:Destroy() end)
		end
	end
	char:GetAttributeChangedSignal("Bleed"):Connect(change)
	char.Destroying:Once(function() wounds[char] = nil end)
	change()
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watch, c) end
local function stepWounds()
	for char, w in wounds do
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then w.drops.Rate = (3 + root.AssemblyLinearVelocity.Magnitude * 1.3) * (char:GetAttribute("Bleed") or 1) end
	end
end

-- ---------- Protego : un dôme de verre devant le sorcier. Il s'ouvre d'un coup, s'allume là où il est touché, et éclate quand il se brise
local domes = {}
local DOME = script.Parent:FindFirstChild("ShieldDome")
local PALE = Cfg.Spells.Protego.color
local function watchShield(char)
	local function change()
		local d = domes[char]
		if char:GetAttribute("Shield") then
			if d then d.gone = nil return end
			local root = char:FindFirstChild("HumanoidRootPart")
			if not DOME or not root then return end
			local p = DOME:Clone()
			p.Parent = folder
			local q = p:Clone() -- la face intérieure, plus discrète
			q.Parent = folder
			domes[char] = { p = p, q = q, root = root, t = os.clock(), hit = 0, light = new("PointLight", p, { Range = 14, Brightness = 0.9, Color = PALE, Shadows = false }) }
			M.impact(root.Position + root.CFrame.LookVector * 2.2, root.CFrame.LookVector, "Ready", PALE)
		elseif d then
			d.gone = d.gone or os.clock()
		end
	end
	char:GetAttributeChangedSignal("Shield"):Connect(change)
	char.Destroying:Once(function()
		local d = domes[char]
		if d then d.p:Destroy() d.q:Destroy() end
		domes[char] = nil
	end)
	change()
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watchShield)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watchShield, c) end
function M.shieldHit(char, pos, broken)
	local d, root = domes[char], char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local out = pos - root.Position
	M.impact(pos, if out.Magnitude > 0.1 then out.Unit else root.CFrame.LookVector, if broken then "Shatter" else "Shield", PALE)
	Son.Cue(if broken then "ExarmoHit" else "Parry", pos, if broken then 1.2 else 1.6, if broken then 0.8 else 0.7)
	if d then
		d.hit = 1
		d.broken = broken or d.broken
	end
end
function stepShields(dt, now)
	for char, d in domes do
		local open = 1 - (1 - math.clamp((now - d.t) / 0.16, 0, 1)) ^ 3
		local x = if d.gone then math.clamp((now - d.gone) / (if d.broken then 0.22 else 0.16), 0, 1) else 0
		if x >= 1 or not d.root.Parent then
			d.p:Destroy() d.q:Destroy()
			domes[char] = nil
			continue
		end
		d.hit *= math.exp(-7 * dt)
		local size = (0.35 + 0.65 * open) * (if d.broken then 1 + 0.35 * x else 1 - 0.12 * x)
		local cf = d.root.CFrame * CFrame.new(0, 0.2, 0)
		local wide = Cfg.Spells.Protego.shield.radius / (DOME:GetAttribute("Radius") or 1) * size
		d.p.Size, d.q.Size = DOME.Size * wide, DOME.Size * wide * 0.985
		local at = DOME:GetAttribute("Offset") * wide
		d.p.CFrame, d.q.CFrame = cf * CFrame.new(at), cf * CFrame.new(at)
		local fade = math.max(1 - open, x)
		d.p.Transparency = 0.1 + 0.9 * fade - 0.35 * d.hit * (1 - fade)
		d.q.Transparency = 0.86 + 0.14 * fade - 0.3 * d.hit * (1 - fade)
		d.p.Color = PALE:Lerp(WHITE, d.hit * 0.7)
		d.light.Brightness = (0.9 + 3 * d.hit) * (1 - fade)
	end
end

-- ---------- Lumos : une petite étoile au bout de la baguette, et sa vraie lumière
local lamps = {}
local function watchLamp(char)
	local function change()
		local l = lamps[char]
		if char:GetAttribute("Lumos") and not l then
			local core = part(Vector3.one * 0.2)
			local c = Cfg.Spells.Lumos.color
			lamps[char] = {
				core = core, t = os.clock(),
				glow = emitter(core, { Texture = TEX.glow, LockedToPart = true, Rate = 20, Lifetime = NR(0.1, 0.16), Speed = NR(0), Rotation = NR(0, 360), LightEmission = 1, LightInfluence = 0, ZOffset = 0.5, Color = CS(c), Size = NS({ K(0, 1.5), K(1, 1.9) }), Transparency = NS({ K(0, 1), K(0.3, 0.35), K(1, 1) }) }),
				star = emitter(core, { Texture = TEX.glow, LockedToPart = true, Rate = 24, Lifetime = NR(0.09), Speed = NR(0), LightEmission = 1, LightInfluence = 0, ZOffset = 0.7, Color = CS(WHITE), Size = NS(0.5), Transparency = NS(0.1) }),
				dust = emitter(core, { Texture = TEX.spark, Rate = 5, Lifetime = NR(0.5, 1.1), Speed = NR(0.4, 1.2), SpreadAngle = Vector2.new(180, 180), LightEmission = 1, LightInfluence = 0, Color = CS(c), Size = NS({ K(0, 0.14), K(1, 0) }), Transparency = NS({ K(0, 0.2), K(1, 1) }) }),
				light = new("PointLight", core, { Range = 34, Brightness = 0, Color = c, Shadows = char == game:GetService("Players").LocalPlayer.Character }),
			}
		elseif not char:GetAttribute("Lumos") and l and not l.gone then
			l.gone = os.clock()
			for _, k in { "glow", "star", "dust" } do l[k].Enabled = false end
			task.delay(1, l.core.Destroy, l.core)
			TweenService:Create(l.light, TweenInfo.new(0.25), { Brightness = 0 }):Play()
			lamps[char] = nil
		end
	end
	char:GetAttributeChangedSignal("Lumos"):Connect(change)
	char.Destroying:Once(function()
		if lamps[char] then lamps[char].core:Destroy() lamps[char] = nil end
	end)
	change()
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watchLamp)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watchLamp, c) end
function stepLamps(now)
	for char, l in lamps do
		local tip = tipOf(char)
		local wand = char:FindFirstChild("Wand")
		local on = tip and wand.Transparency < 1 and now - l.t > 0.2 -- la lumière naît au bout du geste
		for _, k in { "glow", "star", "dust" } do l[k].Enabled = on end
		if tip then l.core.CFrame = CFrame.new(tip) end
		local x = math.clamp((now - l.t - 0.2) / 0.35, 0, 1)
		l.light.Brightness = if on then (1.7 + 1.6 * math.sin(math.pi * x) * (1 - x)) * x + 0.06 * math.sin(now * 7) else 0
	end
end

-- ---------- la magie interdite trouble la vue de celui qui la lance, et de celui qui la subit
local haze = Lighting:FindFirstChild("Curse") or new("ColorCorrectionEffect", Lighting, { Name = "Curse" })
local mood = { s = 0, c = 0, r = 0 }
local GOAL = { cast = { s = -0.4, c = 0.05, r = 0.12 }, pain = { s = -0.25, c = 0.08, r = 0.36 }, none = { s = 0, c = 0, r = 0 } }
local feeling = "none"
function M.feel(kind) feeling = kind or "none" end
local function stepMood(dt, now)
	local g, k = GOAL[feeling], 1 - math.exp(-(if feeling == "none" then 3 else 7) * dt)
	for n, v in mood do mood[n] = v + (g[n] - v) * k end
	local beat = if feeling == "none" then 0 else 0.5 + 0.5 * math.sin(now * 9)
	haze.Enabled = mood.c > 0.004
	haze.Saturation, haze.Contrast = mood.s, mood.c * (0.8 + 0.4 * beat)
	local r = mood.r * (0.75 + 0.25 * beat)
	haze.TintColor = Color3.new(1, 1 - r, 1 - r)
end
local function fly(dt, now)
	for i = #flights, 1, -1 do
		local f = flights[i]
		local t = now - f.t
		if not f.wand.Parent or t > f.duration then
			if f.wand.Parent then M.impact(f.wand.Position, Vector3.yAxis, "Muzzle", Cfg.Spells.Disarm.color) end
			f.p:Destroy()
			table.remove(flights, i)
			continue
		end
		local left = f.duration - t
		if left < 0.45 then -- elle revient
			f.from = f.from or f.p.CFrame
			local x = 1 - left / 0.45
			local u = x * x * (3 - 2 * x)
			local goal = f.wand.CFrame
			f.p.CFrame = CFrame.new(f.from.Position:Lerp(goal.Position, u) + Vector3.new(0, 3 * math.sin(math.pi * u), 0)) * f.from.Rotation:Lerp(goal.Rotation, u) * CFrame.Angles(0, 0, (1 - u) * 14)
		elseif not f.down then
			f.v += Vector3.new(0, -75 * dt, 0)
			local d = f.v * dt
			params.FilterDescendantsInstances = { f.char, folder }
			local r = workspace:Raycast(f.pos, d, params)
			if r then
				if r.Normal.Y > 0.6 and f.v.Y < 0 and (f.hops or 0) >= 1 then
					f.down = true
					f.p.CFrame = CFrame.new(r.Position + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * CFrame.Angles(0, 0, math.pi / 2)
					continue
				end
				f.hops = (f.hops or 0) + 1
				f.v = (f.v - 2 * f.v:Dot(r.Normal) * r.Normal) * 0.32
				f.spin *= 0.6
				d = Vector3.zero
			end
			f.pos += d
			f.turn = CFrame.fromAxisAngle(f.spin.Unit, f.spin.Magnitude * dt) * f.turn
			f.p.CFrame = CFrame.new(f.pos) * f.turn
		end
	end
end

function M.step(dt)
	local now = os.clock()
	fly(dt, now)
	stepLinks(now)
	stepDuels(now, dt)
	stepCharges(now)
	stepWounds()
	Sang.step(dt)
	stepMood(dt, now)
	stepShields(dt, now)
	stepLamps(now)
	for i = #cuts, 1, -1 do
		local c = cuts[i]
		local x = (now - c.t) / 0.26
		if x >= 1 or not c.torso.Parent then
			bladeOn(c.v, false)
			c.v.core.CFrame = AWAY
			table.insert(blades, c.v)
			table.remove(cuts, i)
		else
			shape(c.v, 5.2 * (1 - (1 - math.min(x * 3, 1)) ^ 3), 0.06, 1 - x)
			c.v.core.CFrame = CFrame.lookAlong(c.torso.Position + c.off, c.dir) * CFrame.Angles(0, 0, c.tilt)
		end
	end
	for key, p in live do
		if p.hold then
			if now > p.hold or p.blade then release(key) end -- le serveur n'a pas confirmé : on retire
			continue
		end
		local d = p.dir * (p.speed * dt)
		params.FilterDescendantsInstances = { p.char, folder }
		local r = workspace:Raycast(p.pos, d, params)
		if r then
			p.pos, p.hold = r.Position, now + 0.35
			if not r.Instance:FindFirstAncestorWhichIsA("Model") or r.Instance.Anchored then
				M.impact(r.Position, r.Normal, if p.blade then "Gash" else "Wall", p.v.light.Color)
				release(key)
				continue
			end
			if p.blade and p.kill then
				release(key) -- le serveur dit où le corps est tranché
				continue
			end
			if p.blade then
				M.cut(r.Instance:FindFirstAncestorWhichIsA("Model"), p.dir, p.tilt)
				release(key)
				continue
			end
			p.v.bolt:Clear()
		else
			p.pos += d
		end
		if p.blade then
			-- elle s'ouvre en volant, puis s'éteint au bout de sa portée
			local age = now - p.t
			local u = math.min(age / 0.13, 1)
			local left = math.clamp((p.life - age) / 0.16, 0, 1)
			shape(p.v, 1.4 + (p.blade.width - 1.4) * (1 - (1 - u) ^ 2), 1, (0.35 + 0.65 * left) * (if p.kill then 1.7 else 1))
			p.v.core.CFrame = CFrame.lookAlong(p.pos, p.dir) * CFrame.Angles(0, 0, p.tilt)
			if age > p.life + 0.1 then release(key) end
			continue
		end
		p.v.core.CFrame = CFrame.lookAlong(p.pos, p.dir)
		if p.heavy and now > p.wake then -- l'air se referme derrière lui, en anneaux
			p.wake = now + 0.05
			M.impact(p.pos - p.dir * 1.2, p.dir, "Wake", p.v.light.Color, p.v.dark)
		end
		if now - p.t > Cfg.Life + 0.5 then release(key) end
	end
end

-- trait clair sur le corps, dans le sens de la lame, et quelques gouttes
function M.cut(char, dir, tilt)
	local torso = char and char:FindFirstChild("Torso")
	if not torso then return end
	for _, c in cuts do
		if c.torso == torso and c.tilt == tilt and os.clock() - c.t < 0.2 then return end -- déjà montré avant la réponse du serveur
	end
	local v = table.remove(blades) or newBlade()
	bladeOn(v, true)
	local off = Vector3.new(0, 0.3, 0) - dir * 0.75
	if not char:GetAttribute("CutHeard") or os.clock() - char:GetAttribute("CutHeard") > 0.7 then -- deux lames, un seul son
		char:SetAttribute("CutHeard", os.clock())
		Son.Cue(LANDED.Sectum, torso)
	end
	table.insert(cuts, { v = v, torso = torso, off = off, dir = dir, tilt = tilt, t = os.clock() })
	Sang.slash(char, dir, tilt)
	M.impact(torso.Position + off, -dir, "Cut", Sang.INK)
end

function M.stop(key, pos, normal, kind, idx, n, char)
	local p = live[key]
	local m = Cfg.M1[idx]
	if m and m.blade and kind == "Hit" and char then
		M.cut(char, -normal, math.rad(m.blade.tilt[n or 1] or 0))
		release(key)
		return
	end
	if not p then return end
	if kind == "Hit" then Son.Cue(LANDED[idx] or "Land", pos) end
	local c = p.v.light.Color
	release(key)
	if kind ~= "Fade" then M.impact(pos, normal, if p.blade and kind == "Wall" then "Gash" else kind, c, p.v.dark) end
end
function M.has(key) return live[key] ~= nil end

-- ---------- impacts ----------
-- burst / ring / arcs = taille en studs (nil = absent), spark / smoke = nombre
local KIND = {
	Muzzle = { burst = 1.5, spark = 3, smoke = 1, light = 0.8 },
	Backfire = { burst = 1.4, arcs = 2.4, spark = 12, smoke = 4, light = 1.2 },
	Disarm = { burst = 4.6, arcs = 5, ring = 7, spark = 34, smoke = 7, light = 4 },
	Wall = { burst = 3, arcs = 2.8, spark = 9, smoke = 5, light = 1.6 },
	Hit = { burst = 3.6, arcs = 4, ring = 3.4, spark = 14, smoke = 6, light = 2 },
	Wake = { ring = 5.5, spark = 3, smoke = 1, light = 0, face = true },
	Shield = { burst = 2.6, arcs = 3.4, ring = 4.6, spark = 14, smoke = 1, light = 2.6 },
	Shatter = { burst = 7, arcs = 8, ring = 11, spark = 60, smoke = 8, light = 6 },
	Heavy = { burst = 9, arcs = 9, ring = 13, spark = 44, smoke = 10, light = 6 },
	Ready = { ring = 3.2, spark = 6, smoke = 0, light = 2.4 },
	Clash = { burst = 2.2, arcs = 3.6, spark = 9, smoke = 1, light = 3.2 },
	Curse = { arcs = 3.4, spark = 5, smoke = 1, light = 2.2, burst = 0.9 },
	Cut = { spark = 16, smoke = 1, light = 0, dull = true },
	Cleave = { ring = 7, spark = 30, smoke = 2, light = 1.5 },
	Gash = { burst = 1.2, spark = 10, smoke = 4, light = 0.5 },
	Parry = { burst = 4.2, arcs = 5, ring = 6, spark = 30, smoke = 3, light = 4.5, c = COLOR.parry },
}
local hits, hi = {}, 0
local function flat(tex, life)
	return { Texture = tex, Lifetime = NR(life), Speed = NR(0), Rotation = NR(0, 360), LightEmission = 1, LightInfluence = 0, ZOffset = 1, Transparency = NS(0.35) }
end
for i = 1, 20 do
	local p = part(Vector3.one * 0.2)
	local ring = flat(TEX.ring, 0.3)
	ring.Transparency = NS({ K(0, 0.35), K(0.5, 0.65), K(1, 1) })
	hits[i] = {
		p = p,
		burst = emitter(p, sheet(flat(TEX.burst, 0.34))),
		arcs = emitter(p, sheet(flat(TEX.arcs, 0.3))),
		ring = emitter(p, ring),
		spark = emitter(p, {
			Texture = TEX.spark, Lifetime = NR(0.15, 0.5), Speed = NR(12, 42), SpreadAngle = Vector2.new(70, 70), Drag = 5,
			Acceleration = Vector3.new(0, -45, 0), Size = NS({ K(0, 0.85), K(1, 0) }), Squash = NS(1), LightEmission = 1, LightInfluence = 0,
			Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Front, Brightness = 1.6,
		}),
		smoke = emitter(p, sheet({
			Texture = TEX.smoke, Lifetime = NR(0.6, 1.2), Speed = NR(2, 7), SpreadAngle = Vector2.new(75, 75), Drag = 3,
			Rotation = NR(0, 360), RotSpeed = NR(-35, 35), LightEmission = 0.1, LightInfluence = 0.7,
			Transparency = NS({ K(0, 0.6), K(0.12, 0.35), K(1, 1) }), EmissionDirection = Enum.NormalId.Front,
		})),
		light = new("PointLight", p, { Range = 16, Brightness = 0, Shadows = false }),
	}
end
function M.impact(pos, normal, kind, color, dark)
	dark = dark or 0
	local k = KIND[kind]
	local noise = NOISE[kind]
	if noise then Son.Cue(noise[1], pos, noise[2], noise[3]) end
	local c = k.c or color or COLOR.own
	local hot = CS(c:Lerp(WHITE, 0.12 * (1 - dark)))
	hi = hi % #hits + 1
	local h = hits[hi]
	h.p.CFrame = CFrame.lookAlong(pos + normal * 0.15, normal)
	for _, e in { "burst", "arcs", "ring" } do
		local s = k[e]
		if s then
			h[e].Color, h[e].Brightness, h[e].LightEmission = hot, 1, 1 - dark
			h[e].Size = e == "ring" and NS({ K(0, s * 0.15), K(0.35, s * 0.75), K(1, s) }) or NS(s)
			h[e]:Emit(1)
		end
	end
	h.spark.Color = CS(if k.dull then c else c:Lerp(WHITE, 0.35 * (1 - dark)), c)
	h.spark.LightEmission, h.spark.LightInfluence = if k.dull then 0 else 1 - dark, if k.dull then 0.6 else 0
	h.spark:Emit(k.spark)
	local b = k.burst or 1.4
	h.smoke.Color, h.smoke.Size = CS(c:Lerp(Color3.fromRGB(66, 70, 76), 0.8 * (1 - dark)), Color3.fromRGB(32, 34, 38):Lerp(Folie.BLACK, dark)), NS({ K(0, b * 0.35), K(1, b * 0.9) })
	h.smoke:Emit(k.smoke)
	h.light.Color, h.light.Brightness = c, k.light * (1 - 0.9 * dark)
	TweenService:Create(h.light, TweenInfo.new(0.28), { Brightness = 0 }):Play()
end

return M
