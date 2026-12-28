-- Serveur : seule autorité sur les tirs, la parade, la mana et les dégâts.
-- Les projectiles sont de simples données ici (aucune Part) ; les clients font le visuel.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Cfg = require(WZ.Config)
local Combat, FX = WZ.Combat, WZ.FX
local G, MANA = Cfg.Guard, Cfg.Mana

local states = {} -- [character] = état
local shots = {}
local serial = 0

local function giveWand(char, name)
	local old = char:FindFirstChild("Wand")
	if old then old:Destroy() end
	local arm = char:FindFirstChild("Right Arm")
	local src = WZ.Wands:FindFirstChild(name)
	if not (arm and src) then return end
	local w = src:Clone()
	w.Name = "Wand"
	local j = Instance.new("Motor6D")
	j.Name = "WandJoint"
	j.Part0, j.Part1 = arm, w
	j.C0, j.C1 = Cfg.WandC0, CFrame.new(w:GetAttribute("Grip"))
	w.CFrame = arm.CFrame * j.C0 * j.C1:Inverse()
	j.Parent = w
	w.Parent = char
	if not Players:GetPlayerFromCharacter(char) then return end
	-- rangée : une copie reste dans l'étui, contre la cuisse droite. Elle suit la jambe, donc elle ne la traverse jamais
	w.Transparency = 1
	if char:FindFirstChild("WandHip") then char.WandHip:Destroy() end
	local torso = char:WaitForChild("Torso")
	local function pin(part, c0, c1, to)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0, weld.C1 = to or torso, part, c0, c1
		weld.Parent = part
		part.Parent = char
	end
	local hip = src:Clone()
	hip.Name = "WandHip"
	local leg = char:WaitForChild("Right Leg")
	pin(hip, Cfg.Hip, CFrame.new(hip:GetAttribute("Grip")), leg)
	if char:FindFirstChild("Holster") then char.Holster:Destroy() end
	local case = WZ.Holster:Clone()
	pin(case, case:GetAttribute("Offset"), CFrame.identity, leg)
	-- le grimoire, à la ceinture dans le dos, à gauche. Corps l'ouvre et le déplace
	local book
	for _, n in { "BookBack", "BookFront", "BookSpine", "BookStrap" } do
		if char:FindFirstChild(n) then char[n]:Destroy() end
		local p = WZ.GrimoireModel[n]:Clone()
		local off = p:GetAttribute("Offset")
		pin(p, if book then book:GetAttribute("Offset"):Inverse() else Cfg.Book.Hip, off:Inverse(), book)
		book = book or p
	end
end

local function register(char, player)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root and char:WaitForChild("Right Arm", 10)) then
		warn("[Combat] personnage non R6 :", char.Name)
		return
	end
	local s = {
		char = char, hum = hum, root = root, player = player,
		mana = MANA.max, combo = 0, lastAtk = 0, busy = 0, spent = 0,
		armed = player == nil, stun = 0, daze = 0, ready = {}, parryUntil = 0, parryAt = 0, side = 1, dodgeUntil = 0, dodgeAt = 0,
	}
	states[char] = s
	giveWand(char, char:GetAttribute("WandName") or Cfg.DefaultWand)
	char:SetAttribute("Mana", MANA.max)
	CollectionService:AddTag(char, "Fighter")
	char.Destroying:Once(function() states[char] = nil end)
	hum.Died:Once(function() states[char] = nil end)
	return s
end

-- side : 1 = chasse le sort à droite, -1 = à gauche
local function parry(s, side, now)
	if not s.armed or s.char:GetAttribute("Smoke") or s.stun > now or s.pending or now - s.parryAt < G.cooldown - 0.12 then return false end
	local ping = s.player and math.min(s.player:GetNetworkPing(), 0.15) or 0
	s.parryAt, s.parryUntil, s.side, s.busy = now, now + G.window + ping, side, 0
	return true
end

-- kind : "Hit" (touché) ou "Parried" (son sort a été paré)
local function stun(s, kind, now)
	local t = Cfg.Stun[kind]
	s.stun, s.daze = math.max(s.stun, now + t.freeze), math.max(s.daze, now + t.daze)
	s.pending, s.parryUntil = nil, 0
	if s.char:GetAttribute("Smoke") then s.char:SetAttribute("Smoke", nil) end -- un sort reçu le fait sortir de la fumée
	s.char:SetAttribute("StunKind", kind)
	s.char:SetAttribute("Stun", (s.char:GetAttribute("Stun") or 0) + 1)
	if s.react then s.react(kind) end
end

local function finish(i, p, pos, normal, kind)
	local n = #shots
	shots[i] = shots[n]
	shots[n] = nil
	FX:FireAllClients("End", p.id, pos, normal, kind, p.idx)
end

-- le sort n'est pas arrêté : il est chassé sur le côté et continue sa route
local function deflect(p, s, pos, now)
	local cf = s.root.CFrame
	local dir = (cf.RightVector * s.side + cf.LookVector * 0.45 + Vector3.new(0, 0.3, 0)).Unit
	local caster = p.owner
	if not p.parried and caster ~= s and states[caster.char] then stun(caster, "Parried", now) end -- celui qui a lancé le sort perd sa garde
	p.parried = true
	p.owner, p.dir, p.pos, p.born = s, dir, pos, now - Cfg.Life + G.life
	p.speed = math.min(p.speed * G.speed, G.maxSpeed)
	p.params.FilterDescendantsInstances = { s.char }
	s.mana = math.min(MANA.max, s.mana + MANA.parryGain)
	s.parryUntil = math.max(s.parryUntil, now + 0.12) -- laisse parer deux sorts collés
	s.parryAt = now - G.cooldown + G.reward
	FX:FireAllClients("Deflect", p.id, pos, dir, p.speed, s.char, p.idx, caster.char)
end

-- la baguette saute de la main, puis revient toute seule
local function disarm(s, dir, t)
	if not s.armed then return end
	s.armed, s.parryUntil = false, 0
	local char, mark = s.char, {}
	s.lost = mark
	local wand = char:FindFirstChild("Wand")
	FX:FireAllClients("Disarm", char, dir, t)
	if wand then wand.Transparency = 1 end
	char:SetAttribute("Disarmed", true)
	task.delay(t, function()
		if s.lost ~= mark then return end
		s.lost, s.armed = nil, true
		if wand then wand.Transparency = 0 end
		char:SetAttribute("Disarmed", nil)
	end)
end

local function hitBody(i, p, s, pos, normal, now)
	if now <= s.parryUntil and p.dir:Dot(s.root.CFrame.LookVector) < -0.2 then
		return deflect(p, s, pos, now)
	end
	s.hum:TakeDamage(p.dmg)
	local m = Cfg.M1[p.idx]
	stun(s, if m.disarm and s.armed then "Disarmed" else "Hit", now)
	if m.disarm then disarm(s, p.dir, m.disarm) end
	local k = Cfg.M1[p.idx].knock
	if k then
		local v = (p.dir * Vector3.new(1, 0, 1)) * k + Vector3.new(0, 14, 0)
		if s.player then FX:FireClient(s.player, "Knock", v) else s.root.AssemblyLinearVelocity = v end
	end
	finish(i, p, pos, normal, "Hit")
end

local function charOf(inst)
	local m = inst:FindFirstAncestorWhichIsA("Model")
	while m and not states[m] do m = m:FindFirstAncestorWhichIsA("Model") end
	return m and states[m]
end

local function fire(s, idx, origin, dir, id)
	local m = Cfg.M1[idx]
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { s.char }
	local p = {
		id = id, idx = idx, owner = s, dir = dir, pos = origin, born = os.clock(),
		speed = m.speed, dmg = m.dmg, radius = m.radius, params = params,
	}
	table.insert(shots, p)
	FX:FireAllClients("Shot", id, idx, origin, dir, s.char)
	-- à bout portant : rien ne doit passer entre le torse et la pointe de la baguette
	local chest = s.root.Position + Vector3.new(0, 0.5, 0)
	local r = workspace:Raycast(chest, origin - chest, params)
	if r then
		local t = charOf(r.Instance)
		if t then hitBody(#shots, p, t, r.Position, r.Normal, os.clock())
		else finish(#shots, p, r.Position, r.Normal, "Wall") end
	end
end

-- spell : nom d'un sort de Cfg.Spells, ou rien pour un M1
local function begin(s, now, spell)
	if not s.armed or s.char:GetAttribute("Smoke") or s.stun > now or s.daze > now + 0.05 or now < s.busy - 0.08 then return end
	local cost = if spell then Cfg.Spells[spell].mana else MANA.m1
	if s.mana < cost then return end
	if spell then
		if now < (s.ready[spell] or 0) - 0.15 then return end
		s.ready[spell] = now + Cfg.Spells[spell].cooldown
	end
	local idx = spell or (if now - s.lastAtk > Cfg.ComboReset + 0.15 then 1 else s.combo % 4 + 1)
	if not spell then s.combo = idx end
	s.lastAtk, s.busy = now, now + Cfg.M1[idx].len
	s.mana -= cost
	s.spent = now
	s.pending = { idx = idx, t = now }
	return idx
end

Combat.OnServerEvent:Connect(function(player, what, a, b, c)
	local s = player.Character and states[player.Character]
	if not s then return end
	local now = os.clock()
	if what == "Attack" then
		begin(s, now)
	elseif what == "Cast" then
		if type(a) == "string" and Cfg.Spells[a] and table.find(Cfg.Slots, a) then begin(s, now, a) end
	elseif what == "Fire" then
		local q = s.pending
		if not q or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" or type(c) ~= "number" then return end
		if now - q.t < Cfg.M1[q.idx].cast * 0.6 or now - q.t > 1 then return end
		if not (b.Magnitude > 0.9 and b.Magnitude < 1.1) or not ((a - s.root.Position).Magnitude < 9) then return end
		s.pending = nil
		fire(s, q.idx, a, b.Unit, player.UserId .. ":" .. c)
	elseif what == "Parry" then
		parry(s, if a == -1 then -1 else 1, now)
	elseif what == "Smoke" then
		if a == true then
			if s.stun > now or now - (s.smokeAt or 0) < Cfg.Parkour.Smoke.cooldown - 0.2 then return end
			s.smokeAt, s.pending = now, nil
			s.char:SetAttribute("Smoke", true)
		else
			s.char:SetAttribute("Smoke", nil)
		end
	elseif what == "Dodge" then
		if s.stun > now or now - s.dodgeAt < Cfg.Parkour.Dodge.cooldown - 0.15 then return end
		s.dodgeAt, s.dodgeUntil = now, now + Cfg.Parkour.Dodge.safe
		s.pending, s.busy, s.parryUntil = nil, 0, 0 -- l'esquive annule un sort pas encore parti
	elseif what == "Roll" then -- deuxième appui juste après une esquive
		local R = Cfg.Parkour.Roll
		if s.stun > now or s.rolledAt == s.dodgeAt or now - s.dodgeAt > R.window + 0.3 then return end
		s.rolledAt = s.dodgeAt
		s.dodgeUntil = now + R.safe
		s.pending, s.busy, s.parryUntil = nil, 0, 0
	elseif what == "Equip" then
		if type(a) ~= "boolean" or s.armed == a or s.busy > now or s.lost then return end
		s.armed = a
		s.char:SetAttribute("Armed", a)
		-- elle passe de la hanche à la main quand la main l'attrape, et l'inverse
		task.delay(if a then Cfg.DrawAt else Cfg.SheatheAt, function()
			local w, hip = s.char:FindFirstChild("Wand"), s.char:FindFirstChild("WandHip")
			if w and s.armed == a then w.Transparency = a and 0 or 1 end
			if hip and s.armed == a then hip.Transparency = a and 1 or 0 end
		end)
	end
end)

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for i = #shots, 1, -1 do
		local p = shots[i]
		if not p then continue end
		local a = p.pos
		local b = a + p.dir * (p.speed * dt)
		local used = false
		-- 1) zone de parade devant chaque joueur qui vient de parer
		for _, s in states do
			if s.auto and s ~= p.owner then s.auto(p, a, now) end
			if now <= s.parryUntil and s ~= p.owner then
				local cf = s.root.CFrame
				local n = cf.LookVector
				local c = cf.Position + n * G.forward + Vector3.new(0, 0.3, 0)
				local da, db = (a - c):Dot(n), (b - c):Dot(n)
				if da >= 0 and db <= 0 and da ~= db then
					local h = a:Lerp(b, da / (da - db))
					if (h - c).Magnitude <= G.radius then
						used = true
						deflect(p, s, h, now)
						break
					end
				end
			end
		end
		if used then continue end
		-- 2) corps et décor
		local r = workspace:Spherecast(a, p.radius, b - a, p.params)
		if r then
			local s = charOf(r.Instance)
			if s and now < s.dodgeUntil then
				p.params:AddToFilter(s.char) -- esquivé : le sort passe à travers
				p.pos = a
			elseif s then hitBody(i, p, s, r.Position, r.Normal, now) else finish(i, p, r.Position, r.Normal, "Wall") end
		elseif now - p.born > Cfg.Life then
			finish(i, p, b, -p.dir, "Fade")
		else
			p.pos = b
		end
	end
end)

-- mana : 5 fois par seconde, envoyé seulement si la valeur change
task.spawn(function()
	while true do
		local dt = task.wait(0.2)
		local now = os.clock()
		for char, s in states do
			if now - s.spent > MANA.delay then s.mana = math.min(MANA.max, s.mana + MANA.regen * dt) end
			char:SetAttribute("Mana", math.floor(s.mana))
		end
	end
end)

local function onPlayer(plr)
	plr.CharacterAdded:Connect(function(c) register(c, plr) end)
	if plr.Character then task.spawn(register, plr.Character, plr) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end

-- Mannequins : Idle encaisse, Shooter tire (pour pratiquer la parade), Parrier pare un sort sur deux
local function dummy(model)
	local template = model:Clone()
	local mode = model:GetAttribute("Mode")
	local s = register(model)
	if not s then return end
	s.hum.BreakJointsOnDeath = true
	local animator = s.hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", s.hum)
	local tr = {}
	for k, v in Cfg.Anims do
		local an = Instance.new("Animation")
		an.AnimationId = v
		tr[k] = animator:LoadAnimation(an)
	end
	if mode == "Idle" then tr.Idle:Play(0.2) else tr.Combat:Play(0.2) end
	local flip = false
	s.react = function(kind)
		flip = not flip
		for i = 1, 4 do tr["M1_" .. i]:Stop(0.05) end
		tr[if kind ~= "Hit" then "Parried" elseif flip then "Hit" else "Hit2"]:Play(0.05)
	end
	local alive = true
	s.hum.Died:Once(function()
		alive = false
		task.wait(3)
		model:Destroy()
		template.Parent = workspace.Dummies
		dummy(template)
	end)
	if mode == "Parrier" then
		local ready = 0
		s.auto = function(p, pos, now)
			local to = s.root.Position - pos
			if now < ready or now < s.stun or to.Magnitude > p.speed * 0.13 + 3 or to.Unit:Dot(p.dir) < 0.9 then return end
			ready = now + 0.55
			s.root.CFrame = CFrame.lookAlong(s.root.Position, (-p.dir * Vector3.new(1, 0, 1)).Unit)
			s.parryAt = 0
			if parry(s, -s.side, now) then tr[if s.side == 1 then "Parry" else "Parry2"]:Play(0.04) end
		end
	elseif mode == "Shooter" then
		task.spawn(function()
			while alive do
				task.wait(s.combo == 4 and 2.2 or 0.75)
				local target, best = nil, 38 -- portée : approche-toi pour lancer l'entraînement
				for _, o in states do
					if o.player then
						local d = (o.root.Position - s.root.Position).Magnitude
						if d < best then target, best = o, d end
					end
				end
				if not (target and alive) then continue end
				local flat = Vector3.new(target.root.Position.X, s.root.Position.Y, target.root.Position.Z)
				s.root.CFrame = CFrame.lookAt(s.root.Position, flat)
				s.mana = MANA.max
				local idx = begin(s, os.clock())
				if not idx then continue end
				tr["M1_" .. idx]:Play(0.05)
				task.wait(Cfg.M1[idx].cast)
				if not (alive and s.pending and target.root.Parent) then continue end
				s.pending = nil
				local origin = s.root.CFrame * Vector3.new(0.8, 0.7, -4.5)
				serial += 1
				fire(s, idx, origin, (target.root.Position - origin).Unit, "d" .. serial)
			end
		end)
	end
end
for _, m in workspace:WaitForChild("Dummies"):GetChildren() do task.spawn(dummy, m) end
