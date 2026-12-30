-- Forme de fumée (client) : le corps se défait en fumée, morceau par morceau, des pieds à la tête, devient un nuage noir qui vole, puis se reforme.
-- Fonctionne pour tous les personnages.
-- Le serveur met l'attribut Smoke sur le personnage ; chez soi, SmokeLocal évite d'attendre la réponse du serveur.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Folie = require(script.Parent:WaitForChild("Folie"))
local Son = require(script.Parent:WaitForChild("Son"))
local Coupe = require(script.Parent:WaitForChild("Coupe"))
local Players = game:GetService("Players")

local SHEET = "rbxassetid://74389794139381" -- planche 4x4 de fumée
local STRAND = "rbxassetid://73632088090212" -- filaments en longueur
local NS, K, NR = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new
local UP = Vector3.yAxis
local VEIL_AT, CLOUD_AT, HIDE_AT = 0.2, 0.44, 0.62 -- un voile, puis le nuage qui prend sa place ; après HIDE_AT il ne reste que lui
local TRAIL = 1.15 -- durée des filaments

local folder = Instance.new("Folder")
folder.Name = "Smoke"
folder.Parent = workspace

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function cloud(at, props)
	local e = {
		Texture = SHEET, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		LightEmission = 0, LightInfluence = 0.75, Rotation = NR(0, 360), SpreadAngle = Vector2.new(180, 180), Enabled = false,
	}
	for k, v in props do e[k] = v end
	return new("ParticleEmitter", e, at)
end
-- la fumée a la couleur de l'esprit : blanche quand il est sain, noire quand il est fou. Rend { sombre, clair }
local BLACK = { Color3.fromRGB(10, 9, 13), Color3.fromRGB(30, 28, 34) }
local GREY = { Color3.fromRGB(74, 78, 86), Color3.fromRGB(112, 118, 126) }
local PALE = { Color3.fromRGB(238, 243, 250), Color3.fromRGB(255, 255, 255) }
local function inks(char)
	local m = Folie.of(char)
	if not m then return Color3.fromRGB(16, 19, 24), Color3.fromRGB(44, 50, 58) end
	local a, b, k = PALE, GREY, m * 2
	if m > 0.5 then a, b, k = GREY, BLACK, m * 2 - 1 end
	return a[1]:Lerp(b[1], k), a[2]:Lerp(b[2], k)
end
local INK = Color3.fromRGB(16, 19, 24)

local clouds = {} -- [personnage] = nuage
local function build(char)
	local INK, ASH = inks(char)
	local core = new("Part", { Name = "Core", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2 }, folder)
	local at = new("Attachment", {}, core)
	local c = {
		char = char, core = core, born = os.clock(), dir = UP, seed = math.random() * 100,
		-- la tête : petite, dense, presque opaque
		head = cloud(at, { Rate = 85, Lifetime = NR(0.2, 0.36), Speed = NR(0, 5), Size = NS({ K(0, 3.8), K(0.3, 5.8), K(1, 3.8) }), RotSpeed = NR(-160, 160), Color = ColorSequence.new(INK), Transparency = NS({ K(0, 0.35), K(0.2, 0.05), K(0.7, 0.3), K(1, 1) }), ZOffset = 1.2 }),
		-- le corps : des bosses de fumée qui restent derrière et s'ouvrent
		body = cloud(at, { Rate = 60, Lifetime = NR(0.6, 1.15), Speed = NR(1, 5), Drag = 1.5, Size = NS({ K(0, 3.8), K(0.2, 6.2), K(1, 8.6) }), RotSpeed = NR(-55, 55), Color = ColorSequence.new(INK, ASH), Transparency = NS({ K(0, 0.6), K(0.08, 0.2), K(0.45, 0.45), K(1, 1) }) }),
		-- un voile plus clair autour, qui traîne longtemps
		veil = cloud(at, { Rate = 14, Lifetime = NR(1.4, 2.2), Speed = NR(2, 5), Drag = 1, Size = NS({ K(0, 6), K(1, 16) }), RotSpeed = NR(-25, 25), Color = ColorSequence.new(ASH), Transparency = NS({ K(0, 0.9), K(0.15, 0.74), K(1, 1) }), ZOffset = -0.6 }),
		strands = {},
	}
	-- filaments : de fines lignes qui tournent autour et dessinent la queue du nuage
	for i = 1, 6 do
		local a, b = new("Attachment", {}, core), new("Attachment", {}, core)
		local w = 2.2 + 1.9 * (i % 3) / 2
		c.strands[i] = {
			a = a, b = b, w = w, phase = i * 2.4, speed = (if i % 2 == 0 then 1 else -1) * (9 + (i * 3.1) % 8), radius = 0.6 + (i * 0.41) % 1.1,
			trail = new("Trail", { Attachment0 = a, Attachment1 = b, FaceCamera = true, Lifetime = TRAIL * (0.6 + (i % 4) * 0.18), MinLength = 0.1, Texture = STRAND, TextureMode = Enum.TextureMode.Stretch, LightEmission = 0, LightInfluence = 0.75, Color = ColorSequence.new(INK, ASH), Transparency = NS({ K(0, 0), K(0.6, 0.2), K(1, 1) }), WidthScale = NS({ K(0, 0.7), K(0.25, 1.1), K(1, 1.5) }), Enabled = false }, core),
		}
	end
	-- blanche, elle éclaire un peu ; noire, elle avale la lumière
	local glow = 0.28 * math.max(0, 1 - 2 * (Folie.of(char) or 1))
	for _, e in { c.head, c.body, c.veil } do e.LightEmission = glow end
	for _, s in c.strands do s.trail.LightEmission = glow end
	c.wind = new("Sound", { SoundId = "rbxassetid://687874741", Looped = true, Volume = 0, PlaybackSpeed = 0.9, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 12, RollOffMaxDistance = 120 }, core)
	c.wind:Play()
	clouds[char] = c
	return c
end
local function toggle(c, on)
	for _, e in { c.head, c.body, c.veil } do e.Enabled = on end
	for _, s in c.strands do s.trail.Enabled = on end
end
-- bouffée au départ et à l'arrivée
local function puff(c, big)
	c.head:Emit(if big then 16 else 10)
	c.body:Emit(if big then 26 else 16)
	c.veil:Emit(if big then 9 else 5)
end

---------------------------------------------------------------- le corps se défait en fumée
-- WZ.SmokeLayers : le corps, la tête et les cheveux découpés en couches irrégulières (fait dans couches.py).
-- On échange le personnage contre ces couches, identiques à l'œil, puis elles partent une à une : son corps se troue et s'effiloche,
-- et la fumée sort de l'endroit exact qui vient de disparaître. Rien ne devient transparent.
local Layers = script.Parent:WaitForChild("SmokeLayers")
local LIMBS = { "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
-- [groupe] = { départ, durée } en secondes : les pieds d'abord, les cheveux en dernier
local WHEN = {
	["Right Leg"] = { 0, 0.25 }, ["Left Leg"] = { 0.03, 0.25 }, ["Right Arm"] = { 0.12, 0.27 }, ["Left Arm"] = { 0.15, 0.27 },
	Mask = { 0.4, 0.2 }, Torso = { 0.15, 0.27 }, CoatTorso = { 0.17, 0.27 }, CoatRightArm = { 0.14, 0.27 }, CoatLeftArm = { 0.17, 0.27 }, Head = { 0.36, 0.22 }, Hair = { 0.38, 0.24 },
}
-- sous une capuche relevée, la tête nue ne se montre jamais : elle s'efface d'abord, cachée, et revient en dernier
local HOODED = { away = { -0.2, 0.05 }, back = { 0.56, 0.05 }, hip = { 0.06, 0.22 } }
local function when(s, name, back)
	if s.hooded and name == "Head" then return if back then HOODED.back else HOODED.away end
	if name == "Mask" and not s.hooded then return HOODED.hip end -- accroché à la hanche, il part avec la jambe
	return WHEN[name]
end
-- la cape n'a pas de couches, elle bouge trop : son tissu se troue, de l'ourlet vers la capuche. Six étapes : intacte, cinq images trouées, plus rien
local WORN = script.Parent:WaitForChild("CapeWorn")
task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(WORN:GetChildren()) end)
local CLOTH = { 0.03, 0.6 } -- début et fin
local BACK_RATE = 1.5 -- il se reforme plus vite qu'il ne se défait
local WAIT, RATE = 0.12, 1.25 -- il se ramasse d'abord ; le corps part ensuite, pendant qu'il tourne
local CHAR, WARM = 0.075, 0.12 -- une couche noircit juste avant de partir ; au retour, elle arrive noire puis reprend sa couleur
local TINT = { -- couleur de la fumée au moment où elle quitte le tissu : { haut, bas }
	Jumper = { Color3.fromRGB(150, 112, 62), Color3.fromRGB(64, 48, 38) },
	Hoodie = { Color3.fromRGB(112, 112, 114), Color3.fromRGB(74, 92, 108) },
	Argyle = { Color3.fromRGB(62, 62, 84), Color3.fromRGB(140, 126, 98) },
	Punk = { Color3.fromRGB(46, 45, 43), Color3.fromRGB(112, 30, 34) },
	Cardigan = { Color3.fromRGB(110, 76, 106), Color3.fromRGB(150, 114, 72) },
	Hexer = { Color3.fromRGB(44, 41, 42), Color3.fromRGB(36, 32, 31) },
	Fairisle = { Color3.fromRGB(186, 172, 140), Color3.fromRGB(78, 104, 128) },
}
local COAT = { Corduroy = Color3.fromRGB(104, 66, 40), Jean = Color3.fromRGB(78, 102, 128) }

local function worn(s, k)
	if not s.cape or s.tear == k then return end
	s.tear = k
	local want = if k == 0 or k == 6 then s.cloth[0] else s.cloth[k]
	for _, x in s.cloth do if x ~= want then x.Parent = nil end end
	want.Parent = s.cape
	s.cape.LocalTransparencyModifier = if k == 6 then 1 else 0
end
local skins = {} -- [personnage] = ses couches, gardées d'une fois à l'autre
local function dress(char)
	local s = { groups = {}, hide = {}, box = Instance.new("Folder") }
	s.box.Name = "Layers"
	local tint = TINT[char:GetAttribute("Outfit") or ""]
	local function group(name, prefix, base, look, sa, color)
		local g = { base = base, name = name, layers = {}, size = base.Size }
		local k = 1
		while true do
			local src = Layers:FindFirstChild(prefix .. "_" .. k)
			if not src then break end
			local p = src:Clone()
			p.Color, p.Material = look.Color, look.Material
			local tex = if not sa and look:IsA("MeshPart") and look.TextureID ~= "" then look.TextureID else nil
			if tex then p.TextureID = tex end
			local a = sa and sa:Clone()
			if a then a.Parent = p end
			p.Parent = s.box
			g.layers[k] = { part = p, sa = a, color = p.Color, tint = a and a.Color, tex = tex, on = true, ink = 0 }
			g.offset = src:GetAttribute("Offset")
			k += 1
		end
		-- une tranche invisible suit le bord qui se défait : la fumée sort d'elle
		g.slice = new("Part", { Name = "Slice", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(base.Size.X * 0.95, 0.34, base.Size.Z * 0.95) }, s.box)
		local area = base.Size.X * base.Size.Z
		g.smoke = new("ParticleEmitter", {
			Texture = SHEET, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			Rate = 90 + 75 * area, Lifetime = NR(0.35, 0.95), Speed = NR(0.3, 2.2), SpreadAngle = Vector2.new(180, 180), Drag = 2.2, Acceleration = Vector3.new(0, 7, 0),
			Size = NS({ K(0, 0.4), K(0.25, 1.05), K(1, 2.6) }), Transparency = NS({ K(0, 0.5), K(0.08, 0.1), K(0.45, 0.45), K(1, 1) }),
			Rotation = NR(0, 360), RotSpeed = NR(-80, 80), LightEmission = 0, LightInfluence = 0.75, ZOffset = 0.25, Enabled = false,
		}, g.slice)
		g.tint = color
		s.groups[name] = g
	end
	for _, name in LIMBS do
		local limb = char:FindFirstChild(name)
		if limb then
			local wear = char:FindFirstChild("Wear" .. name:gsub(" ", ""))
			local low = name:find("Leg") ~= nil
			local color = if tint and wear then tint[if low then 2 else 1] else limb.Color
			local cut = if name == "Torso" and char:GetAttribute("Female") then "TorsoF" else name:gsub(" ", "")
			group(name, cut, limb, wear or limb, wear and wear:FindFirstChildOfClass("SurfaceAppearance"), color)
			local key = "Coat" .. name:gsub(" ", "")
			local coat, model = char:FindFirstChild(key), char:GetAttribute("Coat")
			if coat and model then group(key, model .. cut, limb, coat, coat:FindFirstChildOfClass("SurfaceAppearance"), COAT[model] or INK) end
		end
	end
	local head, face, hair = char:FindFirstChild("Head"), char:FindFirstChild("Face"), char:FindFirstChild("Hair")
	if head then
		group("Head", "Head", head, face or head, nil, (face or head).Color:Lerp(INK, 0.25))
		for _, d in face and face:GetChildren() or {} do
			if d:IsA("Decal") and d.Transparency < 1 then
				for _, l in s.groups.Head.layers do
					local e = d:Clone()
					e.Parent = l.part
					l.face = l.face or {}
					table.insert(l.face, e)
				end
			end
		end
		local style = hair and hair:GetAttribute("Style")
		local sa = hair and hair:FindFirstChildOfClass("SurfaceAppearance")
		if style and hair.Transparency < 1 and Layers:FindFirstChild("Hair" .. style .. "_1") then group("Hair", "Hair" .. style, head, hair, sa, sa and sa.Color:Lerp(INK, 0.75) or INK) end
	end
	local mask, cape = char:FindFirstChild("Mask"), char:FindFirstChild("Cape")
	s.hooded = char:GetAttribute("Cape") == "Closed"
	if mask then group("Mask", mask:GetAttribute("Layer") or "Mask", mask, mask, mask:FindFirstChildOfClass("SurfaceAppearance"), if mask:GetAttribute("Layer") == "Mask2" then Color3.fromRGB(150, 146, 134) else Color3.fromRGB(128, 104, 80)) end
	local cloth = cape and cape:FindFirstChildOfClass("SurfaceAppearance")
	if cloth then
		s.cape, s.cloth, s.tear = cape, { [0] = cloth }, 0
		for i = 1, 5 do s.cloth[i] = WORN[tostring(i)]:Clone() end
		-- la fumée sort de tout le tissu
		s.puffs = new("ParticleEmitter", {
			Texture = SHEET, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Rate = 190, Lifetime = NR(0.35, 0.9), Speed = NR(0.3, 2.4), SpreadAngle = Vector2.new(180, 180), Drag = 2.2, Acceleration = Vector3.new(0, 7, 0), Size = NS({ K(0, 0.5), K(0.25, 1.3), K(1, 2.9) }), Transparency = NS({ K(0, 0.55), K(0.08, 0.15), K(0.45, 0.5), K(1, 1) }),
			Rotation = NR(0, 360), RotSpeed = NR(-80, 80), LightEmission = 0, LightInfluence = 0.75, Enabled = false,
		}, new("Part", { Name = "Drape", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(2.6, 3.6, 0.5) }, s.box))
	end
	-- tout ce qui disparaît d'un coup au moment de l'échange ; yeux et baguette partent avec leur membre
	for _, x in char:GetDescendants() do
		if (x:IsA("BasePart") or x:IsA("Decal")) and x.Name ~= "HumanoidRootPart" then
			local top = x
			while top.Parent and top.Parent ~= char do top = top.Parent end
			local n = top.Name
			if n == "Cape" then continue end
			table.insert(s.hide, { x, if n == "Wand" then "Right Arm" elseif n == "WandHip" or n == "Holster" or n:find("^Book") then "Belt" elseif n:find("^Clasp") then "Torso" elseif n:find("^Eye") or n:find("^Glasses") then "Head" elseif n == "Mask" then "Mask" else nil })
		end
	end
	skins[char] = s
	return s
end
-- l'apparence a changé : on refera les couches
local function forget(char)
	local s = skins[char]
	if s and not s.busy then
		skins[char] = nil
		s.box:Destroy()
	end
end

-- les images du visage ne suivent pas la transparence de leur pièce : on les cache avec elle, sinon il reste un deuxième visage dans l'air
local function show(l, on)
	l.on = on
	l.part.Transparency = if on then 0 else 1
	for _, d in l.face or {} do d.Transparency = if on then 0 else 1 end
end
local function hide(s, group, on)
	for _, h in s.hide do
		if h[2] == group then h[1].LocalTransparencyModifier = if on then 1 else 0 end
	end
end
local function restore(c)
	local s = c.skin
	if not s then return end
	hide(s, nil, false)
	hide(s, "Belt", false)
	for name, g in s.groups do
		hide(s, name, false)
		g.smoke.Enabled = false
	end
	worn(s, 0)
	if s.puffs then s.puffs.Enabled = false end
	c.phase = nil
	s.busy = false
	-- les dernières bouffées finissent de monter avant qu'on range tout
	for _, g in s.groups do
		for _, l in g.layers do show(l, false) end
	end
	task.delay(1, function()
		if s.busy then return end
		s.box.Parent = nil
		if skins[c.char] ~= s then s.box:Destroy() end
	end)
end
local function begin(c, back)
	local s = skins[c.char] or dress(c.char)
	c.skin, s.busy = s, true
	c.phase, c.phaseAt, c.back = true, os.clock(), back
	local INK, ASH = inks(c.char)
	s.ink = INK
	for _, g in s.groups do
		g.smoke.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, g.tint:Lerp(INK, 0.35)), ColorSequenceKeypoint.new(0.2, g.tint:Lerp(INK, 0.82)), ColorSequenceKeypoint.new(1, ASH) })
		for _, l in g.layers do
			show(l, not back)
			l.ink = if back then 1 else 0
			l.part.Color = if back then INK else l.color
			if l.sa then l.sa.Color = if back then INK else l.tint end
			if l.tex then l.part.TextureID = if back then "" else l.tex end
		end
		g.gone = back
	end
	hide(s, nil, true)
	hide(s, "Belt", back)
	s.belt = back
	for name in s.groups do hide(s, name, back) end
	worn(s, if back then 6 else 0)
	if s.puffs then s.puffs.Color = ColorSequence.new(INK, ASH) end
	s.box.Parent = folder
end
local parts, places = {}, {}
local function evaporate(c)
	local s = c.skin
	local INK = s.ink
	local past = os.clock() - c.phaseAt
	local t, left = if c.back then past * BACK_RATE else (past - WAIT) * RATE, false
	table.clear(parts)
	table.clear(places)
	for name, g in s.groups do
		local w, n = when(s, name, c.back), #g.layers
		local u = (t - w[1]) / w[2] -- où en est le bord, de 0 (pieds du membre) à 1 (haut)
		local cf = g.base.CFrame * g.offset
		for k, l in g.layers do
			local at = w[1] + w[2] * (k - 0.5) / n -- moment où cette couche part, ou revient
			local on, ink
			if c.back then
				on, ink = t >= at, 1 - math.clamp((t - at) / (WARM * BACK_RATE), 0, 1)
				if ink > 0 then left = true end
			else
				on, ink = t < at, math.clamp(1 - (at - t) / CHAR, 0, 1)
				if on then left = true end
			end
			if on ~= l.on then show(l, on) end
			if on then
				if math.abs(ink - l.ink) > 0.02 then
					l.ink = ink
					l.part.Color = l.color:Lerp(INK, ink)
					if l.sa then l.sa.Color = l.tint:Lerp(INK, ink) end
					if l.tex then -- cette couche garde ses couleurs dans son image : noire, ou en couleur
						l.part.Color = if ink > 0.5 then INK else l.color
						l.part.TextureID = if ink > 0.5 then "" else l.tex
					end
				end
				table.insert(parts, l.part)
				table.insert(places, cf)
			end
		end
		g.smoke.Enabled = u > -0.1 and u < 1.05
		table.insert(parts, g.slice)
		table.insert(places, g.base.CFrame * CFrame.new(0, (math.clamp(u, 0, 1) - 0.5) * g.size.Y * 0.95, 0))
		local gone = if c.back then u < 0.5 else u > 0.5
		if gone ~= g.gone then
			g.gone = gone
			hide(s, name, gone)
		end
		if name == "Torso" then -- la ceinture est tout en bas du torse : elle part avec les premières couches, sinon la sangle flotte dans le vide
			local bare = if c.back then u < 0.12 else u > 0.12
			if bare ~= s.belt then
				s.belt = bare
				hide(s, "Belt", bare)
			end
		end
	end
	if s.cape then
		local u = (t - CLOTH[1]) / (CLOTH[2] - CLOTH[1])
		local k = math.clamp(math.floor(u * 6) + 1, 0, 6)
		worn(s, if c.back then 6 - k else k)
		if k < 6 then left = true end
		s.puffs.Enabled = u > -0.05 and u < 1
		table.insert(parts, s.puffs.Parent)
		table.insert(places, s.cape.CFrame * CFrame.new(0, 0.9 * (if u > 0.75 then 1 else 0) - 0.7, 0.35))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	if not left then
		if c.back then
			restore(c)
		else
			c.phase = nil
			-- plus rien ne suit le corps : sans ça, la dernière bouffée continuerait de sortir là où il est parti
			for _, g in s.groups do g.smoke.Enabled = false end
			if s.puffs then s.puffs.Enabled = false end
		end
	end
end

---------------------------------------------------------------- effacé par Delere : le corps devient cendre, s'effrite de la tête aux pieds et part au vent
-- les mêmes couches que pour la fumée. Rien ne revient
local ASHES, BONE = Color3.fromRGB(148, 140, 126), Color3.fromRGB(206, 196, 174)
local CRUMBLE = { -- { départ, durée } en secondes
	Mask = { 0.3, 0.45 },
	Hair = { 0.3, 0.4 }, Head = { 0.34, 0.45 }, CoatRightArm = { 0.5, 0.6 }, CoatLeftArm = { 0.58, 0.6 }, ["Right Arm"] = { 0.52, 0.6 }, ["Left Arm"] = { 0.6, 0.6 },
	CoatTorso = { 0.62, 0.75 }, Torso = { 0.64, 0.75 }, ["Right Leg"] = { 1.15, 0.65 }, ["Left Leg"] = { 1.24, 0.65 },
}
local dying = {}
local function erase(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or dying[char] then return end
	local s = skins[char] or dress(char)
	s.busy = true
	dying[char] = { skin = s, t = 0 }
	-- déjà coupé en deux : les étages remplacent les couches du membre tranché
	local body = Coupe.of(char)
	if body then
		Coupe.dust(char)
		for name, S in body.split do
			local first = {}
			for _, l in S.layers do
				local g = s.groups[l.group]
				if not g then continue end
				if not first[g] then
					first[g] = true
					for _, o in g.layers do o.part:Destroy() end
					g.layers = {}
				end
				table.insert(g.layers, l)
			end
		end
	end
	local wind = (-root.CFrame.LookVector + root.CFrame.RightVector * 0.35) * 8
	for _, g in s.groups do
		local e = g.smoke
		if s.puffs then s.puffs.Color, s.puffs.Acceleration = ColorSequence.new(Color3.fromRGB(70, 66, 62), ASHES), wind + Vector3.new(0, 2.5, 0) end
		e.Color = ColorSequence.new(g.tint:Lerp(ASHES, 0.7), BONE)
		e.Rate, e.Lifetime, e.Speed, e.Drag, e.LightInfluence = 60 + 46 * g.size.X * g.size.Z, NR(0.7, 1.8), NR(0.2, 1.4), 1.2, 1
		e.Acceleration = wind + Vector3.new(0, 2.5, 0)
		e.Size = NS({ K(0, 0.3), K(0.3, 1), K(1, 2.7) })
		e.Transparency = NS({ K(0, 0.55), K(0.15, 0.4), K(1, 1) })
		-- les grains : ils tombent un peu, puis le vent les prend
		g.grain = new("ParticleEmitter", {
			Texture = "rbxassetid://128526074931596", Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			Rate = 150 + 190 * g.size.X * g.size.Z, Lifetime = NR(0.7, 1.7), Speed = NR(0.4, 2.6), SpreadAngle = Vector2.new(180, 180), Drag = 1, Acceleration = wind * 1.3 + Vector3.new(0, -4, 0),
			Size = NS({ K(0, 0.22), K(1, 0.1) }), Color = ColorSequence.new(g.tint:Lerp(ASHES, 0.45), BONE), Transparency = NS({ K(0, 0), K(0.7, 0.15), K(1, 1) }), LightEmission = 0, LightInfluence = 1, Enabled = false,
		}, g.slice)
		for _, l in g.layers do show(l, true) end
		g.gone = false
	end
	for _, h in s.hide do
		if not h[2] then h[1].LocalTransparencyModifier = 1 end
	end
	s.box.Parent = folder
	Son.Cue("SmokeIn", root, 0.9, 0.72)
end
local function crumble(d, dt)
	local s = d.skin
	d.t += dt
	local t = d.t
	table.clear(parts)
	table.clear(places)
	local pale = math.clamp(t / 0.32, 0, 1) * 0.72 -- tout le corps perd d'abord ses couleurs
	for name, g in s.groups do
		local w, n = CRUMBLE[name], #g.layers
		local cf = g.base.CFrame * g.offset
		for k, l in g.layers do
			local at = w[1] + w[2] * (1 - (k - 0.5) / n) -- le haut d'abord
			if l.on and t >= at then show(l, false) end
			if l.on then
				local ink = math.max(pale, math.clamp(1 - (at - t) / 0.16, 0, 1))
				if math.abs(ink - l.ink) > 0.02 then
					l.ink = ink
					l.part.Color = l.color:Lerp(ASHES, ink)
					if l.sa then l.sa.Color = l.tint:Lerp(ASHES, ink) end
					for _, f in l.face or {} do f.Transparency = math.min(1, ink * 1.3) end
					if l.tex then
						l.part.Color = if ink > 0.5 then ASHES else l.color
						l.part.TextureID = if ink > 0.5 then "" else l.tex
					end
				end
				table.insert(parts, l.part)
				table.insert(places, if l.piece then l.piece.part.CFrame * l.piece.rel * l.off else cf)
			end
		end
		local u = (t - w[1]) / w[2]
		local on = u > -0.05 and u < 1.05
		g.smoke.Enabled, g.grain.Enabled = on, on
		table.insert(parts, g.slice)
		table.insert(places, g.base.CFrame * CFrame.new(0, (0.5 - math.clamp(u, 0, 1)) * g.size.Y * 0.95, 0))
		if u > 0.35 and not g.gone then
			g.gone = true
			hide(s, name, true)
			if name == "Right Leg" then hide(s, "Belt", true) end
		end
	end
	if s.cape then -- la cape se défait par le bas pendant que le corps s'effrite par le haut
		local u = (t - 0.35) / 1.15
		worn(s, math.clamp(math.floor(u * 6) + 1, 0, 6))
		s.puffs.Enabled = u > 0 and u < 1
		table.insert(parts, s.puffs.Parent)
		table.insert(places, s.cape.CFrame * CFrame.new(0, -0.6, 0.35))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	return t > 2.1
end

-- sous forme de fumée, les bruits de Roblox (pas, saut, chute, réception) sont coupés, pour lui et pour les autres
local mute = new("SoundGroup", { Name = "SmokeMute", Volume = 0 }, game:GetService("SoundService"))
local BODY = { Running = true, Jumping = true, Landing = true, FreeFalling = true, Climbing = true, GettingUp = true, Splash = true, Swimming = true }
local function hush(char, on)
	local root = char:FindFirstChild("HumanoidRootPart")
	for _, x in root and root:GetChildren() or {} do
		if x:IsA("Sound") and BODY[x.Name] then x.SoundGroup = if on then mute else nil end
	end
end

local Fumee = { hush = hush }
local function update(char)
	local mine = char == Players.LocalPlayer.Character
	local on = char.Parent ~= nil and (if mine then char:GetAttribute("SmokeLocal") else char:GetAttribute("Smoke")) == true
	local c = clouds[char]
	if on and not (c and c.on) then
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if c then
			c.phase = nil
			c.core:Destroy()
		end
		c = build(char)
		c.on = true
		hush(char, true)
		c.core.CFrame = root.CFrame
		begin(c, false)
		evaporate(c)
	elseif c and c.on and not on then
		c.on = false
		c.off = os.clock()
		task.delay(0.35, function() if not c.on then hush(char, false) end end) -- la réception du retour est celle de Corps
		-- la fumée se referme et le corps réapparaît, noir d'abord, puis avec ses couleurs
		if char.Parent then
			begin(c, true)
			evaporate(c)
		end
		puff(c, false)
		toggle(c, false)
		task.delay(2.6, function()
			if char.Parent and c.phase then restore(c) end
			c.core:Destroy()
			if clouds[char] == c then clouds[char] = nil end
		end)
	end
end
local function watch(char)
	local function changed(x)
		if x:GetAttribute("LookPart") then forget(char) end
	end
	char.ChildAdded:Connect(changed)
	char.ChildRemoved:Connect(changed)
	char.Destroying:Once(function() forget(char) end)
	-- ses propres couches sont prêtes d'avance : pas d'à-coup à la première utilisation
	if char == Players.LocalPlayer.Character then
		task.delay(2.5, function()
			if char.Parent and not skins[char] then dress(char) end
		end)
	end
	local function lost() if char:GetAttribute("Slain") == "Dust" then erase(char) end end
	char:GetAttributeChangedSignal("Slain"):Connect(lost)
	char:GetAttributeChangedSignal("Cape"):Connect(function() task.delay(1.6, forget, char) end) -- cheveux cachés ou non sous la capuche
	char:GetAttributeChangedSignal("Smoke"):Connect(function() update(char) end)
	char:GetAttributeChangedSignal("SmokeLocal"):Connect(function() update(char) end)
	char.AncestryChanged:Connect(function() update(char) end)
	update(char)
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watch, c) end

RunService:BindToRenderStep("Smoke", Enum.RenderPriority.Last.Value, function(dt)
	local now = os.clock()
	for char, d in dying do
		if crumble(d, dt) then
			dying[char] = nil
			for _, g in d.skin.groups do g.smoke.Enabled, g.grain.Enabled = false, false end
			if d.skin.puffs then d.skin.puffs.Enabled = false end
			skins[char] = nil
			task.delay(2, d.skin.box.Destroy, d.skin.box)
		end
	end
	for char, c in clouds do
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local age = now - c.born
		if c.phase then evaporate(c) end
		if not c.on then
			c.wind.Volume = math.max(0, c.wind.Volume - dt * 2.5)
			c.core.CFrame = CFrame.new(root.Position) * c.core.CFrame.Rotation
			continue
		end
		if age > VEIL_AT and not c.wrapped then
			c.wrapped = true
			c.veil.Enabled = true
		end
		if age > HIDE_AT then
			if not c.hidden then
				c.hidden = true
				toggle(c, true)
				puff(c, false)
			end
		elseif age > CLOUD_AT and not c.covered then
			-- le nuage se forme là où il ne reste presque plus rien du corps
			c.covered = true
			c.head.Enabled = true
			c.body:Emit(4)
		end
		local v = root.AssemblyLinearVelocity
		local speed = v.Magnitude
		if speed > 3 then c.dir = c.dir:Lerp(v.Unit, 1 - math.exp(-14 * dt)) end
		local dir = if c.dir.Magnitude > 0.05 then c.dir.Unit else UP
		local side = if math.abs(dir.Y) > 0.97 then Vector3.xAxis else UP
		c.core.CFrame = CFrame.lookAlong(root.Position, dir, side)
		-- plus il va vite, plus il faut de fumée pour garder une queue pleine
		c.body.Rate = 34 + speed * 1.25
		c.head.Rate = 70 + speed * 0.9
		c.wind.Volume = 0.12 + math.min(speed / 90, 1) * 0.5
		c.wind.PlaybackSpeed = 0.85 + speed / 320
		for _, s in c.strands do
			-- jamais plus d'un petit angle par image : même quand le jeu rame, le filament reste une courbe et ne fait pas de pointes
			s.turn = (s.turn or s.phase + c.seed) + math.clamp(s.speed * dt, -0.4, 0.4)
			s.trail.Enabled = c.hidden and speed > 9 -- sur place, les nuages suffisent
			local t = s.turn
			local r = s.radius * (0.75 + 0.35 * math.sin(t * 0.43)) * (if speed < 6 then 1.4 else 1)
			local p = Vector3.new(math.cos(t) * r, math.sin(t * 1.13) * r, 0.4 + 0.5 * math.sin(t * 0.7))
			local across = Vector3.new(math.cos(s.phase + now * 0.8), math.sin(s.phase + now * 0.8), 0) * s.w / 2
			s.a.Position, s.b.Position = p - across, p + across
		end
	end
end)

return Fumee
