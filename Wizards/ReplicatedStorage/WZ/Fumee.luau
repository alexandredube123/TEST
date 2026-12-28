-- Forme de fumée (client) : le corps noircit et s'évapore des pieds à la tête, devient un nuage noir qui vole, puis se reforme.
-- Fonctionne pour tous les personnages.
-- Le serveur met l'attribut Smoke sur le personnage ; chez soi, SmokeLocal évite d'attendre la réponse du serveur.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SHEET = "rbxassetid://74389794139381" -- planche 4x4 de fumée
local STRAND = "rbxassetid://73632088090212" -- filaments en longueur
local NS, K, NR = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new
local UP = Vector3.yAxis
local WRAP_AT, HIDE_AT = 0.06, 0.62 -- la fumée s'enroule autour de lui pendant qu'il s'évapore ; après HIDE_AT il ne reste que le nuage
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

---------------------------------------------------------------- le corps devient de la fumée
-- chaque membre noircit, puis se dissout pendant que la fumée sort de tout son volume. Tout est déjà noir quand il devient transparent :
-- on ne voit donc jamais le visage à travers les cheveux
local ORDER = { ["Right Leg"] = 0, ["Left Leg"] = 0.12, Torso = 0.42, ["Right Arm"] = 0.5, ["Left Arm"] = 0.58, Head = 1 } -- 0 : en premier, 1 : en dernier
local OUT = { at = 0.07, spread = 0.2, life = 0.32 }
local BACK = { at = 0, spread = 0.2, life = 0.36 }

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
-- couleurs d'origine, pour les rendre exactement à la fin
local function remember(c)
	c.groups = groups(c.char)
	for _, g in c.groups do
		g.paint = {}
		for _, x in g.list do
			if x:IsA("Decal") then
				table.insert(g.paint, { x, "Color3", x.Color3 })
			else
				table.insert(g.paint, { x, "Color", x.Color })
				local sa = x:FindFirstChildOfClass("SurfaceAppearance")
				if sa then table.insert(g.paint, { sa, "Color", sa.Color }) end
			end
		end
	end
end
-- k = 0 : normal ; k = 1 : disparu
local function dissolve(g, k)
	if g.k == k then return end
	g.k = k
	local ink, fade = math.clamp(k / 0.5, 0, 1), math.clamp((k - 0.4) / 0.6, 0, 1)
	for _, p in g.paint do p[1][p[2]] = p[3]:Lerp(INK, ink) end
	for _, x in g.list do
		-- la baguette a sa propre texture et ne noircit pas : elle s'efface donc plus tôt
		x.LocalTransparencyModifier = if x.Name:sub(1, 4) == "Wand" then math.clamp(k / 0.45, 0, 1) else fade
	end
end
local function restore(c)
	for _, g in c.groups or {} do
		g.k = nil
		dissolve(g, 0)
		if g.vapour then
			g.vapour.Enabled = false
			game:GetService("Debris"):AddItem(g.vapour, 1.5)
			g.vapour = nil
		end
	end
	c.phase = nil
end
local function vanish(c)
	for _, g in c.groups do dissolve(g, 1) end
end
-- la fumée qui sort du membre (ou qui y rentre au retour)
local function vapour(g, back)
	local size = g.limb.Size
	return new("ParticleEmitter", {
		Texture = SHEET, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		ShapeInOut = if back then Enum.ParticleEmitterShapeInOut.Inward else Enum.ParticleEmitterShapeInOut.Outward,
		Rate = 60 * size.X * size.Y / 2, Lifetime = NR(0.3, 0.75), Speed = NR(0.4, 2.4), Drag = 2, Acceleration = Vector3.new(0, 7, 0), VelocityInheritance = 0.25,
		Size = if back then NS({ K(0, 1.9), K(1, 0.7) }) else NS({ K(0, 0.8), K(0.35, 1.7), K(1, 2.7) }),
		Transparency = NS({ K(0, 0.55), K(0.12, 0.12), K(0.55, 0.4), K(1, 1) }), Color = ColorSequence.new(INK, ASH),
		Rotation = NR(0, 360), RotSpeed = NR(-70, 70), LightEmission = 0, LightInfluence = 0.75, ZOffset = 1.3, Enabled = false, -- devant le membre : c'est elle qui l'efface
	}, g.limb)
end
local function begin(c, back)
	c.phase, c.phaseAt = if back then BACK else OUT, os.clock()
	c.back = back
	for name, g in c.groups do
		g.start = c.phase.at + ORDER[name] * c.phase.spread
		if g.vapour then g.vapour:Destroy() end
		g.vapour = vapour(g, back)
	end
end
local function evaporate(c)
	local t, left = os.clock() - c.phaseAt, false
	for _, g in c.groups do
		local x = math.clamp((t - g.start) / c.phase.life, 0, 1)
		dissolve(g, if c.back then 1 - x else x)
		g.vapour.Enabled = t > g.start - 0.05 and x < 0.85
		if x < 1 then left = true end
	end
	if not left then
		if c.back then restore(c) else c.phase = nil end
	end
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
			restore(c)
			c.core:Destroy()
		end
		c = build(char)
		c.on = true
		c.core.CFrame = root.CFrame
		remember(c)
		begin(c, false)
	elseif c and c.on and not on then
		c.on = false
		c.off = os.clock()
		-- la fumée se referme et le corps réapparaît, noir d'abord, puis avec ses couleurs
		if char.Parent then
			vanish(c)
			begin(c, true)
			evaporate(c)
		end
		puff(c, true)
		toggle(c, false)
		task.delay(2.6, function()
			if char.Parent and c.phase then restore(c) end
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
		if not root then continue end
		local age = now - c.born
		if c.phase then evaporate(c) end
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
			vanish(c)
		elseif age > 0.24 and not c.covered then
			-- le nuage grossit au milieu pendant que le corps s'évapore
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
