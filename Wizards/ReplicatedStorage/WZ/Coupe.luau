-- Les morts, vus par les joueurs : aucune animation, le corps devient mou et tombe avec la vraie physique (Slain).
-- Secarer (Cut) le tranche d'abord en deux, là où la lame l'a touché.
-- Le serveur dit seulement d'où ça part (attributs CutDir, Momentum, et pour la lame CutAt et CutUp). Chaque joueur calcule la chute chez lui.
-- Le torse, la tête et les jambes existent aussi en étages (WZ.CutLayers), et chaque coupure a ses habits : la face, le bord trempé, les coulures (WZ.CutSkins).
-- Les membres entiers restent les vrais : visage, cheveux, cape et baguette suivent donc tout seuls (Corps lit leur place ici).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Sang = require(WZ:WaitForChild("Sang"))
local Son = require(WZ:WaitForChild("Son"))
local Kit, Skins = WZ:WaitForChild("CutLayers"), WZ:WaitForChild("CutSkins")
local Coupe = {}
local bodies = {} -- [personnage] = ses morceaux
local rng = Random.new()
local RUNS = { 0, 0.35, 1.2, 2.7 } -- moments où les coulures s'allongent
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

-- tout est chargé d'avance : sinon la première coupure de la partie se montre grise une seconde
task.spawn(function()
	local l = Skins.Maps:GetChildren()
	for _, box in { Skins, Kit } do
		for _, x in box:GetDescendants() do
			if x:IsA("MeshPart") then table.insert(l, x) end
		end
	end
	game:GetService("ContentProvider"):PreloadAsync(l)
end)

local function join(a, b)
	local x = Instance.new("NoCollisionConstraint")
	x.Part0, x.Part1, x.Parent = a, b, a
end
-- kind : « Slain » (entier) ou « Cut » (tranché)
local function fall(char, kind)
	local root, torso = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Torso")
	if not root or not torso or (torso.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 165 then return end
	local old = bodies[char]
	if old and (kind == "Slain" or old.sliced) then return end
	local dir = char:GetAttribute("CutDir") or -root.CFrame.LookVector
	local head = char:FindFirstChild("Head") or torso
	local at, up = torso.Position, Vector3.yAxis
	if kind == "Cut" then
		at, up = root.CFrame:PointToWorldSpace(char:GetAttribute("CutAt")), char:GetAttribute("CutUp")
		-- déjà par terre : la lame tombe en travers du corps, là où elle a touché
		if up.Magnitude < 0.1 then
			local axis = (head.Position - torso.Position).Unit
			up = axis - dir * axis:Dot(dir)
			up = if up.Magnitude > 0.4 then up.Unit else axis
		end
	end
	local b = { char = char, root = root, t = 0, box = Instance.new("Folder"), pieces = {}, real = {}, split = {}, parts = {}, list = {}, gaps = {}, caps = {}, runs = {}, still = 0, sliced = kind == "Cut" }
	b.box.Name = "Body"

	-- de quel côté de la lame est chaque étage ; true = au-dessus. Un seul endroit est tranché : le corps fait deux morceaux, pas six
	local sides = {}
	local function sort(name)
		local L, cf, s = LIMB[name], char[name].CFrame, {}
		local over = 0
		for k = 1, L.n do
			s[k] = (cf * Vector3.new(0, L.low + L.step * (k - 0.5), 0) - at):Dot(up) > 0
			if s[k] then over += 1 end
		end
		if over < 2 or over > L.n - 2 then -- jamais une rondelle : la lame glisse alors dans l'articulation
			for k = 1, L.n do s[k] = over >= L.n / 2 end
		end
		sides[name] = s
		return s[1] ~= s[L.n]
	end
	local function whole(name, side)
		if not char:FindFirstChild(name) then return end
		sides[name] = {}
		for k = 1, LIMB[name].n do sides[name][k] = side end
	end
	if kind == "Slain" then
		for _, name in ORDER do whole(name, true) end
	else
		local trunk = sort("Torso")
		local neck = not trunk and char:FindFirstChild("Head") ~= nil and (sort("Head") or sides.Head[1] ~= sides.Torso[10])
		local legs = false
		if not trunk and not neck then
			for _, name in { "Right Leg", "Left Leg" } do
				if char:FindFirstChild(name) and (sort(name) or sides[name][10] ~= sides.Torso[1]) then legs = true end
			end
		end
		if not (trunk or neck or legs) then -- la lame a frôlé le corps : elle passe par le milieu
			at = torso.Position
			sort("Torso")
		end
		if not neck then whole("Head", sides.Torso[10]) end
		if not legs then
			whole("Right Leg", sides.Torso[1])
			whole("Left Leg", sides.Torso[1])
		end
		whole("Right Arm", sides.Torso[8])
		whole("Left Arm", sides.Torso[8])
	end

	-- les morceaux
	local function piece(name, a, z, side)
		local L, limb = LIMB[name], char[name]
		local h, mid = L.step * (z - a + 1), L.low + L.step * (a - 1 + (z - a + 1) / 2)
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.CastShadow, p.CanTouch, p.CanQuery, p.Anchored, p.CanCollide = name, 1, false, false, true, true, true
		p.Size = Vector3.new(L.wide.X, math.max(h - 0.05, 0.15), L.wide.Z)
		p.CollisionGroup = "Pieces"
		p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.6, 0.04, 2, 1)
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
		ball.MaxFrictionTorque = 4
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

	-- l'image : les étages prennent la place du membre tranché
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
	local female, coat = char:GetAttribute("Female"), char:GetAttribute("Coat")
	for name, S in b.split do
		local limb, short = char[name], name:gsub(" ", "")
		if name == "Head" then
			local plate = char:FindFirstChild("Face")
			local bare = not plate or plate.Transparency >= 1 or plate:GetAttribute("Bare") -- sous le masque, pas de visage
			layers(name, "Head", plate or limb, name, if bare then nil else plate:GetChildren())
			if plate then vanish(plate) end
		else
			local wear = char:FindFirstChild("Wear" .. short)
			local shape = if name == "Torso" and female then "TorsoF" else short
			layers(name, shape, wear or limb, name)
			if wear then vanish(wear) end
			local jacket = char:FindFirstChild("Coat" .. short)
			if jacket and coat then
				layers(name, coat .. shape, jacket, "Coat" .. short)
				vanish(jacket)
			end
		end
		vanish(limb)
	end

	-- les habits d'une coupure. skin : une pièce de WZ.CutSkins, posée sur un morceau ; shift : décalage dans le repère du membre
	local function skin(name, x, shift, kindOf)
		local src = Skins:FindFirstChild(name)
		if not src then return end
		local p = src:Clone()
		if kindOf == "run" then -- les coulures : quatre dessins de plus en plus longs
			local f = { p = p, stage = 1, looks = {} }
			for i = 1, 4 do
				f.looks[i] = Skins.Maps["Run" .. i]:Clone()
				f.looks[i].Color = Sang.INK
			end
			f.looks[1].Parent = p
			table.insert(b.runs, f)
		elseif kindOf == "edge" then
			local s = Skins.Maps.Edge:Clone()
			s.Color, s.Parent = Sang.INK, p
		end
		p.Parent = b.box
		table.insert(b.caps, { p, x.name })
		table.insert(b.list, { part = p, piece = x, off = CFrame.new(shift or Vector3.zero) * src:GetAttribute("Offset") })
	end
	local function leak(x, y, side, big, off)
		Sang.leak(x.part, Vector3.new(off or 0, y, 0) + x.rel.Position, Vector3.yAxis * side, if side == 1 then 4.5 else 3.4, 60 * big)
	end
	local trunk = if female then "TorsoF" else "Torso"
	local outer = if coat and char:FindFirstChild("CoatTorso") then coat .. trunk else trunk -- ce qu'on voit de l'extérieur
	for name, S in b.split do
		local k, big = S.low.z, if name == "Torso" then 1 else 0.45
		if name == "Torso" then
			for i, x in { S.low, S.high } do
				local gap = Vector3.new(0, if i == 1 then -0.004 else 0.004, 0)
				skin("Cap_" .. trunk .. "_" .. k, x, gap)
				if outer ~= trunk then skin("CapC_" .. outer .. "_" .. k, x, gap * 2) end
			end
			skin("Lo_" .. outer .. "_" .. k, S.low, nil, "run")
			skin("Hi_" .. outer .. "_" .. k, S.high, nil, "edge")
		elseif name == "Head" then
			skin("Cap_Head_" .. k, S.low, Vector3.new(0, -0.004, 0))
			skin("Cap_Head_" .. k, S.high, Vector3.new(0, 0.004, 0))
			skin("Lo_Head_" .. k, S.low, nil, "run")
			skin("Hi_Head_" .. k, S.high, nil, "edge")
		else -- une seule face pour toutes les hauteurs : la jambe est droite
			local rise = LIMB[name].step * (k - 2)
			skin("Cap_Leg_2", S.low, Vector3.new(0, rise - 0.004, 0))
			skin("Cap_Leg_2", S.high, Vector3.new(0, rise + 0.004, 0))
			skin("Lo_Leg_" .. k, S.low, nil, "run")
			skin("Hi_Leg_" .. k, S.high, nil, "edge")
		end
		leak(S.low, S.y, 1, big)
		leak(S.high, S.y, -1, big)
	end
	for i, g in b.gaps do
		if g.name == "Head" then
			skin("Cap_Neck_0", g.limb, Vector3.new(0, -0.632, 0))
			skin("Hi_Head_0", g.limb, nil, "edge")
			skin("Cap_Neck_0", g.hub, Vector3.new(0, 1.03, 0))
			skin("Lo_" .. outer .. "_10", g.hub, nil, "run")
			leak(g.limb, -0.62, -1, 0.4)
			leak(g.hub, 1.03, 1, 0.8)
		else
			local x = if g.name:find("Right") then 0.5 else -0.5
			local rise = LIMB[g.name].step * 8
			skin("Cap_Leg_2", g.limb, Vector3.new(0, rise + 0.012, 0))
			skin("Lo_Leg_10", g.limb, nil, "run")
			skin("Cap_Leg_2", g.hub, Vector3.new(x, -0.414, 0))
			if i == 1 then skin("Hi_" .. outer .. "_0", g.hub, nil, "edge") end
			leak(g.limb, 1, 1, 0.45)
			leak(g.hub, -1, -1, 0.45, x)
		end
	end
	if old then old.box:Destroy() end -- il était déjà par terre, entier
	bodies[char] = b
	Coupe.place(b)

	-- le choc, puis plus rien : la physique décide du reste
	local flat = dir * Vector3.new(1, 0, 1)
	flat = if flat.Magnitude > 0.05 then flat.Unit else -root.CFrame.LookVector
	local spin = Vector3.yAxis:Cross(flat) -- tourner dans ce sens, c'est tomber dans le sens du coup
	local run = if old then Vector3.zero else char:GetAttribute("Momentum") or Vector3.zero
	local stand = torso.CFrame.UpVector.Y > 0.6 and not old
	for _, x in b.pieces do x.part.Anchored = false end
	if kind == "Slain" then
		-- la poitrine part en arrière, les genoux cèdent vers l'avant
		local side = Vector3.new(0, rng:NextNumber(-1.2, 1.2), 0)
		for _, x in b.pieces do
			local leg = x.name:find("Leg") ~= nil
			x.part.AssemblyLinearVelocity = run + (if leg then flat * -2.5 elseif x.name == "Head" then flat * 9 else flat * 7) + Vector3.new(0, if leg then 0 else 1.5, 0)
			x.part.AssemblyAngularVelocity = (if leg then spin * -3 else spin * 2.4) + side
		end
	else
		-- le bas, s'il est debout, bascule autour de l'arête de ses semelles
		local way = if rng:NextNumber() < 0.65 then -1 else 1
		local sole, low = Vector3.zero, math.huge
		for _, x in b.pieces do
			if not x.side and x.part.Position.Y - x.part.Size.Y / 2 < low then low = x.part.Position.Y - x.part.Size.Y / 2 end
		end
		sole = Vector3.new(torso.Position.X, low, torso.Position.Z) + flat * way * 0.47
		for _, x in b.pieces do
			local v, w
			if x.side then
				v, w = flat * 6 + up * 2.6, spin * 2.2
			elseif stand then
				w = spin * way * 5
				v = w:Cross(x.part.Position - sole)
			else
				v, w = flat * 1.5 - up * 2.4, Vector3.zero
			end
			x.part.AssemblyLinearVelocity, x.part.AssemblyAngularVelocity = run + v, w + Vector3.new(0, rng:NextNumber(-0.8, 0.8), 0)
		end
		local mark = at
		for _, S in b.split do mark = (S.low.part.CFrame * S.low.rel * CFrame.new(0, S.y, 0)).Position end
		Sang.spray(mark, (-flat + Vector3.new(0, 0.5, 0)).Unit, 26)
		Sang.spray(mark, (flat + Vector3.new(0, 0.4, 0)).Unit, 40)
		Son.Cue("SectumHit", root)
		Sang.spot(mark + flat * 2.4, rng:NextNumber(2.8, 3.8), 0.25, 2)
		Sang.spot(mark + flat * 4.6 + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)), 2.6, 0.25, 4)
	end
	-- une flaque sous chaque morceau, une fois à terre
	if kind == "Cut" then task.delay(1.1, function()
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
			local p = (s[2].part.CFrame * s[2].rel * CFrame.new(0, s[3], 0)).Position
			local alone = true
			for _, q in done do if (q - p).Magnitude < 1.8 then alone = false end end
			if alone then
				table.insert(done, p)
				Sang.spot(p, if s[1] == "Torso" then 5.6 else 3.2, 6, if #done % 2 == 1 then 1 else 3)
			end
		end
	end) end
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
	for _, f in b.runs do -- le sang descend
		local stage = 1
		for i, t in RUNS do if b.t >= t then stage = i end end
		if stage ~= f.stage and f.p.Parent then
			f.looks[f.stage].Parent = nil
			f.looks[stage].Parent = f.p
			f.stage = stage
		end
	end
	if not b.done then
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
		local kind = char:GetAttribute("Slain")
		if kind == "Slain" or kind == "Cut" then fall(char, kind) end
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
