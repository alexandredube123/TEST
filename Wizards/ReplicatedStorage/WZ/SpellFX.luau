-- Visuel des sorts (client). Tout est recyclé : aucune création d'instance pendant le combat.
-- Pour changer une image : modifie TEX, rien d'autre.
local Cfg = require(script.Parent.Config)
local TweenService = game:GetService("TweenService")

local function id(n) return "rbxassetid://" .. n end
local TEX = {
	glow = id(128526074931596),
	bolt = id(85424295859100), -- planche 4x4 : l'éclair du sort, la pointe vers le haut
	smoke = id(74389794139381), -- planche 4x4
	burst = id(86565982224031), -- planche 4x4
	arcs = id(77349530181954), -- planche 4x4
	ring = id(124506952842013),
	spark = id(78954961740372),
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

local M = {}
local live = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function paint(v, c, s)
	local hot = c:Lerp(WHITE, 0.1)
	local w = 2.1 + s * 3.8 -- taille de l'image ; l'éclair en occupe les deux tiers
	v.mid.Position = Vector3.new(0, 0, w * 0.52)
	v.bolt.Color, v.bolt.Brightness = CS(c:Lerp(WHITE, 0.25)), 1.6
	v.bolt.Size = NS({ K(0, w * 0.25), K(0.02, w), K(1, w) })
	v.glow.Color, v.glow.Size, v.glow.Brightness = CS(hot), NS(s * 3.6), 0.8
	v.smoke.Color, v.smoke.Size = CS(c:Lerp(Color3.fromRGB(70, 74, 80), 0.72), Color3.fromRGB(34, 36, 40)), NS({ K(0, s * 1.6), K(1, s * 4.6) })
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
	toggle(p.v, false)
	task.delay(0.9, function()
		p.v.core.CFrame = AWAY
		table.insert(free, p.v)
	end)
end

function M.shot(key, idx, pos, dir, speed, char, mine, parried)
	if live[key] then release(key) end
	local m = Cfg.M1[idx]
	local v = table.remove(free) or newShot()
	paint(v, parried and COLOR.parry or m.color or mine and COLOR.own or COLOR.foe, m.size)
	v.core.CFrame = CFrame.lookAlong(pos, dir)
	toggle(v, true)
	speed = speed or m.speed
	v.bolt.Speed = NR(speed)
	v.bolt:Emit(1)
	live[key] = { v = v, pos = pos, dir = dir, speed = speed, char = char, t = os.clock() }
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
	for key, p in live do
		if p.hold then
			if now > p.hold then release(key) end -- le serveur n'a pas confirmé : on retire
			continue
		end
		local d = p.dir * (p.speed * dt)
		params.FilterDescendantsInstances = { p.char, folder }
		local r = workspace:Raycast(p.pos, d, params)
		if r then
			p.pos, p.hold = r.Position, now + 0.35
			if not r.Instance:FindFirstAncestorWhichIsA("Model") or r.Instance.Anchored then
				M.impact(r.Position, r.Normal, "Wall", p.v.light.Color)
				release(key)
				continue
			end
			p.v.bolt:Clear()
		else
			p.pos += d
		end
		p.v.core.CFrame = CFrame.lookAlong(p.pos, p.dir)
		if now - p.t > Cfg.Life + 0.5 then release(key) end
	end
end

function M.stop(key, pos, normal, kind)
	local p = live[key]
	if not p then return end
	local c = p.v.light.Color
	release(key)
	if kind ~= "Fade" then M.impact(pos, normal, kind, c) end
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
	Parry = { burst = 4.2, arcs = 5, ring = 6, spark = 30, smoke = 3, light = 4.5, c = COLOR.parry },
}
local hits, hi = {}, 0
local function flat(tex, life)
	return { Texture = tex, Lifetime = NR(life), Speed = NR(0), Rotation = NR(0, 360), LightEmission = 1, LightInfluence = 0, ZOffset = 1, Transparency = NS(0.35) }
end
for i = 1, 12 do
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
function M.impact(pos, normal, kind, color)
	local k = KIND[kind]
	local c = k.c or color or COLOR.own
	local hot = CS(c:Lerp(WHITE, 0.12))
	hi = hi % #hits + 1
	local h = hits[hi]
	h.p.CFrame = CFrame.lookAlong(pos + normal * 0.15, normal)
	for _, e in { "burst", "arcs", "ring" } do
		local s = k[e]
		if s then
			h[e].Color, h[e].Brightness = hot, 1
			h[e].Size = e == "ring" and NS({ K(0, s * 0.15), K(0.35, s * 0.75), K(1, s) }) or NS(s)
			h[e]:Emit(1)
		end
	end
	h.spark.Color = CS(c:Lerp(WHITE, 0.35), c)
	h.spark:Emit(k.spark)
	local b = k.burst
	h.smoke.Color, h.smoke.Size = CS(c:Lerp(Color3.fromRGB(66, 70, 76), 0.8), Color3.fromRGB(32, 34, 38)), NS({ K(0, b * 0.35), K(1, b * 0.9) })
	h.smoke:Emit(k.smoke)
	h.light.Color, h.light.Brightness = c, k.light
	TweenService:Create(h.light, TweenInfo.new(0.28), { Brightness = 0 }):Play()
end

return M
