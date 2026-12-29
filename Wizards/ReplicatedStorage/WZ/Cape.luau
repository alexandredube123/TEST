-- Le tissu des capes. Chaque cape est accrochée au torse ; le reste pend, traîne, se soulève avec la vitesse et repose sur le corps.
-- Calculé chez chaque joueur, pour les personnages proches. Les points vivent dans un repère qui suit le torse sans tourner avec lui :
-- quand il tourne, le tissu reste donc en arrière, et la vitesse arrive comme un vent.
local CollectionService = game:GetService("CollectionService")
local Cape = {}
local PANELS = { { name = "dos", cols = 5, out = 1 }, { name = "D", cols = 3, out = -1 }, { name = "G", cols = 3, out = -1 } }
local ROWS = 6
local GRAVITY, AIR, GUST = 62, 1.55, 0.2 -- chute, prise au vent, flottement
local FAR = 90
local cloths = {} -- [personnage] = tissu
local rng = Random.new()

local function frame(p, c, r, cols) -- repère du tissu en un point : le long de la largeur, le long de la chute
	local a, b = p[math.max(c - 1, 0) * ROWS + r + 1], p[math.min(c + 1, cols - 1) * ROWS + r + 1]
	local top, low = p[c * ROWS + math.max(r - 1, 0) + 1], p[c * ROWS + math.min(r + 1, ROWS - 1) + 1]
	local x, y = b - a, top - low
	local z = x:Cross(y)
	if z.Magnitude < 1e-4 or y.Magnitude < 1e-4 then return nil end
	y, z = y.Unit, z.Unit
	return y:Cross(z), y, z
end

local function build(char, part)
	local torso = char:FindFirstChild("Torso")
	local base = part:FindFirstChild("Cape")
	if not torso or not base then return end
	local limbs = {}
	for _, n in { "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local l = char:FindFirstChild(n)
		if l then table.insert(limbs, { part = l, half = l.Size / 2 + Vector3.new(0.09, 0.05, 0.12), arm = n:find("Arm") ~= nil, body = n == "Torso" }) end
	end
	-- le grimoire, accroché à la ceinture sous le tissu
	local book = char:FindFirstChild("BookBack")
	if book then table.insert(limbs, { part = book, half = Vector3.new(book.Size.X / 2 + 0.12, book.Size.Y / 2 + 0.1, 0.4), body = true, book = true }) end
	local c = { char = char, part = part, torso = torso, root = char:FindFirstChild("HumanoidRootPart"), limbs = limbs, panels = {}, clock = rng:NextNumber(0, 20), left = 0, still = CFrame.identity, speed = Vector3.zero }
	local off = torso.CFrame:ToObjectSpace(part.CFrame)
	for _, P in PANELS do
		local rest, bones, pos, old, len, wide, turn = {}, {}, {}, {}, {}, {}, {}
		for col = 0, P.cols - 1 do
			for r = 0, ROWS - 1 do
				local bone = base:FindFirstChild(P.name .. col .. "_" .. r)
				if not bone then return end
				local i = col * ROWS + r + 1
				bones[i] = bone
				rest[i] = (off * base.CFrame * bone.CFrame).Position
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
			turn[i] = { flat:Inverse() * (off * base.CFrame * bone.CFrame).Rotation, (base.CFrame * bone.CFrame):Inverse() }
		end
		table.insert(c.panels, { rest = rest, bones = bones, pos = pos, old = old, len = len, wide = wide, turn = turn, cols = P.cols, out = P.out })
	end
	return c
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
				old[i], pos[i] = q, spin:VectorToWorldSpace(rest[i])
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
		draw(c)
	end
end
return Cape
