-- Serveur : seule autorité sur les tirs, la parade, la mana et les dégâts.
-- Les projectiles sont de simples données ici (aucune Part) ; les clients font le visuel.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Cfg = require(WZ.Config)
local Families = require(WZ:WaitForChild("Families"))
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

-- les bonus de la famille du joueur
local function lineage(s)
	local b = Families.bonus(s.player and s.player:GetAttribute("Family"))
	s.max, s.regen, s.power, s.window = MANA.max + (b.mana or 0), MANA.regen * (1 + (b.regen or 0)), 1 + (b.power or 0), b.parry or 0
	s.mana = s.max
	s.char:SetAttribute("MaxMana", s.max)
	local health = 100 + (b.health or 0)
	if s.player and s.hum.MaxHealth ~= health then
		s.hum.MaxHealth = health
		s.hum.Health = health
	end
end

local release -- lâche la victime de Crucio (plus bas)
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
		max = MANA.max, regen = MANA.regen, power = 1, window = 0, -- changés par la famille
		armed = player == nil, stun = 0, daze = 0, ready = {}, parryUntil = 0, parryAt = 0, side = 1, dodgeUntil = 0, dodgeAt = 0,
	}
	states[char] = s
	giveWand(char, char:GetAttribute("WandName") or Cfg.DefaultWand)
	lineage(s)
	char:SetAttribute("Mana", s.max)
	CollectionService:AddTag(char, "Fighter")
	local function gone()
		if states[char] ~= s then return end
		release(s)
		if s.by then release(s.by) end
		states[char] = nil
	end
	char.Destroying:Once(gone)
	hum.Died:Once(gone)
	return s
end

-- side : 1 = chasse le sort à droite, -1 = à gauche
local function parry(s, side, now)
	if not s.armed or s.char:GetAttribute("Smoke") or s.stun > now or s.pending or now - s.parryAt < G.cooldown - 0.12 then return false end
	local ping = s.player and math.min(s.player:GetNetworkPing(), 0.15) or 0
	release(s)
	s.parryAt, s.parryUntil, s.side, s.busy = now, now + G.window + s.window + ping, side, 0
	return true
end

-- kind : "Hit" (touché) ou "Parried" (son sort a été paré)
local function stun(s, kind, now)
	local t = Cfg.Stun[kind]
	s.stun, s.daze = math.max(s.stun, now + t.freeze), math.max(s.daze, now + t.daze)
	s.pending, s.parryUntil = nil, 0
	release(s)
	if s.char:GetAttribute("Smoke") then s.char:SetAttribute("Smoke", nil) end -- un sort reçu le fait sortir de la fumée
	s.char:SetAttribute("StunKind", kind)
	s.char:SetAttribute("Stun", (s.char:GetAttribute("Stun") or 0) + 1)
	if s.react then s.react(kind) end
end

local function finish(i, p, pos, normal, kind, hurt)
	local n = #shots
	shots[i] = shots[n]
	shots[n] = nil
	FX:FireAllClients("End", p.id, pos, normal, kind, p.idx, p.n, hurt)
end

-- le sort n'est pas arrêté : il est chassé sur le côté et continue sa route
local function deflect(p, s, pos, now)
	local cf = s.root.CFrame
	local dir = (cf.RightVector * s.side + cf.LookVector * 0.45 + Vector3.new(0, 0.3, 0)).Unit
	local caster = p.owner
	if not p.parried and caster ~= s and states[caster.char] then stun(caster, "Parried", now) end -- celui qui a lancé le sort perd sa garde
	p.parried = true
	p.owner, p.dir, p.pos, p.born, p.life = s, dir, pos, now, G.life
	p.speed = math.min(p.speed * G.speed, G.maxSpeed)
	p.params.FilterDescendantsInstances = { s.char }
	s.mana = math.min(s.max, s.mana + MANA.parryGain)
	s.parryUntil = math.max(s.parryUntil, now + 0.12) -- laisse parer deux sorts collés
	s.parryAt = now - G.cooldown + G.reward
	FX:FireAllClients("Deflect", p.id, pos, dir, p.speed, s.char, p.idx, caster.char, p.n)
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

---------------------------------------------------------------- Crucio : tant que la touche est tenue, la victime est prise
function release(s)
	local h = s.hold
	if not h then return end
	s.hold = nil
	local v = h.victim
	v.by = nil
	local now = os.clock()
	v.stun, v.daze = now + 0.15, now + 0.45
	s.busy, s.spent = now + 0.2, now
	if v.char.Parent then v.char:SetAttribute("Agony", nil) end
	FX:FireAllClients("HoldEnd", s.char, v.char)
	if v.react then v.react(nil) end
end
local function seize(s, v, m, now)
	if s.hold or v.by or states[s.char] ~= s or states[v.char] ~= v then return end
	s.hold = { victim = v, m = m.hold, t = now, tick = now + m.hold.tick, seen = now }
	v.by = s
	v.char:SetAttribute("Agony", true)
	FX:FireAllClients("Hold", s.char, v.char)
	if v.react then v.react("Agony") end
end
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
local function stepHold(s, now, dt)
	local h = s.hold
	local v, m = h.victim, h.m
	s.mana, s.spent, s.busy = s.mana - m.drain * dt, now, now + 0.1
	v.stun, v.daze = now + 0.2, now + 0.4
	local gap = v.root.Position - s.root.Position
	local over = s.mana <= 0 or now - h.t > m.time or gap.Magnitude > m.range or not s.armed or (not s.keep and now - h.t > m.short)
	if not over and now > h.seen then
		h.seen = now + 0.2
		sight.FilterDescendantsInstances = CollectionService:GetTagged("Fighter")
		over = workspace:Raycast(s.root.Position + Vector3.new(0, 1, 0), gap, sight) ~= nil -- un mur coupe le lien
	end
	s.mana = math.max(s.mana, 0)
	if over then return release(s) end
	if now > h.tick then
		h.tick += m.tick
		v.hum:TakeDamage(m.dmg * s.power)
	end
end

---------------------------------------------------------------- Sectumsempra : la plaie saigne quand la victime bouge
local function wound(s, m, now)
	local b = s.bleed or { left = 0, level = 0 }
	b.m, b.till, b.left, b.level = m, now + m.time, math.min(b.left + m.max / 2, m.max), math.min(b.level + 1, 2)
	b.at, b.quiet = s.root.Position, now
	s.bleed = b
	s.char:SetAttribute("Bleed", b.level)
end
local function stepWound(s, now, dt)
	local b = s.bleed
	local p = s.root.Position
	local far = math.min((p - b.at).Magnitude, 90 * dt)
	b.at = p
	if far > 2.5 * dt then b.quiet = now end
	local d = math.min((far * b.m.step + b.m.still * dt) * b.level / 2, b.left)
	b.left -= d
	s.hum:TakeDamage(d)
	if b.left <= 0 or now > b.till or now - b.quiet > b.m.close then
		s.bleed = nil
		s.char:SetAttribute("Bleed", nil)
	end
end

local function hitBody(i, p, s, pos, normal, now)
	if now <= s.parryUntil and p.dir:Dot(s.root.CFrame.LookVector) < -0.2 then
		return deflect(p, s, pos, now)
	end
	local m = Cfg.M1[p.idx]
	stun(s, if m.disarm and s.armed then "Disarmed" else "Hit", now)
	s.hum:TakeDamage(p.dmg)
	if m.bleed and s.hum.Health > 0 then wound(s, m.bleed, now) end
	if m.hold and s.hum.Health > 0 and not p.parried then seize(p.owner, s, m, now) end
	if m.disarm then disarm(s, p.dir, m.disarm) end
	local k = Cfg.M1[p.idx].knock
	if k then
		local v = (p.dir * Vector3.new(1, 0, 1)) * k + Vector3.new(0, 14, 0)
		if s.player then FX:FireClient(s.player, "Knock", v) else s.root.AssemblyLinearVelocity = v end
	end
	finish(i, p, pos, normal, "Hit", s.char)
end

local function charOf(inst)
	local m = inst:FindFirstAncestorWhichIsA("Model")
	while m and not states[m] do m = m:FindFirstAncestorWhichIsA("Model") end
	return m and states[m]
end

local function fire(s, idx, origin, dir, id, n)
	local m = Cfg.M1[idx]
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { s.char }
	local p = {
		id = id, idx = idx, owner = s, dir = dir, pos = origin, born = os.clock(),
		speed = m.speed, dmg = m.dmg * s.power, radius = m.radius, params = params, life = m.life or Cfg.Life, n = n,
	}
	table.insert(shots, p)
	FX:FireAllClients("Shot", id, idx, origin, dir, s.char, n)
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
	if not s.armed or s.hold or s.char:GetAttribute("Smoke") or s.stun > now or s.daze > now + 0.05 or now < s.busy - 0.08 then return end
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
	s.pending = { idx = idx, t = now, n = 1 }
	s.keep = spell ~= nil and Cfg.Spells[spell].hold ~= nil -- jusqu'à ce que le client dise que la touche est relâchée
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
	elseif what == "Release" then
		s.keep = false
	elseif what == "Fire" then
		local q = s.pending
		if not q or typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" or type(c) ~= "number" then return end
		local m = Cfg.M1[q.idx]
		local casts = m.casts or { m.cast }
		if now - q.t < casts[q.n] * 0.6 or now - q.t > 1 then return end
		if not (b.Magnitude > 0.9 and b.Magnitude < 1.1) or not ((a - s.root.Position).Magnitude < 9) then return end
		local n = q.n
		q.n += 1
		if q.n > #casts then s.pending = nil end
		fire(s, q.idx, a, b.Unit, player.UserId .. ":" .. c, n)
	elseif what == "Parry" then
		parry(s, if a == -1 then -1 else 1, now)
	elseif what == "Smoke" then
		if a == true then
			if s.stun > now or now - (s.smokeAt or 0) < Cfg.Parkour.Smoke.cooldown - 0.2 then return end
			s.smokeAt, s.pending = now, nil
			release(s)
			s.char:SetAttribute("Smoke", true)
		else
			s.char:SetAttribute("Smoke", nil)
		end
	elseif what == "Dodge" then
		if s.stun > now or now - s.dodgeAt < Cfg.Parkour.Dodge.cooldown - 0.15 then return end
		s.dodgeAt, s.dodgeUntil = now, now + Cfg.Parkour.Dodge.safe
		release(s)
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
	for _, s in states do
		if s.hold then stepHold(s, now, dt) end
		if s.bleed then stepWound(s, now, dt) end
	end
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
		-- 1 bis) lame large : elle touche tout corps assez près de son fil
		local blade = Cfg.M1[p.idx].blade
		if blade then
			local tilt = math.rad(blade.tilt[p.n or 1] or 0)
			local edge = CFrame.lookAlong(Vector3.zero, p.dir) * CFrame.Angles(0, 0, tilt)
			for _, s in states do
				if s == p.owner or now < s.dodgeUntil then continue end
				local to = s.root.Position - a
				local along = to:Dot(p.dir)
				if along < -0.5 or along > (b - a).Magnitude + 0.5 then continue end
				if math.abs(to:Dot(edge.RightVector)) < blade.width / 2 + 0.8 and math.abs(to:Dot(edge.UpVector)) < 2.2 then
					used = true
					hitBody(i, p, s, s.root.Position + Vector3.new(0, 0.4, 0) - p.dir * 0.6, -p.dir, now)
					break
				end
			end
			if used then continue end
		end
		-- 2) corps et décor
		local r = workspace:Spherecast(a, p.radius, b - a, p.params)
		if r then
			local s = charOf(r.Instance)
			if s and now < s.dodgeUntil then
				p.params:AddToFilter(s.char) -- esquivé : le sort passe à travers
				p.pos = a
			elseif s then hitBody(i, p, s, r.Position, r.Normal, now) else finish(i, p, r.Position, r.Normal, "Wall") end
		elseif now - p.born > p.life then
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
			if now - s.spent > MANA.delay then s.mana = math.min(s.max, s.mana + s.regen * dt) end
			char:SetAttribute("Mana", math.floor(s.mana))
		end
	end
end)

local function onPlayer(plr)
	plr.CharacterAdded:Connect(function(c) register(c, plr) end)
	plr:GetAttributeChangedSignal("Family"):Connect(function()
		local s = plr.Character and states[plr.Character]
		if s then lineage(s) end
	end)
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
		tr.Agony:Stop(0.1)
		if not kind then return end
		if kind == "Agony" then
			for _, n in { "Hit", "Hit2", "Parried" } do tr[n]:Stop(0) end
			tr.Agony:Play(0.05)
			return
		end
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
