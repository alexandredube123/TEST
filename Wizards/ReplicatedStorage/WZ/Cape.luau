-- Le tissu des capes. Chaque cape est accrochée au torse ; le reste pend, traîne, se soulève avec la vitesse et repose sur le corps.
-- Calculé chez chaque joueur, pour les personnages proches. Les points vivent dans un repère qui suit le torse sans tourner avec lui :
-- quand il tourne, le tissu reste donc en arrière, et la vitesse arrive comme un vent.
local CollectionService = game:GetService("CollectionService")
local Lowered = require(script.Parent:WaitForChild("Capuche"))
local Cape = {}
local PANELS = { { name = "dos", cols = 5, out = 1 }, { name = "D", cols = 3, out = -1 }, { name = "G", cols = 3, out = -1 } }
local ROWS = 6
local GRAVITY, AIR, GUST = 62, 1.55, 0.2 -- chute, prise au vent, flottement
local FAR = 90
-- la capuche : 11 colonnes d'os autour du cou, 8 rangs de l'encolure au bord du visage
local HC, HR = 11, 8
local NECK, PIVOT = CFrame.new(0, 1.5, 0), Vector3.new(0, 1.2, 0.12)
-- ce que font les mains, en secondes depuis le début du geste (les mêmes temps que HoodDown et HoodUp)
local DOWN = { hood = { 0.28, 0.68 }, take = 0.97, put = 1.40 }
local UP = { take = 0.30, put = 0.70, hood = { 0.98, 1.44 }, hair = 1.42 }
-- la pointe : un seul os, au bout de la capuche. Baissée, elle bascule en arrière et pend sous la nuque
local TIP = CFrame.new(0, 0.8, 0.7) * CFrame.Angles(math.rad(80), 0, 0)
local Looks = require(script.Parent:WaitForChild("Looks"))
local HIP = Looks.MaskHip -- le masque accroché à la cuisse gauche
local cloths = {} -- [personnage] = tissu
local rng = Random.new()

local function frame(p, c, r, cols, rows) -- repère du tissu en un point : le long de la largeur, le long de la chute
	rows = rows or ROWS
	local a, b = p[math.max(c - 1, 0) * rows + r + 1], p[math.min(c + 1, cols - 1) * rows + r + 1]
	local top, low = p[c * rows + math.max(r - 1, 0) + 1], p[c * rows + math.min(r + 1, rows - 1) + 1]
	local x, y = b - a, top - low
	local z = x:Cross(y)
	if z.Magnitude < 1e-4 or y.Magnitude < 1e-4 then return nil end
	y, z = y.Unit, z.Unit
	return y:Cross(z), y, z
end

local function build(char, part)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end -- les os sont rangés directement sous la pièce
	local limbs = {}
	for _, n in { "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local l = char:FindFirstChild(n)
		if l then table.insert(limbs, { part = l, half = l.Size / 2 + Vector3.new(0.09, 0.05, 0.12), arm = n:find("Arm") ~= nil, body = n == "Torso" }) end
	end
	-- le grimoire, accroché à la ceinture sous le tissu
	local book = char:FindFirstChild("BookBack")
	if book then table.insert(limbs, { part = book, half = Vector3.new(book.Size.X / 2 + 0.12, book.Size.Y / 2 + 0.1, 0.4), body = true, book = true }) end
	local mask = char:FindFirstChild("Mask")
	if mask then table.insert(limbs, { part = mask, half = mask.Size / 2 + Vector3.one * 0.05, mask = true }) end
	local c = { mask = mask, char = char, part = part, torso = torso, root = char:FindFirstChild("HumanoidRootPart"), limbs = limbs, panels = {}, clock = rng:NextNumber(0, 20), left = 0, still = CFrame.identity, speed = Vector3.zero }
	local off = torso.CFrame:ToObjectSpace(part.CFrame)
	for _, P in PANELS do
		local rest, bones, pos, old, len, wide, turn = {}, {}, {}, {}, {}, {}, {}
		for col = 0, P.cols - 1 do
			for r = 0, ROWS - 1 do
				local bone = part:FindFirstChild(P.name .. col .. "_" .. r)
				if not bone then return end
				local i = col * ROWS + r + 1
				bones[i] = bone
				rest[i] = (off * bone.CFrame).Position
				pos[i] = torso.CFrame:VectorToWorldSpace(rest[i])
				old[i] = pos[i]
			end
		end
		for i, bone in bones do
			local col, r = (i - 1) // ROWS, (i - 1) % ROWS
			if r > 0 then len[i] = (rest[i] - rest[i - 1]).Magnitude end
			if col > 0 then wide[i] = (rest[i] - rest[i - ROWS]).Magnitude end
			local x, y, z = frame(rest, col, r, P.cols)
			local flat = CFrame.fromMatrix(Vector3.zero, x, y, z)
			turn[i] = { flat:Inverse() * (off * bone.CFrame).Rotation, bone.CFrame:Inverse() }
		end
		table.insert(c.panels, { rest = rest, bones = bones, pos = pos, old = old, len = len, wide = wide, turn = turn, cols = P.cols, out = P.out })
	end
	-- la capuche : sa place relevée est celle du modèle, l'autre est dans Capuche
	local up, turn, bones = {}, {}, {}
	for i = 1, HC * HR do
		local col, r = (i - 1) // HR, (i - 1) % HR
		bones[i] = part:FindFirstChild("H" .. col .. "_" .. r)
		if not bones[i] then return end
		up[i] = (off * bones[i].CFrame).Position
	end
	local polar = {}
	for i, bone in bones do
		local col, r = (i - 1) // HR, (i - 1) % HR
		local x, y, z = frame(up, col, r, HC, HR)
		turn[i] = { CFrame.fromMatrix(Vector3.zero, x, y, z):Inverse() * (off * bone.CFrame).Rotation, bone.CFrame:Inverse() }
		local low = Lowered[col + 1][r + 1]
		local function round(p) -- angle autour de la nuque : 0 derrière, 180 devant ; elle passe toujours par-dessus la tête
			local a = math.atan2(p.Y - PIVOT.Y, p.Z - PIVOT.Z)
			return if a < -math.pi / 2 then a + 2 * math.pi else a, (p - PIVOT) * Vector3.new(0, 1, 1)
		end
		local a0, v0 = round(up[i])
		local a1, v1 = round(low)
		polar[i] = { a0, v0.Magnitude, a1, v1.Magnitude, low }
	end
	c.hood = { up = up, turn = turn, bones = bones, polar = polar, at = table.clone(up) }
	c.off = off
	local tip = part:FindFirstChild("Pointe")
	if tip then
		local rest = off * tip.CFrame
		c.tip = { bone = tip, rest = rest, low = TIP * rest.Rotation, back = tip.CFrame:Inverse(), a = 0, v = 0 }
	end
	c.epaules = {}
	for _, n in { "EpD", "EpG" } do
		local bone = part:FindFirstChild(n)
		if bone then
			local rest = off * bone.CFrame
			table.insert(c.epaules, { bone = bone, limb = if n == "EpD" then "Right Arm" else "Left Arm", side = math.sign(rest.X), at = rest.Position, turn = rest.Rotation, back = (off * bone.CFrame):Inverse(), up = 0, out = 0 })
		end
	end
	c.on = char:GetAttribute("Cape") == "Closed"
	c.k = if c.on then 1 else 0 -- 1 : relevée
	c.t = 99
	return c
end

---------------------------------------------------------------- la capuche, les cheveux et le masque
local function smooth(a, b, x)
	x = math.clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- à la hanche, dans la main ou sur le visage
local function wear(c, where)
	local mask, char = c.mask, c.char
	local weld = mask and mask.Parent and mask:FindFirstChildOfClass("Weld")
	if not weld then return end
	local base = char:FindFirstChild(if where == "face" then "Head" elseif where == "hand" then "Left Arm" else "Left Leg")
	if not base then return end
	local now = weld.Part0.CFrame * weld.C0
	c.where, weld.Part0, weld.C0 = where, base, base.CFrame:ToObjectSpace(now)
	c.slide = { from = weld.C0, to = if where == "face" then mask:GetAttribute("Offset") elseif where == "hip" then HIP * mask:GetAttribute("Offset") else weld.C0, t = 0, weld = weld }
	Looks.masked(char, where == "face")
end
local function hair(c, on)
	c.bald = not on
	local h = c.char:FindFirstChild("Hair")
	if h then h.Transparency = if on then 0 else 1 end
end
local function hood(c, dt)
	local up = c.char:GetAttribute("Cape") == "Closed"
	if up ~= c.on then
		c.on, c.t = up, 0
		if not up then hair(c, true) end -- les cheveux reviennent dès le début
	end
	if c.t < 3 then
		local t = c.t
		c.t += dt
		if up then
			if t < UP.take and c.t >= UP.take then wear(c, "hand") end
			if t < UP.put and c.t >= UP.put then wear(c, "face") end
			if t < UP.hair and c.t >= UP.hair then hair(c, false) end
			c.k = math.max(if c.t < UP.hood[1] then c.k else 0, smooth(UP.hood[1], UP.hood[2], c.t))
		else
			if t < DOWN.take and c.t >= DOWN.take then wear(c, "hand") end
			if t < DOWN.put and c.t >= DOWN.put then wear(c, "hip") end
			c.k = math.min(c.k, 1 - smooth(DOWN.hood[1], DOWN.hood[2], c.t))
		end
	end
	local s = c.slide
	if s then
		s.t = math.min(1, s.t + dt / 0.14)
		s.weld.C0 = s.from:Lerp(s.to, s.t * s.t * (3 - 2 * s.t))
		if s.t >= 1 then c.slide = nil end
	end
end
-- la toile posée sur les épaules : elle se soulève avec les bras, et le haut du dos recule quand un coude passe derrière
-- la ligne qui entre dans le bras, et jusqu'où il va dans cette direction (repère du torse) ; nil : le bras n'est pas là
local function reach(arm, half, from, way)
	local o, d = arm:PointToObjectSpace(from), arm:VectorToObjectSpace(way)
	local low, high = -math.huge, math.huge
	for _, k in { "X", "Y", "Z" } do
		if math.abs(d[k]) < 1e-4 then
			if math.abs(o[k]) > half[k] then return nil end
		else
			local a, b = (-half[k] - o[k]) / d[k], (half[k] - o[k]) / d[k]
			low, high = math.max(low, math.min(a, b)), math.min(high, math.max(a, b))
		end
	end
	return if low < high then high else nil
end
local HALF = Vector3.new(0.52, 1.02, 0.52)
local function shoulders(c, dt)
	local torso = c.torso.CFrame
	for _, e in c.epaules do
		local limb = c.char:FindFirstChild(e.limb)
		if not limb then continue end
		local arm = torso:ToObjectSpace(limb.CFrame)
		local top, back = 1.02, 0
		for _, z in { -0.3, 0, 0.3 } do top = math.max(top, reach(arm, HALF, Vector3.new(e.side * 1.3, 0, z), Vector3.yAxis) or 0) end
		for _, y in { 0.25, 0.6 } do back = math.max(back, reach(arm, HALF, Vector3.new(e.side * 1.3, y, 0), Vector3.zAxis) or 0) end
		local k = 1 - math.exp(-28 * dt)
		e.up += (math.min(math.atan2(top - 1.02, 0.3), 1.35) - e.up) * k
		e.out += (math.clamp(back - 0.54, 0, 0.7) - e.out) * k
		e.bone.Transform = e.back * (CFrame.new(e.at + Vector3.new(0, 0.05 * e.up, 0)) * CFrame.Angles(0, 0, e.side * e.up) * e.turn)
	end
end
local function drawHood(c, dt)
	local h, head = c.hood, c.char:FindFirstChild("Head")
	if not head then return end
	local torso = c.torso.CFrame
	local tilt = torso:ToObjectSpace(head.CFrame) * NECK:Inverse() -- ce que la tête a bougé
	local inv = c.part.CFrame:Inverse() * torso
	for i, u in h.up do
		local r = (i - 1) % HR
		local w = math.min(r / 2.5, 1)
		local p = if w > 0 then u:Lerp(tilt * u, w) else u
		if c.k < 1 then
			-- le bord part en premier, l'encolure suit
			local k = smooth(0, 1, math.clamp((1 - c.k) * 1.3 - 0.3 * (1 - r / (HR - 1)), 0, 1))
			local q = h.polar[i]
			local moved = p - u
			local a, d = q[1] + (q[3] - q[1]) * k, q[2] + (q[4] - q[2]) * k
			local low = q[5]
			local x = u.X + (low.X - u.X) * k + math.sign(u.X) * 0.16 * math.sin(math.pi * k) * math.min(math.abs(u.X) * 3, 1)
			p = Vector3.new(x, PIVOT.Y + math.sin(a) * d, PIVOT.Z + math.cos(a) * d) + moved * (1 - k)
		end
		h.at[i] = p
	end
	local tip = c.tip
	if tip then
		local k = smooth(0.05, 1, 1 - c.k)
		-- elle a un peu de poids : elle traîne quand il part, quand il saute et quand il s'arrête
		local want = math.clamp(c.torso.CFrame:VectorToObjectSpace(c.speed):Dot(Vector3.new(0, 0.35, 1)) * 0.012, -0.22, 0.3)
		tip.v += ((want - tip.a) * 130 - tip.v * 9) * dt
		tip.a += tip.v * dt
		local up = tilt * tip.rest * CFrame.Angles(tip.a * (1 - k), 0, 0)
		local at = up:Lerp(tip.low, k) + Vector3.new(0, 0.22, 0.2) * math.sin(math.pi * k)
		tip.bone.Transform = tip.back * inv * at
	end
	for i, bone in h.bones do
		local x, y, z = frame(h.at, (i - 1) // HR, (i - 1) % HR, HC, HR)
		if x then bone.Transform = h.turn[i][2] * (inv * CFrame.fromMatrix(h.at[i], x, y, z) * h.turn[i][1]) end
	end
end

-- distance pour sortir d'une boîte dans une direction
local function leave(half, at, way)
	local d = math.huge
	if math.abs(way.X) > 0.05 then d = math.min(d, (half.X * math.sign(way.X) - at.X) / way.X) end
	if math.abs(way.Y) > 0.05 then d = math.min(d, (half.Y * math.sign(way.Y) - at.Y) / way.Y) end
	if math.abs(way.Z) > 0.05 then d = math.min(d, (half.Z * math.sign(way.Z) - at.Z) / way.Z) end
	return d
end
local function simulate(c, dt)
	local t = c.torso.CFrame
	local at, spin = t.Position, t.Rotation
	-- la vitesse vraie du torse, un peu lissée ; une téléportation ne compte pas
	local v = (at - (c.at or at)) / dt
	c.at = at
	if v.Magnitude > 200 then v = Vector3.zero end
	local push = (v - c.speed) / dt
	c.speed += (v - c.speed) * 0.35
	push = if push.Magnitude > 160 then push.Unit * 160 else push
	c.clock += dt
	local pace = c.speed.Magnitude
	local wind = -c.speed * AIR
	if wind.Magnitude > 120 then wind = wind.Unit * 120 end
	wind -= push * 0.22
	local back, right = spin:VectorToWorldSpace(Vector3.zAxis), spin.RightVector
	local seat = c.char:GetAttribute("Sit")
	local ground = c.root and (c.root.Position.Y - 2.93 - at.Y) or -9
	for k, p in c.panels do
		local pos, old, rest = p.pos, p.old, p.rest
		local out = back * p.out
		local floor = if seat and p.out == 1 then ground + 1.78 else ground
		for i, q in pos do
			local r = (i - 1) % ROWS
			if r == 0 then
				local at0 = rest[i]
				if p.out == 1 and math.abs(at0.X) > 1.1 then -- le coin du haut, derrière le bras
					for _, e in c.epaules do if e.side == math.sign(at0.X) then at0 += Vector3.new(0, 0, e.out) end end
				end
				old[i], pos[i] = q, spin:VectorToWorldSpace(at0)
				continue
			end
			local col = (i - 1) // ROWS
			local low = r / (ROWS - 1)
			-- le tissu bat : une onde qui descend, plus forte avec la vitesse
			local wave = math.sin(c.clock * (2.1 + pace * 0.16) - r * 0.9 + col * 1.3 + k * 2) + 0.5 * math.sin(c.clock * (5.3 + pace * 0.31) - r * 1.7 + col * 2.4)
			local force = Vector3.new(0, -GRAVITY, 0) + wind * (0.55 + 0.45 * low) + (out * wave + right * wave * 0.3) * (2.2 + pace * GUST * 4) * low
			local new = q + (q - old[i]) * 0.945 + force * dt * dt
			new = new:Lerp(spin:VectorToWorldSpace(rest[i]), 0.035 * (1 - low * 0.75)) -- il garde un peu ses plis
			old[i], pos[i] = q, new
		end
		for pass = 1, 4 do
			for i, q in pos do
				local l, w = p.len[i], p.wide[i]
				if w then
					local a = pos[i - ROWS]
					local d = q - a
					local m = d.Magnitude
					if m > 1e-4 then
						local fix = d * ((m - math.clamp(m, w * 0.72, w * 1.06)) / m)
						if (i - 1) % ROWS > 0 then
							pos[i - ROWS] = a + fix * 0.5
							q -= fix * 0.5
						end
					end
				end
				if l then
					local a = pos[i - 1]
					local d = q - a
					local m = d.Magnitude
					if m > 1e-4 then
						local fix = d * ((m - l) / m)
						if (i - 1) % ROWS > 1 then
							pos[i - 1] = a + fix * 0.35
							q -= fix * 0.65
						else
							q -= fix
						end
					end
				end
				pos[i] = q
			end
		end
		-- le corps : un point entré dedans ressort de son côté (dans le dos, ou devant)
		for _, l in c.limbs do
			if l.mask and c.where ~= "hip" then continue end -- sur le visage ou dans la main
			if l.book and (p.out == -1 or (l.part.Position - at).Magnitude > 1.7) then continue end -- dans ses mains, il ne compte plus
			local box = l.part.CFrame
			local away = box:VectorToObjectSpace(out)
			local half = if l.arm and p.out == -1 then l.half + Vector3.new(0.1, 0.06, 0.08) else l.half
			for i, q in pos do
				if (i - 1) % ROWS == 0 then continue end
				local at0 = box:PointToObjectSpace(q + at)
				local gx, gy, gz = half.X - math.abs(at0.X), half.Y - math.abs(at0.Y), half.Z - math.abs(at0.Z)
				if gx <= 0 or gy <= 0 or gz <= 0 then continue end
				local reach = leave(half, at0, away)
				local move
				local behind = if l.arm and p.out == -1 then leave(half, at0, -away) else math.huge
				if behind < reach and behind < 1.3 then
					move = away * -behind -- bras tendus devant : le pan passe derrière eux
				elseif reach < 1.3 or l.body then
					move = away * reach
				elseif gx < gz and gx < gy then
					move = Vector3.new(math.sign(at0.X) * gx, 0, 0)
				elseif gz < gy then
					move = Vector3.new(0, 0, math.sign(at0.Z) * gz)
				else
					move = Vector3.new(0, math.sign(at0.Y) * gy, 0)
				end
				local moved = box:VectorToWorldSpace(move)
				pos[i] = q + moved
				old[i] += moved * 0.85 -- il glisse dessus au lieu de rebondir
			end
		end
		for i, q in pos do
			if q.Y < floor then
				pos[i] = Vector3.new(q.X, floor, q.Z)
				old[i] = old[i]:Lerp(pos[i], 0.4)
			end
		end
	end
end

local function draw(c)
	local inv = c.part.CFrame:Inverse()
	local at = c.torso.Position
	for _, p in c.panels do
		for i, bone in p.bones do
			local x, y, z = frame(p.pos, (i - 1) // ROWS, (i - 1) % ROWS, p.cols)
			if x then bone.Transform = p.turn[i][2] * (inv * CFrame.fromMatrix(p.pos[i] + at, x, y, z) * p.turn[i][1]) end
		end
	end
end

local function watch(char)
	local function see(part)
		if part.Name ~= "Cape" or not part:IsA("MeshPart") then return end
		task.defer(function()
			for _ = 1, 40 do
				if not part.Parent then return end
				local c = build(char, part)
				if c then
					c.where = if c.on then "face" else "hip"
					cloths[char] = c
					return
				end
				task.wait(0.1)
			end
		end)
	end
	char.ChildAdded:Connect(see)
	for _, x in char:GetChildren() do see(x) end
	char.Destroying:Once(function() cloths[char] = nil end)
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do watch(c) end

local STEP = 1 / 60
function Cape.step(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for char, c in cloths do
		if not c.part.Parent or not c.torso.Parent then
			cloths[char] = nil
			continue
		end
		hood(c, dt)
		if (c.torso.Position - eye).Magnitude > FAR then
			c.at = nil
			continue
		end
		c.left = math.min(c.left + dt, STEP * 3)
		local n = c.left // STEP
		if n >= 1 then
			c.left -= n * STEP
			-- le torse a bougé pendant tout ce temps : chaque petit pas en prend sa part
			local goal = c.torso.Position
			local from = c.at or goal
			for k = 1, n do
				if k < n and n > 1 then c.at = goal - (goal - from) / n end
				simulate(c, STEP)
			end
		end
		shoulders(c, math.min(dt, 0.1))
		draw(c)
		drawHood(c, math.min(dt, 1 / 30))
	end
end
return Cape
