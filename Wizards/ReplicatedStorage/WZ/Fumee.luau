-- Forme de fumée (client) : cache le corps et dessine le nuage noir qui vole, pour tous les personnages.
-- Le serveur met l'attribut Smoke sur le personnage ; chez soi, SmokeLocal évite d'attendre la réponse du serveur.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SHEET = "rbxassetid://74389794139381" -- planche 4x4 de fumée
local STRAND = "rbxassetid://73632088090212" -- filaments en longueur
local NS, K, NR = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new
local UP = Vector3.yAxis
local WRAP_AT, HIDE_AT = 0.06, 0.4 -- la fumée s'enroule d'abord autour de lui, puis le corps disparaît pendant la vrille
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
		head = cloud(at, { Rate = 85, Lifetime = NR(0.2, 0.36), Speed = NR(0, 2), Size = NS({ K(0, 1.2), K(0.3, 1.9), K(1, 1.2) }), RotSpeed = NR(-160, 160), Color = ColorSequence.new(INK), Transparency = NS({ K(0, 0.35), K(0.2, 0.05), K(0.7, 0.3), K(1, 1) }), ZOffset = 0.4 }),
		-- le corps : des bosses de fumée qui restent derrière et s'ouvrent
		body = cloud(at, { Rate = 60, Lifetime = NR(0.6, 1.15), Speed = NR(0.3, 2.2), Drag = 1.5, Size = NS({ K(0, 1.3), K(0.2, 2.2), K(1, 3.6) }), RotSpeed = NR(-55, 55), Color = ColorSequence.new(INK, ASH), Transparency = NS({ K(0, 0.6), K(0.08, 0.2), K(0.45, 0.45), K(1, 1) }) }),
		-- un voile plus clair autour, qui traîne longtemps
		veil = cloud(at, { Rate = 14, Lifetime = NR(1.4, 2.2), Speed = NR(1, 3.4), Drag = 1, Size = NS({ K(0, 2.4), K(1, 8) }), RotSpeed = NR(-25, 25), Color = ColorSequence.new(ASH), Transparency = NS({ K(0, 0.9), K(0.15, 0.74), K(1, 1) }), ZOffset = -0.6 }),
		strands = {},
	}
	-- filaments : de fines lignes qui tournent autour et dessinent la queue du nuage
	for i = 1, 6 do
		local a, b = new("Attachment", {}, core), new("Attachment", {}, core)
		local w = 1.5 + 1.3 * (i % 3) / 2
		c.strands[i] = {
			a = a, b = b, w = w, phase = i * 2.4, speed = (if i % 2 == 0 then 1 else -1) * (9 + (i * 3.1) % 8), radius = 0.25 + (i * 0.23) % 0.6,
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
local function hide(char, v)
	for _, x in char:GetDescendants() do
		if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = v end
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
		if c then c.core:Destroy() end
		c = build(char)
		c.on = true
		c.core.CFrame = root.CFrame
		c.at = root.Position
	elseif c and c.on and not on then
		c.on = false
		c.off = os.clock()
		if char.Parent then hide(char, 0) end
		puff(c, true)
		toggle(c, false)
		task.delay(2.6, function()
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
			hide(char, 1)
		elseif age > HIDE_AT - 0.13 and not c.covered then
			-- un nuage dense le recouvre, puis il disparaît d'un coup dessous. Pas de fondu : à moitié transparent, le visage passerait devant les cheveux
			c.covered = true
			toggle(c, true)
			c.head:Emit(12)
			c.body:Emit(18)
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
			local r = s.radius * (0.75 + 0.35 * math.sin(t * 0.43)) * (if speed < 6 then 1.7 else 1)
			local p = Vector3.new(math.cos(t) * r, math.sin(t * 1.13) * r, 0.4 + 0.5 * math.sin(t * 0.7))
			if wrap > 0 then -- spirale qui monte des pieds à la tête
				local a, R = s.wrap, 1.75 - 1.1 * math.clamp(age / HIDE_AT, 0, 1)
				p = p:Lerp(Vector3.new(math.cos(a) * R, math.sin(a) * R, 2.8 - 5 * math.clamp(age / HIDE_AT, 0, 1) + (s.phase % 1.4) - 0.7), wrap)
			end
			local across = Vector3.new(math.cos(s.phase + now * 0.8), math.sin(s.phase + now * 0.8), 0) * s.w / 2 * (1 - 0.6 * wrap)
			s.a.Position, s.b.Position = p - across, p + across
		end
	end
end)

return Fumee
