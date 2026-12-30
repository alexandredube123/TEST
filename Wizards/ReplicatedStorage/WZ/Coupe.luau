-- Secarer, vu par les joueurs : le corps est tranché là où la lame l'a touché, puis les morceaux tombent avec la vraie physique.
-- Le serveur dit seulement où (attributs CutAt, CutUp, CutDir du personnage, puis Slain = « Cut »). Chaque joueur calcule la chute chez lui.
-- Chaque membre existe aussi en étages (WZ.CutLayers) : tout ce qui est au-dessus de la lame part d'un côté, le reste de l'autre.
-- Les membres entiers restent les vrais : visage, cheveux, cape et baguette suivent donc tout seuls (Corps lit leur place ici).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Sang = require(WZ:WaitForChild("Sang"))
local Son = require(WZ:WaitForChild("Son"))
local Kit = WZ:WaitForChild("CutLayers")
local Coupe = {}
local bodies = {} -- [personnage] = ses morceaux
local rng = Random.new()
local HOLD = 0.14 -- il reste debout un instant avant de comprendre
local REST = 6 -- secondes de physique au maximum, puis les morceaux ne bougent plus

local folder = Instance.new("Folder")
folder.Name, folder.Parent = "CutBodies", workspace

-- n : étages ; low, step : bas du membre et hauteur d'un étage ; wide : taille du morceau pour la physique
-- top : l'articulation est en haut du membre ; at : hauteur de l'articulation sur le torse ; limit : angle maximum ; keep : quel bout garde le vrai membre (et ce qui y est accroché)
local LIMB = {
	Torso = { n = 10, low = -1.01, step = 0.202, wide = Vector3.new(1.92, 0, 0.94), keep = 8 },
	Head = { n = 8, low = -0.629, step = 0.15725, wide = Vector3.new(1.12, 0, 1.12), top = false, at = 10, joint = Vector3.new(0, -0.5, 0), limit = 42, keep = 8, round = true },
	["Right Arm"] = { n = 10, low = -1.01, step = 0.202, wide = Vector3.new(0.92, 0, 0.92), top = true, at = 8, joint = Vector3.new(-0.3, 0.6, 0), limit = 105, keep = 1 },
	["Left Arm"] = { n = 10, low = -1.01, step = 0.202, wide = Vector3.new(0.92, 0, 0.92), top = true, at = 8, joint = Vector3.new(0.3, 0.6, 0), limit = 105, keep = 1 },
	["Right Leg"] = { n = 10, low = -1.01, step = 0.202, wide = Vector3.new(0.92, 0, 0.92), top = true, at = 1, joint = Vector3.new(0, 0.95, 0), limit = 70, keep = 10 },
	["Left Leg"] = { n = 10, low = -1.01, step = 0.202, wide = Vector3.new(0.92, 0, 0.92), top = true, at = 1, joint = Vector3.new(0, 0.95, 0), limit = 70, keep = 10 },
}
local ORDER = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

local function join(a, b, class)
	local x = Instance.new(class or "NoCollisionConstraint")
	x.Part0, x.Part1, x.Parent = a, b, a
end
-- un personnage vient d'être tranché
local function cut(char)
	local root, torso = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Torso")
	if bodies[char] or not root or not torso or (torso.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 165 then return end
	local at, up, dir = root.CFrame:PointToWorldSpace(char:GetAttribute("CutAt")), char:GetAttribute("CutUp"), char:GetAttribute("CutDir")
	local head = char:FindFirstChild("Head") or torso
	-- déjà par terre : la lame tombe en travers du corps, là où elle a touché
	if up.Magnitude < 0.1 then
		local axis = (head.Position - torso.Position).Unit
		up = axis - dir * axis:Dot(dir)
		up = if up.Magnitude > 0.4 then up.Unit else axis
	end
	local b = { char = char, root = root, t = 0, box = Instance.new("Folder"), pieces = {}, real = {}, split = {}, parts = {}, frames = {}, list = {}, gaps = {}, caps = {}, still = 0, up = up, dir = dir }
	b.box.Name = "Body"

	-- de quel côté de la lame est chaque étage ; true = au-dessus
	local sides = {}
	local function sort()
		local any = false
		for name, L in LIMB do
			local part = char:FindFirstChild(name)
			if not part then continue end
			local cf, s = part.CFrame, {}
			for k = 1, L.n do s[k] = (cf * Vector3.new(0, L.low + L.step * (k - 0.5), 0) - at):Dot(up) > 0 end
			-- jamais une rondelle d'un seul étage : la lame glisse alors dans l'articulation (au ras du cou, elle passe entre la tête et les épaules)
			local over = 0
			for k = 1, L.n do if s[k] then over += 1 end end
			if over > 0 and over < 2 or over < L.n and over > L.n - 2 then
				for k = 1, L.n do s[k] = over >= L.n / 2 end
			end
			any = any or s[1] ~= s[L.n]
			sides[name] = s
		end
		return any
	end
	if not sort() and (not sides.Head or sides.Head[1] == sides.Torso[1]) then -- la lame a frôlé le corps : elle passe par le milieu
		at = torso.Position
		sort()
	end

	-- les morceaux
	local function piece(name, a, z, side)
		local L, limb = LIMB[name], char[name]
		local h, mid = L.step * (z - a + 1), L.low + L.step * (a - 1 + (z - a + 1) / 2)
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.CastShadow, p.CanTouch, p.CanQuery, p.Anchored, p.CanCollide = name, 1, false, false, true, true, true
		p.Size = Vector3.new(L.wide.X, math.max(h - 0.05, 0.15), L.wide.Z)
		p.CollisionGroup = "Pieces"
		p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.85, 0.05, 2, 1)
		local rel = CFrame.new(0, -mid, 0)
		p.CFrame = limb.CFrame * rel:Inverse()
		p.Parent = b.box
		local x = { name = name, part = p, rel = rel, a = a, z = z, side = side }
		table.insert(b.pieces, x)
		return x
	end
	local by = {}
	for _, name in ORDER do
		local s, L = sides[name], LIMB[name]
		if not s then continue end
		local edge
		for k = 2, L.n do if s[k] ~= s[k - 1] then edge = k break end end
		if edge then
			local low, high = piece(name, 1, edge - 1, s[1]), piece(name, edge, L.n, s[L.n])
			by[name] = { low, high }
			b.split[name] = { low = low, high = high, y = L.low + L.step * (edge - 1), layers = {} }
			b.real[name] = if L.keep >= edge then high else low
		else
			by[name] = { piece(name, 1, L.n, s[1]) }
			b.real[name] = by[name][1]
		end
	end
	local function holder(name, k) -- le morceau qui contient cet étage
		for _, x in by[name] do if k >= x.a and k <= x.z then return x end end
	end
	b.box.Parent = folder

	-- les articulations : molles, avec une limite, exactement là où elles sont dans la pose du moment
	for _, name in ORDER do
		local L = LIMB[name]
		if name == "Torso" or not by[name] then continue end
		local limb = holder(name, if L.top then L.n else 1)
		local hub = holder("Torso", L.at)
		if limb.side ~= hub.side then -- la lame est passée juste entre les deux
			table.insert(b.gaps, { name = name, limb = limb, hub = hub })
			continue
		end
		local spot = char[name].CFrame * L.joint
		local way = char[name].CFrame.UpVector * (if L.top then -1 else 1)
		local face = CFrame.lookAlong(spot, way) * CFrame.Angles(0, math.pi / 2, 0) -- l'axe X suit le membre
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame = hub.part.CFrame:ToObjectSpace(face), limb.part.CFrame:ToObjectSpace(face)
		a0.Parent, a1.Parent = hub.part, limb.part
		local ball = Instance.new("BallSocketConstraint")
		ball.LimitsEnabled, ball.UpperAngle, ball.TwistLimitsEnabled, ball.TwistLowerAngle, ball.TwistUpperAngle = true, L.limit, true, -35, 35
		ball.MaxFrictionTorque = 6
		ball.Attachment0, ball.Attachment1, ball.Parent = a0, a1, limb.part
		join(hub.part, limb.part)
	end
	-- deux morceaux déjà l'un dans l'autre ne se repoussent pas : sinon le corps exploserait
	local near = OverlapParams.new()
	near.FilterType, near.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { b.box }
	for _, x in b.pieces do
		for _, o in workspace:GetPartsInPart(x.part, near) do
			if o ~= x.part and o.Name ~= x.name then join(x.part, o) end
		end
	end
	for _, x in b.pieces do x.part.CanQuery = false end

	-- l'image : les étages prennent la place des membres tranchés
	local function layers(name, prefix, look, group, faces)
		local sa = look:FindFirstChildOfClass("SurfaceAppearance")
		local S = b.split[name]
		for k = 1, LIMB[name].n do
			local src = Kit:FindFirstChild(prefix .. "_" .. k)
			if not src then continue end
			local p = src:Clone()
			p.Color, p.Material = look.Color, look.Material
			local tex = if not sa and look:IsA("MeshPart") and look.TextureID ~= "" then look.TextureID else nil
			if tex then p.TextureID = tex end
			local s = sa and sa:Clone()
			if s then s.Parent = p end
			local l = { part = p, sa = s, color = p.Color, tint = s and s.Color, tex = tex, on = true, ink = 0, piece = if k <= S.low.z then S.low else S.high, off = src:GetAttribute("Offset"), group = group }
			for _, d in faces or {} do
				if d:IsA("Decal") then
					local e = d:Clone()
					e.Transparency, e.LocalTransparencyModifier = 0, 0
					e.Parent = p
					l.face = l.face or {}
					table.insert(l.face, e)
				end
			end
			p.Parent = b.box
			table.insert(S.layers, l)
			table.insert(b.list, l)
		end
	end
	local function vanish(x)
		for _, y in { x, table.unpack(x:GetChildren()) } do
			if y:IsA("BasePart") or y:IsA("Decal") then y.LocalTransparencyModifier = 1 end
		end
	end
	local female = char:GetAttribute("Female")
	-- une face de coupure : une couleur sombre, rien d'autre. Et le sang qui en sort, fort au début, puis il s'épuise
	-- y : hauteur dans le repère du membre ; side : 1 = la face regarde vers le haut, -1 = vers le bas ; x : décalage (cuisses sous le torse)
	local function face(x, y, side, size, big, off)
		local c = Instance.new("Part")
		c.Name, c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Material, c.Color = "Cap", true, false, false, false, false, Enum.Material.SmoothPlastic, Color3.fromRGB(86, 8, 13)
		local flat = CFrame.new(off or 0, y - side * 0.024, 0)
		if type(size) == "number" then
			c.Shape, c.Size, flat = Enum.PartType.Cylinder, Vector3.new(0.04, size, size), flat * CFrame.Angles(0, 0, math.pi / 2)
		else
			c.Size = Vector3.new(size.X, 0.04, size.Z)
		end
		c.Parent = b.box
		table.insert(b.caps, { c, x.name })
		table.insert(b.list, { part = c, piece = x, off = flat, cap = true })
		local from = Vector3.new(off or 0, y, 0) + x.rel.Position
		task.delay(HOLD * 0.7, function()
			if x.part.Parent then Sang.leak(x.part, from, Vector3.yAxis * side, if side == 1 then 4.5 else 3.4, 95 * big) end
		end)
	end
	for _, g in b.gaps do
		local L = LIMB[g.name]
		if g.name == "Head" then
			face(g.limb, -0.6, -1, 0.86, 0.5)
			face(g.hub, 1.035, 1, 0.92, 0.7)
		else
			face(g.limb, if L.top then 1.0 else -1.0, if L.top then 1 else -1, Vector3.new(0.94, 0, 0.94), 0.45)
			if g.name:find("Leg") then face(g.hub, -1.0, -1, Vector3.new(0.94, 0, 0.94), 0.45, if g.name:find("Right") then 0.5 else -0.5) end
		end
	end
	for name, S in b.split do
		local limb, short = char[name], name:gsub(" ", "")
		if name == "Head" then
			local plate = char:FindFirstChild("Face")
			local bare = not plate or plate.Transparency >= 1 -- sous le masque, pas de visage
			layers(name, "Head", plate or limb, name, if bare then nil else plate:GetChildren())
			if plate then vanish(plate) end
		else
			local wear = char:FindFirstChild("Wear" .. short)
			local shape = if name == "Torso" and female then "TorsoF" else short
			layers(name, shape, wear or limb, name)
			if wear then vanish(wear) end
			local coat, model = char:FindFirstChild("Coat" .. short), char:GetAttribute("Coat")
			if coat and model then
				layers(name, model .. shape, coat, "Coat" .. short)
				vanish(coat)
			end
		end
		vanish(limb)
		-- les deux faces de la coupure
		local L = LIMB[name]
		local waist = if name == "Torso" and female then 1 - 0.3 * math.clamp(1 - math.abs(S.y + 0.247) / 0.72, 0, 1) else 1
		local size = if L.round then 1.14 else Vector3.new((L.wide.X + 0.05) * waist, 0, (L.wide.Z + 0.02) * waist)
		face(S.low, S.y, 1, size, if name == "Torso" then 1 else 0.45)
		face(S.high, S.y, -1, size, if name == "Torso" then 1 else 0.45)
		-- et il coule le long du morceau du bas
		if name ~= "Head" and S.low.z >= 3 then
			local h = L.step * S.low.z
			local tall = h / 0.7 -- le haut de la plaie, dans le dessin, se cale sur la coupure, et la coulure descend jusqu'en bas
			local size = Vector3.new(L.wide.X + 0.13, tall, L.wide.Z + 0.13)
			if char:GetAttribute("Coat") and name ~= "Right Leg" and name ~= "Left Leg" then size += Vector3.new(0.26, 0, 0.42) end
			local low = S.low
			local f = Sang.flow(function() return low.part.Parent and low.part.CFrame * low.rel * CFrame.new(0, S.y - tall * 0.26, 0) end, size, { Enum.NormalId.Front, Enum.NormalId.Back }, false)
			table.insert(b.frames, f)
		end
	end
	bodies[char] = b
	Coupe.place(b)

	-- ce que fait le corps, morceau par morceau
	local flat = dir * Vector3.new(1, 0, 1)
	flat = if flat.Magnitude > 0.05 then flat.Unit else -root.CFrame.LookVector
	local spin = Vector3.yAxis:Cross(flat)
	Sang.spray(at, (-flat + Vector3.new(0, 0.5, 0)).Unit, 46)
	Sang.spray(at, (flat + Vector3.new(0, 0.4, 0)).Unit, 46)
	Son.Cue("SectumHit", root)
	task.delay(HOLD, function()
		if bodies[char] ~= b then return end
		b.free = true
		for _, x in b.pieces do x.part.Anchored = false end
		for _, x in b.pieces do
			local over = x.side
			local v, w = flat * (if over then 6.5 else 1.2) + up * (if over then 3 else -0.5), spin * (if over then 2.6 else -1.3)
			if b.split[x.name] and x.name ~= "Torso" then v, w = v * rng:NextNumber(1, 1.5) + Vector3.new(rng:NextNumber(-2, 2), 1.5, rng:NextNumber(-2, 2)), w * 2 end
			x.part.AssemblyLinearVelocity, x.part.AssemblyAngularVelocity = v, w + Vector3.new(0, rng:NextNumber(-0.9, 0.9), 0)
		end
		-- debout, les jambes tiennent encore un instant, puis basculent autour des pieds
		if up.Y > 0.6 then
			task.delay(0.2, function()
				local low, feet, n = {}, Vector3.zero, 0
				for _, x in b.pieces do
					if x.side or not (x.name == "Torso" or x.name:find("Leg")) then continue end
					table.insert(low, x)
					if x.a == 1 and x.name ~= "Torso" then feet, n = feet + (x.part.CFrame * Vector3.new(0, -x.part.Size.Y / 2, 0)), n + 1 end
				end
				if n == 0 then return end
				feet /= n
				local way = if rng:NextNumber() < 0.7 then -1 else 1 -- le plus souvent vers celui qui a lancé le sort
				local t = 0
				while t < 0.5 and b.box.Parent do -- tout le bas tourne d'un bloc, de plus en plus vite, puis la physique finit
					local w = spin * way * (1.6 + 7 * t)
					for _, x in low do
						x.part.AssemblyAngularVelocity = w
						x.part.AssemblyLinearVelocity = w:Cross(x.part.Position - feet)
					end
					t += RunService.PreSimulation:Wait()
				end
			end)
		end
		Sang.spot(at + flat * 2.4, rng:NextNumber(3, 4), 0.25, 2)
		Sang.spot(at + flat * 4.5 + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)), 2.6, 0.25, 4)
	end)
	-- une flaque sous chaque grand morceau, une fois à terre
	task.delay(1.3, function()
		if bodies[char] ~= b or b.dust then return end
		local done, spots = {}, {}
		for name, S in b.split do
			for _, x in { S.low, S.high } do table.insert(spots, { name, x, S.y }) end
		end
		for _, g in b.gaps do
			table.insert(spots, { "Torso", g.hub, if g.name == "Head" then 1 else -1 })
			table.insert(spots, { g.name, g.limb, if g.name == "Head" then -0.6 else 1 })
		end
		for _, s in spots do
			local name, x = s[1], s[2]
			do
				local p = (x.part.CFrame * x.rel * CFrame.new(0, s[3], 0)).Position
				local alone = true
				for _, q in done do if (q - p).Magnitude < 1.8 then alone = false end end
				if alone then
					table.insert(done, p)
					Sang.spot(p, if name == "Torso" then 5.6 else 3.2, 6, if #done % 2 == 1 then 1 else 3)
				end
			end
		end
	end)
end

-- met toutes les images à leur place
function Coupe.place(b)
	table.clear(b.parts)
	local cfs = {}
	for i, l in b.list do
		b.parts[i], cfs[i] = l.part, l.piece.part.CFrame * l.piece.rel * l.off
	end
	workspace:BulkMoveTo(b.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Coupe.of(char) return bodies[char] end
-- appelé par Corps à chaque pas : rend la place voulue des vrais membres, { [nom] = CFrame }
function Coupe.step(char, dt)
	local b = bodies[char]
	b.t += dt
	if b.free and not b.done then
		local quiet = true
		for _, x in b.pieces do
			if x.part.AssemblyLinearVelocity.Magnitude > 0.35 or x.part.AssemblyAngularVelocity.Magnitude > 0.5 then quiet = false break end
		end
		b.still = if quiet then b.still + dt else 0
		if b.still > 0.5 or b.t > REST then
			b.done = true
			for _, x in b.pieces do x.part.Anchored, x.part.CanCollide = true, false end
		end
	end
	Coupe.place(b)
	local at = {}
	for name, x in b.real do at[name] = x.part.CFrame * x.rel end
	return at
end
-- effacé ensuite par Delere : les coupures et les coulures partent avec lui
function Coupe.dust(char)
	local b = bodies[char]
	b.dust = true
	for _, f in b.frames do Sang.dry(f) end
	for _, c in b.caps do
		task.delay(if c[2] == "Head" then 0.4 elseif c[2]:find("Arm") then 0.75 elseif c[2] == "Torso" then 0.95 else 1.3, function() c[1].Transparency = 1 end)
	end
end

---------------------------------------------------------------- viser un corps par terre : il ne bloque aucun rayon, on le cherche donc à la main
-- rend le point visé, le personnage et la distance, ou rien
function Coupe.aim(from, way, far)
	local best, spot, who = 0.95, nil, nil -- le membre le plus près du centre du viseur, pas le premier sur le chemin
	for _, char in CollectionService:GetTagged("Fighter") do
		local kind = char:GetAttribute("Slain")
		if not kind or kind == "Dust" then continue end
		local b = bodies[char]
		local list = {}
		if b then
			for _, x in b.pieces do table.insert(list, { x.part.CFrame, x.part.Size.Y / 2 }) end
		else
			for name in LIMB do
				local p = char:FindFirstChild(name)
				if p then table.insert(list, { p.CFrame, p.Size.Y / 2 }) end
			end
		end
		for _, q in list do
			for i = -1, 1 do
				local c = q[1] * Vector3.new(0, i * math.max(q[2] - 0.4, 0), 0)
				local t = (c - from):Dot(way)
				local off = (from + way * t - c).Magnitude
				if t > 0 and t < far + 1.5 and off < best then best, spot, who = off, c, char end
			end
		end
	end
	return spot, who
end

local function watch(char)
	local function change()
		if char:GetAttribute("Slain") == "Cut" then cut(char) end
	end
	char:GetAttributeChangedSignal("Slain"):Connect(change)
	char.Destroying:Once(function()
		local b = bodies[char]
		bodies[char] = nil
		if b then b.box:Destroy() end
	end)
	change()
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watch, c) end
RunService.Heartbeat:Connect(function()
	for char, b in bodies do
		if not char.Parent then
			bodies[char] = nil
			b.box:Destroy()
		end
	end
end)
return Coupe
