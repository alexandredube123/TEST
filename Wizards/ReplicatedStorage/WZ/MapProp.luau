-- La carte pliée dans les mains. Fabriquée chez chaque joueur, seulement pendant qu'on s'en sert : rien à répliquer.
-- Huit panneaux de papier, et une feuille d'encre devant chacun. Le haut se relève, puis les trois plis s'ouvrent.
local Players = game:GetService("Players")
local WZ = script.Parent
local W, H, LAYER, REST = 0.54, 0.7, 0.018, 0.16 -- panneau, épaisseur d'une couche pliée, pli qui reste
local GRIP = CFrame.new(0.1643, -0.9742, -0.3711, 0.9973, -0.0194, 0.071, -0.0735, -0.2811, 0.9569, 0.0014, -0.9595, -0.2817)
local TAP, TAP_AT = Vector2.new(0.81, 0.05), 1.9 -- où et quand la baguette touche le papier
local PI = math.pi
local MapProp = { Tap = TAP_AT }

local function ramp(a, b, t)
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
-- plis de 1 (fermé) à 0 (ouvert)
local function state(clip, t)
	if clip == "MapOpen" then
		return t > 0.33, 1 - ramp(0.68, 0.88, t), { 1 - ramp(1.06, 1.27, t), 1 - ramp(1.09, 1.31, t), 1 - ramp(1.13, 1.36, t) }
	elseif clip == "MapRead" then
		return true, 0, { 0, 0, 0 }
	elseif clip == "MapClose" then
		return t < 0.68, ramp(0.32, 0.46, t), { ramp(0.12, 0.32, t), ramp(0.09, 0.3, t), ramp(0.06, 0.27, t) }
	end
	return false
end

local function build(rig, arm)
	local m = { panels = {}, folder = Instance.new("Folder") }
	m.folder.Name = "MapProp"
	for _, src in WZ.MapModel:GetChildren() do
		local p = src:Clone()
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C1 = arm, p, p:GetAttribute("Offset"):Inverse()
		w.Parent = p
		p.Transparency = if p:GetAttribute("Ink") then 1 else 0
		p.Parent = m.folder
		table.insert(m.panels, { part = p, weld = w, row = p:GetAttribute("Row"), col = p:GetAttribute("Col"), ink = p:GetAttribute("Ink") })
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 214, 150), 5, 0, false
	glow.Parent = m.folder.Paper01
	m.glow = glow
	m.folder.Parent = rig.char
	rig.map = m
	return m
end

-- la main droite passe au-dessus du bord de la feuille, sinon la baguette traverserait le papier. Rend le bras, un peu relevé
local EDGE, OVER = 4 * W, 0.13 -- bord droit, et hauteur à laquelle la baguette le franchit (les plis montent à 0.09)
function MapProp.lift(left, right, held, shoulder, clip, t)
	local k = if clip == "MapOpen" then ramp(1.5, 1.74, t) elseif clip == "MapClose" then 1 - ramp(0.08, 0.4, t) else 1
	local page = left * GRIP
	local short = (OVER + 0.03 - page:PointToObjectSpace(held.Position).Z) * k
	local reach = held.Position - shoulder
	local axis = reach:Cross(page.LookVector * -1)
	if short <= 0 or axis.Magnitude < 1e-3 then return right end
	local turn = CFrame.new(shoulder) * CFrame.fromAxisAngle(axis.Unit, math.min(0.4, short / axis.Magnitude)) * CFrame.new(-shoulder)
	return turn * right
end

-- torse -> main gauche (left), torse -> main sur la baguette (held). Rend la même prise, tournée pour que la pointe reste devant la carte
function MapProp.touch(left, held, wand, clip, t)
	local tip = wand:FindFirstChild("Tip")
	local grip = wand:GetAttribute("Grip")
	if not tip or not grip then return end
	local long = (tip.Position - grip).Magnitude
	local page = left * GRIP
	local hand, aim = page:PointToObjectSpace(held.Position), page:VectorToObjectSpace(held.UpVector)
	local point = hand + aim * long
	-- hauteur voulue au-dessus du papier : libre, sauf au moment du toc
	local tap = if clip == "MapOpen" then ramp(TAP_AT - 0.2, TAP_AT - 0.02, t) * (1 - ramp(TAP_AT + 0.1, TAP_AT + 0.3, t)) else 0
	local over = point.X > -0.3 and point.X < 4 * W + 0.3 and math.abs(point.Y) < H + 0.4
	local height = if over then math.max(point.Z, 0.18) else point.Z
	local drop = 0.42 * (1 - ramp(TAP_AT - 0.16, TAP_AT, t)) + 0.3 * ramp(TAP_AT + 0.03, TAP_AT + 0.2, t) + 0.047
	height += (drop - height) * tap
	-- au passage du bord droit, la baguette est encore au-dessus de la feuille
	if over and hand.X > EDGE and point.X < EDGE then
		local part = (hand.X - EDGE) / math.max(hand.X - point.X, 0.05)
		local need = (OVER - hand.Z * (1 - part)) / math.max(part, 0.05)
		if tap < 1 then height = math.max(height, height + (math.min(need, hand.Z + long * 0.8) - height) * (1 - tap)) end
	end
	if math.abs(height - point.Z) < 0.002 and tap == 0 then return end
	-- la pointe : sur la sphère de rayon « long » autour de la main, à cette hauteur, vers l'endroit visé
	local gap = math.clamp(hand.Z - height, -long * 0.98, long * 0.98)
	local flat = math.sqrt(long * long - gap * gap)
	local goal = Vector2.new(point.X, point.Y):Lerp(TAP, tap) - Vector2.new(hand.X, hand.Y)
	goal = if goal.Magnitude > 0.01 then goal.Unit else Vector2.new(-1, 0)
	local want = Vector3.new(goal.X * flat, goal.Y * flat, -gap).Unit
	local axis = aim:Cross(want)
	if axis.Magnitude < 1e-4 then return end
	local turn = CFrame.fromAxisAngle(page:VectorToWorldSpace(axis.Unit), math.acos(math.clamp(aim:Dot(want), -1, 1)))
	return CFrame.new(held.Position) * turn * held.Rotation
end

function MapProp.step(rig, clip, t)
	local arm = rig.char:FindFirstChild("Left Arm")
	local shown, top, folds = state(clip, t)
	if not shown or not arm then
		if rig.map then
			rig.map.folder:Destroy()
			rig.map = nil
		end
		return
	end
	local m = rig.map or build(rig, arm)
	-- le papier rebondit un peu quand la baguette le touche
	local after = if clip == "MapOpen" then t - TAP_AT else -1
	local jolt = if after > 0 then -0.16 * math.exp(-9 * after) * math.sin(after * 24) else 0
	local root = GRIP * CFrame.Angles(jolt, 0, 0)
	local place = {}
	local x, z, turn = 0, 0, 0
	for c = 0, 3 do
		local shut = if c > 0 then folds[c] else 0
		if c > 0 then turn += (if c % 2 == 1 then 1 else -1) * (PI * shut + REST * (1 - shut)) end
		local r = CFrame.Angles(0, -turn, 0)
		local d = r * Vector3.new(W, 0, 0)
		place[c] = CFrame.new(x + d.X / 2, 0, z + d.Z / 2 + LAYER * c * shut) * r
		x += d.X
		z += d.Z
	end
	local lift = CFrame.new(0, 0, top * LAYER * 4) * CFrame.Angles(top * PI, 0, 0)
	for _, p in m.panels do
		local at = CFrame.new(0, H / 2 * (if p.row == 1 then 1 else -1), 0) * place[p.col]
		p.weld.C0 = root * (if p.row == 1 then lift * at else at)
		if p.ink then
			local k = 1
			if clip == "MapOpen" then
				local from = Vector2.new((p.col + 0.5) * W, if p.row == 1 then H / 2 else -H / 2) - TAP
				local begin = TAP_AT + from.Magnitude * 0.2
				k = ramp(begin, begin + 0.28, t)
			elseif clip == "MapClose" then
				k = 1 - ramp(0, 0.16, t)
			end
			p.part.Transparency = 1 - k
		end
	end
	m.glow.Brightness = if after > 0 then 2.2 * math.exp(-5 * after) else 0
end
return MapProp
