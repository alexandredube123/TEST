-- Forme de fumée (client) : le corps se défait en morceaux des pieds à la tête, devient un nuage noir qui vole, puis se recompose.
-- Fonctionne pour tous les personnages.
-- Le serveur met l'attribut Smoke sur le personnage ; chez soi, SmokeLocal évite d'attendre la réponse du serveur.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SHEET = "rbxassetid://74389794139381" -- planche 4x4 de fumée
local STRAND = "rbxassetid://73632088090212" -- filaments en longueur
local NS, K, NR = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new
local UP = Vector3.yAxis
local WRAP_AT, HIDE_AT = 0.06, 0.5 -- la fumée s'enroule autour de lui pendant qu'il se défait ; après HIDE_AT il ne reste que le nuage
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
local INK, ASH = Color3.fromRGB(16, 19, 24), Color3.fromRGB(44, 50, 58)

local clouds = {} -- [personnage] = nuage
local function build(char)
	local core = new("Part", { Name = "Core", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2 }, folder)
	local at = new("Attachment", {}, core)
	local c = {
		char = char, core = core, born = os.clock(), dir = UP, seed = math.random() * 100,
		-- la tête : petite, dense, presque opaque
		head = cloud(at, { Rate = 85, Lifetime = NR(0.2, 0.36), Speed = NR(0, 5), Size = NS({ K(0, 3.8), K(0.3, 5.8), K(1, 3.8) }), RotSpeed = NR(-160, 160), Color = ColorSequence.new(INK), Transparency = NS({ K(0, 0.35), K(0.2, 0.05), K(0.7, 0.3), K(1, 1) }), ZOffset = 0.4 }),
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
	c.wind = new("Sound", { SoundId = "rbxasset://sounds/action_falling.ogg", Looped = true, Volume = 0, PlaybackSpeed = 0.62, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 12, RollOffMaxDistance = 120 }, core)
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

---------------------------------------------------------------- les morceaux du corps
-- couleurs du dessin de chaque tenue, case par case (6 lignes de haut en bas), pour que les morceaux ressemblent aux vêtements
local CLOTHES = {
	Jumper = { Torso = "caa14a8f7439e2cea0e3cfa091753bd5a94d9d7453713949804f509b7353783e4e8f5959376b6f3a72763a7175366a6d376a6e386d71dfcea6e5caa4d27a5ad5c59fc2aa8ab0664b798c8677374f818683829a9476364e87908dcfbc92cbb990cebc92d1bf94cdbb91ccba90", Arm = "bd9745c29a46bc9544652e426b31466b314688745b627e70b95539d1bf947a444e915f5cb79b5fbfa162c4a665aa9b79a69775ab9c79", Leg = "4c392d4d3a2d5641334a372c48362a48362a5641333c2d24523d304b382c5640335742344d3a2d47352a4a382c64412c4b312365412d" },
	Hoodie = { Torso = "868788595a5b8181818182825a5b5c8d8e8f7d7e7f7e7e7f7071727e7e7f8688898c8e8f7f80818687886d6d6d7a7a7a7d7e7f8586878f90918d8e8f9293948788897374747475768485868e8f908e8f90a3a4a59394959fa0a176777875767776777878797a777778767778", Arm = "7f80818283847d7e7f7576777f80817d7e7f7a7b7c797a7a8283847f808183848585868778797a78797a7d7d7e6363645f5f60636464", Leg = "657c8f70889c738da3677e917790a2647b8d7993a9667b8b738ca161788b7590a67590a7647b8f5b71835d7386dcd5c9c9c3b9dcd6c9" },
	Argyle = { Torso = "6e717dc8bea8a19885aba28ed1c6af686c7d40465d3b425a5a5b6567666c424861434a6585383b88383c8b3b3e7d343881363983363a303858323a5b3039592e365429304b29304b92949696989a959799a4a6a895989aa3a5a8272e4a272e49272e4a282f4b272e49272e49", Arm = "2c33518c8e902b3350363c53606472393f5832314b893a3a3535502c33518e90922e365529304c72757b2b334f21263d1f253b21263d", Leg = "98886ba19072b7a481aa9979b09f7ea59475c3b08c908166b9a784b09f7ed4bf97d3be97b2a17fa29273a79777603023613023603023" },
}
local function shade(hex, i)
	return Color3.fromHex(hex:sub(i * 6 + 1, i * 6 + 6))
end
local CELL = 1 / 3
local PEEL, PEEL_LEN, FLY = 0.13, 0.27, 0.36 -- il commence à se défaire, le temps que ça monte des pieds à la tête, la vie d'un morceau
local BACK_LEN, BACK_FLY = 0.2, 0.3 -- pareil quand il se recompose
local model = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.SmoothPlastic, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
local pool = {}

-- à quel membre appartient chaque pièce : tenue, visage, cheveux, baguette
local function groups(char)
	local g = {}
	for _, limb in { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
		local p = char:FindFirstChild(limb)
		if p then g[limb] = { limb = p, list = { p } } end
	end
	for _, x in char:GetDescendants() do
		if not (x:IsA("BasePart") or x:IsA("Decal")) then continue end
		local top = x
		while top.Parent and top.Parent ~= char do top = top.Parent end
		local name = top.Name
		local limb = if g[name] then name else "Head"
		if name:sub(1, 4) == "Wear" then
			limb = (name:sub(5):gsub("(%l)(%u)", "%1 %2"))
		elseif name == "Wand" then
			limb = "Right Arm"
		elseif name == "WandHip" then
			limb = "Torso"
		elseif name == "HumanoidRootPart" then
			continue
		end
		if g[limb] and x ~= g[limb].limb then table.insert(g[limb].list, x) end
	end
	return g
end
local function veil(g, v)
	for _, x in g.list do x.LocalTransparencyModifier = v end
end
local function hideAll(c, v)
	if not c.groups then c.groups = groups(c.char) end
	for _, g in c.groups do veil(g, v) end
end

-- découpe le corps en petits cubes, seulement la surface
local function shatter(c, back)
	local char = c.char
	c.groups = groups(char)
	local face, hair = char:FindFirstChild("Face"), char:FindFirstChild("Hair")
	local skin = if face then face.Color else Color3.fromRGB(216, 180, 150)
	local sa = hair and hair:FindFirstChildOfClass("SurfaceAppearance")
	local locks = if sa then sa.Color:Lerp(Color3.new(), 0.35) else INK
	local wear = CLOTHES[char:GetAttribute("Outfit") or ""]
	local bits = {}
	for name, g in c.groups do
		local head, torso, arm = name == "Head", name == "Torso", name:find("Arm") ~= nil
		local nx, ny, nz = if torso then 6 elseif head then 4 else 3, if head then 4 else 6, if head then 4 else 3
		local base = if name:find("Leg") then 0 elseif head then 0.76 else 0.38
		local hex = wear and (if torso then wear.Torso elseif arm then wear.Arm else wear.Leg)
		g.left, g.first = 0, math.huge
		for y = 0, ny - 1 do
			for x = 0, nx - 1 do
				for z = 0, nz - 1 do
					if x > 0 and x < nx - 1 and z > 0 and z < nz - 1 and not (head and y == ny - 1) then continue end
					if head and (x == 0 or x == nx - 1) and (z == 0 or z == nz - 1) then continue end -- tête ronde
					local colour = if head then (if y >= 2 or (y == 1 and z > 1) then locks else skin) elseif hex then shade(hex, (5 - y) * nx + x) else skin
					local up = base + (y + 0.5) / ny * (if head then 0.24 else 0.38) -- 0 aux pieds, 1 au sommet
					local bit = table.remove(pool) or model:Clone()
					bit.Color, bit.Size, bit.CFrame = colour, Vector3.one * 0.05, CFrame.new(0, -400, 0)
					bit.Parent = folder
					local angle = math.random() * 6.28
					local start = (if back then up * BACK_LEN else PEEL + up * PEEL_LEN) + math.random() * 0.06
					table.insert(bits, {
						part = bit, g = g, colour = colour, start = start, life = (if back then BACK_FLY else FLY) * (0.8 + math.random() * 0.4),
						offset = Vector3.new((x + 0.5) / nx - 0.5, (y + 0.5) / ny - 0.5, (z + 0.5) / nz - 0.5) * (if head then Vector3.new(1.24, 1.2, 1.24) elseif torso then Vector3.new(2, 2, 1) else Vector3.new(1, 2, 1)),
						size = CELL * (0.92 + math.random() * 0.2), cut = 0.15 + math.random() * 0.6, out = 0.7 + math.random() * 1.5, side = angle, spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14,
					})
					g.left += 1
					g.first = math.min(g.first, start)
				end
			end
		end
	end
	c.bits, c.bitsAt, c.back = bits, os.clock(), back
end
local function park(bit)
	bit.Parent = nil
	if #pool < 700 then table.insert(pool, bit) else bit:Destroy() end
end
local function sweep(c)
	for _, b in c.bits or {} do park(b.part) end
	c.bits = nil
end
-- k = 0 : à sa place sur le corps ; k = 1 : avalé par la fumée
local function flight(b, from, core, k)
	local pull = k * k * (3 - 2 * k)
	local wave = math.sin(math.pi * k)
	local away = from.Position - core
	local flat = Vector3.new(away.X, 0, away.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(math.cos(b.side), 0, math.sin(b.side))
	local swirl = Vector3.new(-flat.Z, 0, flat.X)
	local p = from.Position:Lerp(core, pull) + (flat * b.out + swirl * 1.5 + UP * (0.5 + 0.5 * b.out)) * wave
	return CFrame.new(p) * from.Rotation * CFrame.Angles(b.spin.X * k, b.spin.Y * k, b.spin.Z * k)
end
local function fly(c, root)
	local t = os.clock() - c.bitsAt
	local parts, frames, left = {}, {}, {}
	for _, g in c.groups do
		if not c.back then veil(g, if t >= (g.first or 0) then 1 else 0) end -- les cubes prennent la place du membre au moment où il commence à se défaire
	end
	for _, b in c.bits do
		local home = b.g.limb.CFrame * CFrame.new(b.offset)
		local k
		if c.back then
			k = 1 - math.clamp((t - b.start) / b.life, 0, 1)
			if k <= 0 and not b.done then
				b.done = true
				b.g.left -= 1
			end
			if b.g.left <= 0 then
				park(b.part)
				continue
			end
			if t < b.start then
				table.insert(left, b)
				continue
			end
		else
			k = math.clamp((t - b.start) / b.life, 0, 1)
			if k >= 1 then
				park(b.part)
				continue
			end
			if t < b.g.first then
				table.insert(left, b)
				continue
			end
			if k > 0 then
				b.from = b.from or home
				home = b.from
			end
		end
		table.insert(left, b)
		table.insert(parts, b.part)
		table.insert(frames, flight(b, home, root.Position, k))
		-- en place, un cube plein ; dès qu'il se détache, un éclat mince et irrégulier
		local thin = math.min(1, k * 5)
		b.part.Size = Vector3.new(1, 1 - b.cut * thin, 1 - 0.86 * thin) * b.size * (1 + 0.25 * thin) * (1 - 0.85 * k ^ 1.6)
		b.part.Color = b.colour:Lerp(INK, math.min(1, k * 1.9))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	c.bits = left
	if c.back then
		for _, g in c.groups do veil(g, if (g.left or 0) > 0 then 1 else 0) end
	end
	if #left == 0 then c.bits = nil end
end

local Fumee = {}
local function update(char)
	local mine = char == Players.LocalPlayer.Character
	local on = char.Parent ~= nil and (if mine then char:GetAttribute("SmokeLocal") else char:GetAttribute("Smoke")) == true
	local c = clouds[char]
	if on and not (c and c.on) then
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if c then
			sweep(c)
			hideAll(c, 0)
			c.core:Destroy()
		end
		c = build(char)
		c.on = true
		c.core.CFrame = root.CFrame
		if (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 90 then shatter(c, false) end
	elseif c and c.on and not on then
		c.on = false
		c.off = os.clock()
		-- la fumée rend les morceaux : ils reviennent des pieds à la tête, puis le vrai corps reprend sa place
		sweep(c)
		if char.Parent then
			hideAll(c, 0)
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 90 then
				shatter(c, true)
				fly(c, root)
			end
		end
		puff(c, true)
		toggle(c, false)
		task.delay(2.6, function()
			sweep(c)
			c.core:Destroy()
			if clouds[char] == c then clouds[char] = nil end
		end)
	end
end
local function watch(char)
	char:GetAttributeChangedSignal("Smoke"):Connect(function() update(char) end)
	char:GetAttributeChangedSignal("SmokeLocal"):Connect(function() update(char) end)
	char.AncestryChanged:Connect(function() update(char) end)
	update(char)
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(watch, c) end

RunService:BindToRenderStep("Smoke", Enum.RenderPriority.Last.Value, function(dt)
	local now = os.clock()
	for char, c in clouds do
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then
			sweep(c)
			continue
		end
		local age = now - c.born
		if c.bits then fly(c, root) end
		if not c.on then
			c.wind.Volume = math.max(0, c.wind.Volume - dt * 2.5)
			c.core.CFrame = CFrame.new(root.Position) * c.core.CFrame.Rotation
			continue
		end
		if age > WRAP_AT and not c.wrapped then
			c.wrapped = true
			c.veil.Enabled = true
			c.veil:Emit(4)
		end
		if age > HIDE_AT then
			if not c.hidden then
				c.hidden = true
				toggle(c, true)
				puff(c, false)
			end
			hideAll(c, 1)
		elseif age > PEEL + 0.1 and not c.covered then
			-- le nuage grossit au milieu pendant que les morceaux y entrent
			c.covered = true
			c.head.Enabled = true
			c.body:Emit(5)
		end
		local wrap = math.clamp((HIDE_AT + 0.12 - age) / 0.22, 0, 1) -- 1 : les filaments tournent autour du corps
		local v = root.AssemblyLinearVelocity
		local speed = v.Magnitude
		if speed > 3 then c.dir = c.dir:Lerp(v.Unit, 1 - math.exp(-14 * dt)) end
		local dir = if c.dir.Magnitude > 0.05 and wrap <= 0 then c.dir.Unit else UP
		local side = if math.abs(dir.Y) > 0.97 then Vector3.xAxis else UP
		c.core.CFrame = CFrame.lookAlong(root.Position, dir, side)
		-- plus il va vite, plus il faut de fumée pour garder une queue pleine
		c.body.Rate = if wrap > 0 then 70 else 34 + speed * 1.25
		c.head.Rate = 70 + speed * 0.9
		c.wind.Volume = math.min(speed / 90, 1) * 0.55
		c.wind.PlaybackSpeed = 0.5 + speed / 260
		for _, s in c.strands do
			-- jamais plus d'un petit angle par image : même quand le jeu rame, le filament reste une courbe et ne fait pas de pointes
			s.turn = (s.turn or s.phase + c.seed) + math.clamp(s.speed * dt, -0.4, 0.4)
			s.wrap = (s.wrap or s.phase) + math.min(17 * dt, 0.45)
			s.trail.Enabled = wrap > 0 or speed > 9 -- sur place, les nuages suffisent
			local t = s.turn
			local r = s.radius * (0.75 + 0.35 * math.sin(t * 0.43)) * (if speed < 6 then 1.4 else 1)
			local p = Vector3.new(math.cos(t) * r, math.sin(t * 1.13) * r, 0.4 + 0.5 * math.sin(t * 0.7))
			if wrap > 0 then -- spirale qui monte des pieds à la tête
				local a, R = s.wrap, 2.2 - 1.2 * math.clamp(age / HIDE_AT, 0, 1)
				p = p:Lerp(Vector3.new(math.cos(a) * R, math.sin(a) * R, 2.8 - 5 * math.clamp(age / HIDE_AT, 0, 1) + (s.phase % 1.4) - 0.7), wrap)
			end
			local across = Vector3.new(math.cos(s.phase + now * 0.8), math.sin(s.phase + now * 0.8), 0) * s.w / 2 * (1 - 0.6 * wrap)
			s.a.Position, s.b.Position = p - across, p + across
		end
	end
end)

return Fumee
