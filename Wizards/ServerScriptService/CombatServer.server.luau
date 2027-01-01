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
local push -- un joueur pousse pendant un clash (plus bas)
local cutClash -- arrête un clash sans gagnant (plus bas)
local corpses = {} -- [personnage] = sa racine : les morts encore là, que Delere peut effacer et que Secarer peut trancher
local slay -- laisse un mort par terre (plus bas)
local hurt -- enlève de la vie ; à zéro il tombe à terre, il ne meurt pas (plus bas)
-- réglage du panneau d'essai : ni délai ni mana pour les sorts
local function loose(s) return s.player ~= nil and s.player:GetAttribute("NoCooldown") == true end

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

---------------------------------------------------------------- santé mentale : gardée sur le joueur, elle survit à la mort
local MAD = Cfg.Sanity
local function spend(s, n) -- n > 0 : il s'enfonce ; n < 0 : il se calme
	if not s.player then return end
	local v = math.clamp((s.player:GetAttribute("Sanity") or MAD.max) - n, 0, MAD.max)
	s.player:SetAttribute("Sanity", v)
end

local release -- lâche la victime de Crucio, ou baisse le bouclier (plus bas)
local function register(char, player, bare) -- bare : un moldu, sans baguette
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
		armed = player == nil and not bare, stun = 0, daze = 0, ready = {}, parryUntil = 0, parryAt = 0, side = 1, dodgeUntil = 0, dodgeAt = 0,
	}
	states[char] = s
	if not bare then giveWand(char, char:GetAttribute("WandName") or player and player:GetAttribute("Wand") or Cfg.DefaultWand) end
	lineage(s)
	char:SetAttribute("Mana", s.max)
	if player then
		local function mind() char:SetAttribute("Sanity", player:GetAttribute("Sanity") or MAD.max) end
		mind()
		s.mind = player:GetAttributeChangedSignal("Sanity"):Connect(mind)
	end
	CollectionService:AddTag(char, "Fighter")
	local function gone()
		if states[char] ~= s then return end
		release(s)
		if s.by then release(s.by) end
		if s.clash then cutClash(s.clash) end
		if s.mind then s.mind:Disconnect() end
		states[char] = nil
	end
	char.Destroying:Once(gone)
	-- toutes les morts passent par ici : le corps reste entier, tombe et reste posé au sol au lieu de se démonter et de passer à travers
	hum.BreakJointsOnDeath = false
	hum.Died:Once(function()
		if states[char] ~= s then return end
		if not char:GetAttribute("Slain") and root.Parent then slay(s, "Slain", s.from or -root.CFrame.LookVector) end
		gone()
	end)
	return s
end

-- side : 1 = chasse le sort à droite, -1 = à gauche
local function parry(s, side, now)
	if not s.armed or s.clash or s.down or s.lift or s.char:GetAttribute("Smoke") or s.stun > now or s.pending and now - s.pending.t < 1 or now - s.parryAt < G.cooldown - 0.12 then return false end
	local ping = s.player and math.min(s.player:GetNetworkPing(), 0.15) or 0
	release(s)
	s.parryAt, s.parryUntil, s.side, s.busy = now, now + G.window + s.window + ping, side, 0
	return true
end

-- kind : "Hit" (touché) ou "Parried" (son sort a été paré)
local function stun(s, kind, now)
	if s.clash then cutClash(s.clash) end
	if s.down then return end
	local t = Cfg.Stun[kind]
	s.stun, s.daze = math.max(s.stun, now + t.freeze), math.max(s.daze, now + t.daze)
	s.pending, s.parryUntil = nil, 0
	release(s)
	if s.char:GetAttribute("Travel") then return end -- en route dans le téléphone
	s.char:SetAttribute("Broom", nil) -- touché : il tombe de son balai, ou se relève du banc
	s.char:SetAttribute("Sit", nil)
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
	if not p.parried and caster ~= s and states[caster.char] then stun(caster, if Cfg.M1[p.idx].punish then "Broken" else "Parried", now) end -- celui qui a lancé le sort perd sa garde
	p.parried = true
	p.owner, p.dir, p.pos, p.born, p.life = s, dir, pos, now, G.life
	p.speed = math.min(p.speed * G.speed, G.maxSpeed)
	p.params.FilterDescendantsInstances = { s.char }
	s.mana = math.min(s.max, s.mana + MANA.parryGain)
	s.parryUntil = math.max(s.parryUntil, now + 0.12) -- laisse parer deux sorts collés
	s.parryAt = now - G.cooldown + G.reward
	s.riposte = now + Cfg.Riposte -- un critique lancé tout de suite partira vite
	FX:FireAllClients("Deflect", p.id, pos, dir, p.speed, s.char, p.idx, caster.char, p.n)
end

-- la baguette saute de la main, puis revient toute seule
local function disarm(s, dir, t)
	if not s.armed then return end
	s.armed, s.parryUntil = false, 0
	s.char:SetAttribute("Lumos", nil)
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
local function lower(s, broken)
	if not s.shield then return end
	s.shield = nil
	s.busy, s.spent = os.clock() + 0.15, os.clock()
	if broken then s.ready.Protego = os.clock() + Cfg.Spells.Protego.shield.broken end
	if s.char.Parent then s.char:SetAttribute("Shield", nil) end
end
function release(s)
	lower(s)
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
	s.mana, s.spent, s.busy = s.mana - (if loose(s) then 0 else m.drain * dt), now, now + 0.1
	spend(s, m.mad * dt)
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
		hurt(v, m.dmg * s.power)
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
	hurt(s, d)
	if b.left <= 0 or now > b.till or now - b.quiet > b.m.close then
		s.bleed = nil
		s.char:SetAttribute("Bleed", nil)
	end
end

---------------------------------------------------------------- Protego : tant que la touche est tenue, rien ne passe par devant
local PRO = Cfg.Spells.Protego
local function raise(s, now)
	if not s.armed or s.hold or s.clash or s.shield or s.char:GetAttribute("Smoke") or s.stun > now or s.daze > now + 0.05 or now < s.busy - 0.08 then return end
	local ease = loose(s)
	if not ease and (now < (s.ready.Protego or 0) - 0.15 or s.mana < PRO.mana) then return end
	s.ready.Protego = if ease then nil else now + PRO.cooldown
	if not ease then s.mana -= PRO.mana end
	s.pending, s.spent, s.keep, s.shield = nil, now, true, { t = now }
	s.char:SetAttribute("Shield", true)
end
local function stepShield(s, now, dt)
	local m = PRO.shield
	s.mana, s.spent, s.busy = math.max(0, s.mana - (if loose(s) then 0 else m.drain * dt)), now, now + 0.1
	if s.mana <= 0 or now - s.shield.t > m.time or not s.armed or (not s.keep and now - s.shield.t > m.short) then lower(s) end
end
-- le sort s'écrase sur le bouclier ; un critique le brise
local function absorb(i, p, s, pos, now)
	local m = Cfg.M1[p.idx]
	s.mana = math.max(0, s.mana - p.dmg * PRO.shield.tax)
	local broken = m.heavy ~= nil or s.mana <= 0
	FX:FireAllClients("ShieldHit", s.char, pos, broken)
	finish(i, p, pos, -p.dir, "Fade")
	if broken then
		lower(s, true)
		stun(s, "Parried", now)
	end
end
local function shielded(s, p) return s.shield ~= nil and p.dir:Dot(s.root.CFrame.LookVector) < 0.25 end

local together -- deux sorts lancés en même temps (plus bas)

---------------------------------------------------------------- à terre : il rampe, puis se relève tout seul, ou quelqu'un l'aide (B). D'après le système de Kagura
local DOWN = Cfg.Down
local function down(s, now)
	if s.clash then cutClash(s.clash) end
	release(s)
	if s.by then release(s.by) end
	s.down = { till = now + DOWN.time }
	s.bleed, s.pending, s.parryUntil, s.keep = nil, nil, 0, false
	s.stun, s.dodgeUntil = math.huge, math.huge -- plus aucune action ; les sorts normaux passent au-dessus de lui
	s.hum.Health = 1
	for _, a in { "Broom", "Sit", "Smoke", "Lumos", "Bleed", "Agony" } do s.char:SetAttribute(a, nil) end
	s.char:SetAttribute("Down", workspace:GetServerTimeNow() + DOWN.time)
	if s.react then s.react("Down") end
end
local function rise(s, helped, now)
	s.down = nil
	s.stun, s.daze, s.dodgeUntil = now + DOWN.rise, now + DOWN.rise, now + DOWN.rise + 0.5 -- le temps de se remettre debout
	s.hum.Health = s.hum.MaxHealth * (if helped then DOWN.helped else DOWN.health)
	s.char:SetAttribute("Down", nil)
	if s.react then s.react(nil) end
end
function hurt(s, d)
	if s.down or s.hum.Health <= 0 or s.char:FindFirstChildOfClass("ForceField") then return end
	if s.hum.Health - d < 0.5 then down(s, os.clock()) else s.hum:TakeDamage(d) end
end
-- il aide quelqu'un à se relever
local function help(s, t, now)
	if not t or t == s or not t.down or s.lift or s.hold or s.shield or s.stun > now or s.busy > now + 0.1 or s.char:GetAttribute("Smoke") or s.char:GetAttribute("Broom") or s.char:GetAttribute("Sit") then return end
	if (t.root.Position - s.root.Position).Magnitude > DOWN.reach + 2 then return end
	s.lift, s.busy, s.pending = { t = t, at = now }, now + DOWN.lift, nil
	t.down.till = math.max(t.down.till, now + DOWN.lift + 0.3)
	s.char:SetAttribute("Lifting", true)
end
local function stepLift(s, now)
	local l = s.lift
	local t = l.t
	if now - l.at > DOWN.lift or s.stun > now or s.down or not l.done and (not t.down or states[t.char] ~= t or (t.root.Position - s.root.Position).Magnitude > DOWN.reach + 4) then
		s.lift = nil
		s.char:SetAttribute("Lifting", nil)
	elseif not l.done and now - l.at > DOWN.liftAt then
		l.done = true
		rise(t, true, now)
	end
end

---------------------------------------------------------------- les morts
-- kind : « Slain », il tombe mort et reste là ; « Dust », il s'efface en poussière ; « Cut », il est tranché. La chute, la poussière et les morceaux sont faits chez les joueurs, d'après l'attribut Slain
local function vanish(char) -- plus rien à voir : la poussière est partie
	task.delay(3.4, function()
		for _, x in char:GetDescendants() do
			if x:IsA("BasePart") or x:IsA("Decal") then x.Transparency = 1 end
		end
	end)
end
-- un mort ne touche plus rien ; les morceaux d'un corps tranché (faits chez les joueurs) touchent le décor, les vivants et les autres morceaux, jamais les membres d'origine
local Physics = game:GetService("PhysicsService")
Physics:RegisterCollisionGroup("Dead")
Physics:RegisterCollisionGroup("Pieces")
for _, g in Physics:GetRegisteredCollisionGroups() do
	if g.name ~= "Pieces" then Physics:CollisionGroupSetCollidable("Dead", g.name, false) end
end
Physics:CollisionGroupSetCollidable("Dead", "Pieces", false)
-- où la lame passe : une hauteur sur l'axe du corps, et sa pente. up nul : un corps déjà par terre, chaque joueur trouve la pente lui-même
local function cleave(char, root, at, up, dir)
	if up.Magnitude > 0.1 then
		local axis = root.CFrame.UpVector
		local lean = axis:Dot(up)
		local h = if math.abs(lean) > 0.3 then (at - root.Position):Dot(up) / lean else 0
		at = root.CFrame * Vector3.new(0, math.clamp(h, -2.75, 1.95), 0)
	end
	char:SetAttribute("CutAt", root.CFrame:PointToObjectSpace(at))
	char:SetAttribute("CutUp", up)
	char:SetAttribute("CutDir", dir)
end
function slay(s, kind, dir, at, up)
	local char, root = s.char, s.root
	if s.clash then cutClash(s.clash) end
	release(s)
	if s.by then release(s.by) end
	s.bleed, s.pending = nil, nil
	if s.down and kind == "Cut" then up = Vector3.zero end -- déjà par terre : la lame tombe en travers du corps
	s.down = nil
	for _, a in { "Broom", "Sit", "Smoke", "Lumos", "Bleed" } do char:SetAttribute(a, nil) end
	s.hum.BreakJointsOnDeath = false
	-- son élan, le sens du coup, et l'endroit où il était : les joueurs font tomber le corps à partir de là. Aucune animation
	local v = root.AssemblyLinearVelocity
	char:SetAttribute("Momentum", if v.Magnitude > 70 then v.Unit * 70 else v)
	char:SetAttribute("CutDir", dir)
	if kind == "Cut" then cleave(char, root, at or root.Position + Vector3.new(0, 0.3, 0), up or Vector3.yAxis, dir) end
	root.Anchored = true
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch, p.CollisionGroup = false, false, false, "Dead" end
	end
	char:SetAttribute("Down", nil)
	char:SetAttribute("Lifting", nil)
	char:SetAttribute("Slain", kind) -- en dernier : tout le reste est déjà connu des joueurs
	s.hum.Health = 0
	if kind == "Dust" then vanish(char) else corpses[char] = root end
	char.Destroying:Once(function() corpses[char] = nil end)
end
local function hitBody(i, p, s, pos, normal, now)
	s.from = p.dir -- s'il meurt, il tombe dans ce sens
	if shielded(s, p) then return absorb(i, p, s, pos, now) end
	if together(i, p, s, pos, now) then return end
	if not Cfg.M1[p.idx].heavy and now <= s.parryUntil and p.dir:Dot(s.root.CFrame.LookVector) < -0.2 then
		return deflect(p, s, pos, now)
	end
	local m = Cfg.M1[p.idx]
	if m.kill then
		finish(i, p, if m.kill == "Cut" then p.touch or pos else pos, normal, if m.kill == "Cut" then "Cleave" else "Heavy", s.char)
		return slay(s, m.kill, p.dir, p.touch, p.edge)
	end
	local pain = p.dmg
	if m.punish and now < s.daze then pain *= m.punish end -- cible déjà sonnée : le critique fait plus mal
	stun(s, if m.disarm and s.armed then "Disarmed" else m.stun or "Hit", now)
	hurt(s, pain)
	if m.bleed and not s.down then wound(s, m.bleed, now) end
	if m.hold and not s.down and not p.parried then seize(p.owner, s, m, now) end
	if m.disarm and not s.down then disarm(s, p.dir, m.disarm) end
	local k = Cfg.M1[p.idx].knock
	if k then
		local v = (p.dir * Vector3.new(1, 0, 1)) * k + Vector3.new(0, 14, 0)
		if s.player then FX:FireClient(s.player, "Knock", v) else s.root.AssemblyLinearVelocity = v end
	end
	finish(i, p, pos, normal, if m.punish then "Heavy" else "Hit", s.char)
end

local function charOf(inst)
	local m = inst:FindFirstAncestorWhichIsA("Model")
	while m and not states[m] do m = m:FindFirstAncestorWhichIsA("Model") end
	return m and states[m]
end

local function fire(s, idx, origin, dir, id, n, loose) -- loose : sort dévié, sans tir à bout portant
	local m = Cfg.M1[idx]
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { s.char }
	local p = {
		id = id, idx = idx, owner = s, dir = dir, pos = origin, born = os.clock(),
		speed = m.speed, dmg = (m.dmg or 0) * s.power, radius = m.radius, params = params, life = m.life or Cfg.Life, n = n, began = s.pendingT,
	}
	table.insert(shots, p)
	FX:FireAllClients("Shot", id, idx, origin, dir, s.char, n)
	if loose then return end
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
	if not s.armed or s.shield or s.hold or s.clash or s.down or s.lift or s.char:GetAttribute("Smoke") or s.char:GetAttribute("Broom") or s.char:GetAttribute("Sit") or s.stun > now or s.daze > now + 0.05 or now < s.busy - 0.08 then return end
	local ease = loose(s)
	local cost = if ease then 0 elseif spell then Cfg.Spells[spell].mana else MANA.m1
	if s.mana < cost then return end
	if spell then
		if not ease and now < (s.ready[spell] or 0) - 0.15 then return end
		s.ready[spell] = if ease then nil else now + Cfg.Spells[spell].cooldown
		if Cfg.Spells[spell].mad then spend(s, Cfg.Spells[spell].mad) end -- la magie noire abîme celui qui la lance
	end
	local idx = spell or (if now - s.lastAtk > Cfg.ComboReset + 0.15 then 1 else s.combo % 4 + 1)
	if not spell then s.combo = idx end
	local quick = Cfg.M1[idx].quick
	local pace = if quick and now < (s.riposte or 0) + 0.1 then quick else 1
	s.riposte = nil
	s.lastAtk, s.busy = now, now + Cfg.M1[idx].len / pace
	if quick or Cfg.M1[idx].kill then FX:FireAllClients("Charge", s.char, Cfg.M1[idx].cast / pace, Cfg.M1[idx].color) end
	s.mana -= cost
	s.spent = now
	s.pending, s.pendingT = { idx = idx, t = now, n = 1 }, now
	s.keep = spell ~= nil and Cfg.Spells[spell].hold ~= nil -- jusqu'à ce que le client dise que la touche est relâchée
	return idx
end

---------------------------------------------------------------- clash : deux sorts se rencontrent, les deux sorciers poussent
local CL = Cfg.Clash
local clashes = {}
local CLASHES = { "Clash", "Clash2", "Clash3" }
local function endClash(c, winner, now)
	if not clashes[c.id] then return end
	clashes[c.id] = nil
	local loser = winner and (if winner == c.a then c.b else c.a)
	for _, s in { c.a, c.b } do
		s.clash = nil
		s.stun, s.busy, s.daze = now, now + 0.15, now
		if s.char.Parent then
			s.char:SetAttribute("Clash", nil)
			s.char:SetAttribute("Pull", nil)
		end
		if s.react then s.react(nil) end
	end
	FX:FireAllClients("ClashEnd", c.id, winner and winner.char, loser and loser.char)
	if not loser or not loser.root.Parent or loser.hum.Health <= 0 then return end
	local m = Cfg.M1[(if winner == c.a then c.p else c.q).idx]
	if m.kill then return slay(loser, m.kill, (loser.root.Position - winner.root.Position).Unit) end
	stun(loser, "Heavy", now)
	hurt(loser, (c.p.dmg + c.q.dmg) * CL.power)
	local away = ((loser.root.Position - winner.root.Position) * Vector3.new(1, 0, 1)).Unit
	if m.disarm and not loser.down then disarm(loser, away, m.disarm) end -- le gagnant garde l'effet de son sort
	if m.bleed and not loser.down then wound(loser, m.bleed, now) end
	local v = away * 52 + Vector3.new(0, 20, 0)
	if loser.player then FX:FireClient(loser.player, "Knock", v) else loser.root.AssemblyLinearVelocity = v end
end
function cutClash(c) endClash(c, nil, os.clock()) end
local function startClash(p, q, now)
	local a, b = p.owner, q.owner
	serial += 1
	local c = { id = "c" .. serial, a = a, b = b, p = p, q = q, x = 0.5, t = now, said = 0, clicks = { [a] = {}, [b] = {} } }
	clashes[c.id] = c
	for _, s in { a, b } do
		local foe = if s == a then b else a
		release(s)
		if s.by then release(s.by) end
		s.pending, s.parryUntil, s.clash = nil, 0, c
		s.char:SetAttribute("Clash", true)
		s.pose = CLASHES[math.random(#CLASHES)] -- une chance sur trois chacune
		if not s.player then s.root.CFrame = CFrame.lookAt(s.root.Position, Vector3.new(foe.root.Position.X, s.root.Position.Y, foe.root.Position.Z)) end
		if s.react then s.react("Clash") end
	end
	FX:FireAllClients("Clash", c.id, a.char, b.char, p.idx, q.idx, a.pose, b.pose)
end
-- un des deux arrache les baguettes du lien : les deux sorts partent sur le côté et les deux sorciers sont sonnés
local function fling(s, side, now)
	local c = s.clash
	if now - c.t < CL.fling.after or not clashes[c.id] then return end
	clashes[c.id] = nil
	local a, b = c.a, c.b
	local from, to = a.root.Position + Vector3.new(0, 0.6, 0), b.root.Position + Vector3.new(0, 0.6, 0)
	local mid = from:Lerp(to, 0.06 + 0.88 * c.x)
	local across = s.root.CFrame.RightVector * side * Vector3.new(1, 0, 1)
	FX:FireAllClients("ClashFling", c.id, s.char, across)
	for _, x in { a, b } do if x.char.Parent then x.char:SetAttribute("Pull", nil) end end
	for i, x in { a, b } do
		x.clash = nil
		x.busy, x.stun, x.daze = now, 0, 0
		if x.char.Parent then x.char:SetAttribute("Clash", nil) end
		if x.react then x.react(nil) end
	end
	-- les deux sorts continuent leur route : ils peuvent toucher quelqu'un d'autre
	for i, p in { c.p, c.q } do
		serial += 1
		local ahead = (if i == 1 then to - from else from - to) * Vector3.new(1, 0, 1)
		local dir = (across.Unit * (if i == 1 then 1 else 0.82) + ahead.Unit * 0.22 + Vector3.new(0, if i == 1 then 0.34 else 0.16, 0)).Unit
		fire(p.owner, p.idx, mid + across.Unit * 1.4, dir, "f" .. serial, nil, true)
	end
	for _, x in { a, b } do stun(x, "Flung", now) end
end
-- un clic de plus : x va vers 1 quand « a » gagne. Les clics trop rapides pour une main ne comptent pas
function push(s, now)
	local c = s.clash
	local l = c.clicks[s]
	while l[1] and now - l[1] > 1 do table.remove(l, 1) end
	if #l >= CL.fastest or (l[#l] and now - l[#l] < 0.035) then return end
	table.insert(l, now)
	c.x += CL.step * (if s == c.a then 1 else -1)
	c.last = s
end
local function stepClash(c, now)
	local a, b = c.a, c.b
	a.stun, b.stun = now + 0.2, now + 0.2
	if states[a.char] ~= a or states[b.char] ~= b or (a.root.Position - b.root.Position).Magnitude > CL.far + 15 then return endClash(c, nil, now) end
	for _, s in { a, b } do -- les mannequins cliquent aussi, à peu près comme quelqu'un
		if not s.player and now > (s.nextClick or 0) then
			s.nextClick = now + 0.13 + math.random() * 0.12
			push(s, now)
		end
	end
	if now - c.said > 0.07 and c.last then
		FX:FireAllClients("ClashPush", c.id, c.x, c.last.char)
		c.said, c.last = now, nil
	end
	if c.x >= 1 then endClash(c, a, now)
	elseif c.x <= 0 then endClash(c, b, now)
	elseif now - c.t > CL.time then endClash(c, if math.abs(c.x - 0.5) < CL.tie then nil elseif c.x > 0.5 then a else b, now) end
end
-- il est touché pendant qu'il lançait lui aussi un sort vers l'autre : les deux partent en même temps, donc clash
function together(i, p, s, pos, now)
	local q, o = s.pending, p.owner
	if not Cfg.Later.Clash or type(p.idx) ~= "string" or not q or type(q.idx) ~= "string" or p.parried or math.abs((p.began or 0) - q.t) > CL.together then return false end
	if s.clash or o.clash or states[o.char] ~= o or o.stun > now or s.stun > now or now < s.dodgeUntil or p.dir:Dot(s.root.CFrame.LookVector) > -0.4 or (o.root.Position - s.root.Position).Magnitude < CL.near then return false end
	finish(i, p, pos, -p.dir, "Fade")
	startClash(p, { idx = q.idx, owner = s, dmg = (Cfg.M1[q.idx].dmg or 0) * s.power }, now)
	return true
end
-- deux vrais sorts qui se croisent de face : clash. Déjà dévié ou trop près : ils s'annulent. Les M1 passent toujours
local function meet(dt, now)
	local i = #shots
	while i > 1 do
		local p = shots[i]
		for j = i - 1, 1, -1 do
			local q = shots[j]
			if type(p.idx) ~= "string" or type(q.idx) ~= "string" or p.owner == q.owner or p.dir:Dot(q.dir) > -0.5 then continue end
			local d, v = q.pos - p.pos, p.dir * p.speed - q.dir * q.speed
			local t = math.clamp(d:Dot(v) / v:Dot(v), 0, dt)
			local pm, qm = Cfg.M1[p.idx], Cfg.M1[q.idx]
			if (d - v * t).Magnitude > p.radius + q.radius + CL.reach + (if pm.blade or qm.blade then 1.6 else 0) then continue end
			local mid = (p.pos + p.dir * p.speed * t + q.pos + q.dir * q.speed * t) / 2
			local a, b = p.owner, q.owner
			local gap = (a.root.Position - b.root.Position).Magnitude
			local duel = not p.parried and not q.parried and not a.clash and not b.clash and states[a.char] == a and states[b.char] == b
				and a.stun <= now and b.stun <= now and gap > CL.near and gap < CL.far and not a.char:GetAttribute("Smoke") and not b.char:GetAttribute("Smoke")
			finish(i, p, mid, -p.dir, if duel then "Fade" else "Wall")
			finish(j, q, mid, -q.dir, "Fade")
			if duel then startClash(p, q, now) end
			i -= 1 -- deux sorts de moins dans la liste
			break
		end
		i = math.min(i - 1, #shots)
	end
end

-- Lumos : allumer, éteindre
local function light(s, now)
	local m = Cfg.Spells.Lumos
	if not s.armed or s.stun > now or not loose(s) and now < (s.ready.Lumos or 0) - 0.1 or s.char:GetAttribute("Smoke") then return end
	s.ready.Lumos = now + m.cooldown
	if s.char:GetAttribute("Lumos") then
		s.char:SetAttribute("Lumos", nil)
	elseif s.mana >= m.mana then
		s.mana, s.spent = s.mana - m.mana, now
		s.char:SetAttribute("Lumos", true)
	end
end
Combat.OnServerEvent:Connect(function(player, what, a, b, c, d, e)
	local s = player.Character and states[player.Character]
	if not s then return end
	local now = os.clock()
	if s.clash then
		if what == "Push" then push(s, now)
		elseif what == "Pull" then -- il tire sur les fils : montré à tout le monde
			if type(a) == "number" and a == a then s.char:SetAttribute("Pull", math.round(math.clamp(a, -1, 1) * 50) / 50) end
		elseif what == "Fling" then fling(s, if a == -1 then -1 else 1, now) end
		return
	end
	if s.down then return end
	if what == "Lift" then return help(s, typeof(a) == "Instance" and states[a] or nil, now) end
	if s.lift and what ~= "Release" then return end
	if what == "Attack" then
		begin(s, now)
	elseif what == "Cast" then
		if a == "Protego" then
			raise(s, now)
		elseif a == "Lumos" then
			light(s, now)
		elseif type(a) == "string" and Cfg.Spells[a] and (a == "Critical" or table.find(Cfg.Slots, a)) then begin(s, now, a) end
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
		-- il vise un mort : on le note, et le sort s'arrête sur lui
		local p = shots[#shots]
		if m.kill and p and p.owner == s and p.pos == a and typeof(d) == "Instance" and corpses[d] and typeof(e) == "Vector3" and ((e - corpses[d].Position) * Vector3.new(1, 0, 1)).Magnitude < 40 and (e - a):Dot(p.dir) > 0 then p.prey, p.goal = d, a + p.dir * (e - a):Dot(p.dir) end
	elseif what == "Parry" then
		parry(s, if a == -1 then -1 else 1, now)
	elseif what == "Smoke" then
		if a == true then
			if s.stun > now or not loose(s) and now - (s.smokeAt or 0) < Cfg.Parkour.Smoke.cooldown - 0.2 then return end
			s.smokeAt, s.pending = now, nil
			release(s)
			s.char:SetAttribute("Smoke", true)
		else
			s.char:SetAttribute("Smoke", nil)
		end
	elseif what == "Hood" then -- T : relever la capuche et mettre le masque, ou l'inverse
		local cape = s.char:GetAttribute("Cape")
		if not cape or s.stun > now or s.busy > now + 0.1 or now - (s.hoodAt or 0) < 1.5 or s.char:GetAttribute("Smoke") or s.char:GetAttribute("Broom") or s.char:GetAttribute("Sit") then return end
		s.hoodAt = now
		cape = if a == true then "Closed" else "Open"
		s.char:SetAttribute("Cape", cape)
		player:SetAttribute("Cape", cape)
	elseif what == "Broom" then
		if a == true then
			if s.stun > now or s.hold or s.shield or not loose(s) and now - (s.broomAt or 0) < Cfg.Broom.cooldown - 0.3 or s.char:GetAttribute("Sit") or s.char:GetAttribute("Smoke") then return end
			s.broomAt, s.pending = now, nil
			s.char:SetAttribute("Broom", true)
		else
			s.char:SetAttribute("Broom", nil)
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
		if not a then s.char:SetAttribute("Lumos", nil) end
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
		if s.shield then stepShield(s, now, dt) end
		if s.hold then stepHold(s, now, dt) end
		if s.bleed then stepWound(s, now, dt) end
		if s.lift then stepLift(s, now) end
		if s.down then
			if now > s.down.till then rise(s, false, now) elseif s.hum.Health > 1 then s.hum.Health = 1 end -- la vie ne remonte pas au sol
		end
	end
	for _, c in clashes do stepClash(c, now) end
	if Cfg.Later.Clash and #shots > 1 then meet(dt, now) end
	for i = #shots, 1, -1 do
		local p = shots[i]
		if not p then continue end
		local a = p.pos
		local b = a + p.dir * (p.speed * dt)
		local used = false
		-- 1) zone de parade devant chaque joueur qui vient de parer
		for _, s in states do
			if s.auto and s ~= p.owner then s.auto(p, a, now) end
			if s ~= p.owner and shielded(s, p) then
				local c, ab, R = s.root.Position + Vector3.new(0, 0.3, 0), b - a, PRO.shield.radius + (Cfg.M1[p.idx].heavy or 0) * 0.5
				local near = a + ab * math.clamp((c - a):Dot(ab) / ab:Dot(ab), 0, 1)
				if (near - c).Magnitude < R then
					used = true
					local out = a - c
					absorb(i, p, s, if out.Magnitude > 0.1 then c + out.Unit * PRO.shield.radius else a, now)
					break
				end
			end
			if now <= s.parryUntil and s ~= p.owner and not Cfg.M1[p.idx].heavy then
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
		-- quelqu'un à terre : seul un sort mortel peut encore l'atteindre
		if Cfg.M1[p.idx].kill then
			for _, s in states do
				if not s.down or s == p.owner then continue end
				local ab, c = b - a, s.root.Position - Vector3.new(0, 2.2, 0)
				local near = a + ab * math.clamp((c - a):Dot(ab) / ab:Dot(ab), 0, 1)
				if (near - c).Magnitude < 2.9 then
					used = true
					p.touch, p.edge = near, Vector3.zero
					hitBody(i, p, s, near, -p.dir, now)
					break
				end
			end
			if used then continue end
		end
		-- un mort sur son passage : Delere l'efface, Secarer le tranche. Visé, le sort s'arrête exactement où le joueur l'a mis ; sinon il suffit de passer près du corps
		local kill = Cfg.M1[p.idx].kill
		if kill == "Dust" or kill == "Cut" then
			for char, root in corpses do
				if kill == "Cut" and char:GetAttribute("Slain") == "Cut" then continue end
				local near
				if p.prey == char then
					if (b - p.goal):Dot(p.dir) > -1 then near = p.goal end
				elseif not p.prey then
					local ab = b - a
					local c = root.Position - Vector3.new(0, 2.5, 0) -- le corps est tombé à peu près là
					local q = a + ab * math.clamp((c - a):Dot(ab) / ab:Dot(ab), 0, 1)
					if (q - c).Magnitude < 3.2 then near = q end
				end
				if not near then continue end
				used = true
				if kill == "Dust" then
					corpses[char] = nil
					char:SetAttribute("Slain", "Dust")
					vanish(char)
				else
					cleave(char, root, near, Vector3.zero, p.dir)
					char:SetAttribute("Slain", "Cut")
				end
				finish(i, p, near, -p.dir, if kill == "Dust" then "Heavy" else "Cleave", char)
				break
			end
			if used then continue end
		end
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
				local lift = to:Dot(edge.UpVector) -- milieu du corps au-dessus (+) ou au-dessous (-) de la lame
				if math.abs(to:Dot(edge.RightVector)) < blade.width / 2 + 0.8 and lift < (blade.down or 2.2) and lift > -(blade.up or 2.2) then
					used = true
					p.touch, p.edge = a + p.dir * along, edge.UpVector
					hitBody(i, p, s, s.root.Position + Vector3.new(0, 0.4, 0) - p.dir * 0.6, -p.dir, now)
					break
				end
			end
			if used then continue end
		end
		-- 1 ter) le critique est gros : il touche tout corps qu'il frôle
		local heavy = Cfg.M1[p.idx].heavy
		if heavy then
			local ab = b - a
			for _, s in states do
				if s == p.owner or now < s.dodgeUntil then continue end
				local at = s.root.Position
				local near = a + ab * math.clamp((at - a):Dot(ab) / ab:Dot(ab), 0, 1)
				local gap = near - at
				if (gap * Vector3.new(1, 0, 1)).Magnitude < heavy and math.abs(gap.Y) < heavy + 1.6 then
					used = true
					hitBody(i, p, s, at + Vector3.new(0, 0.4, 0) - p.dir * 0.8, -p.dir, now)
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
			elseif s then
				if blade then p.touch, p.edge = r.Position, (CFrame.lookAlong(Vector3.zero, p.dir) * CFrame.Angles(0, 0, math.rad(blade.tilt[p.n or 1] or 0))).UpVector end
				hitBody(i, p, s, r.Position, r.Normal, now)
			else finish(i, p, r.Position, r.Normal, "Wall") end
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
			if char:GetAttribute("Sit") then spend(s, -MAD.bench * dt) end -- assis au calme, il reprend ses esprits
		end
	end
end)

local function onPlayer(plr)
	plr.CharacterAdded:Connect(function(c) register(c, plr) end)
	plr:GetAttributeChangedSignal("Family"):Connect(function()
		local s = plr.Character and states[plr.Character]
		if s then lineage(s) end
	end)
	-- nouvelle baguette choisie à la boutique, ou personnage qui vient d'être chargé
	plr:GetAttributeChangedSignal("Wand"):Connect(function()
		local s = plr.Character and states[plr.Character]
		if not s or s.lost or s.clash then return end
		giveWand(s.char, plr:GetAttribute("Wand") or Cfg.DefaultWand)
		if s.armed then s.char.Wand.Transparency, s.char.WandHip.Transparency = 0, 1 end
	end)
	if plr.Character then task.spawn(register, plr.Character, plr) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end

-- Mannequins : Idle encaisse, Shooter tire (pour pratiquer la parade), Parrier pare un sort sur deux, Duelist répond à tes sorts (pour pratiquer le clash)
local function dummy(model)
	local template = model:Clone()
	local mode = model:GetAttribute("Mode")
	local s = register(model)
	if not s then return end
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
		for _, n in CLASHES do tr[n]:Stop(0.1) end
		if not kind or kind == "Down" then return end
		if kind == "Clash" then
			tr.CastDisarm:Stop(0.05)
			tr[s.pose]:Play(0.08)
			return
		end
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
		task.wait(Cfg.Corpse)
		model:Destroy()
		template.Parent = workspace.Dummies
		dummy(template)
	end)
	if mode == "Parrier" then
		local ready = 0
		s.auto = function(p, pos, now)
			local to = s.root.Position - pos
			if s.down or now < ready or now < s.stun or to.Magnitude > p.speed * 0.13 + 3 or to.Unit:Dot(p.dir) < 0.9 then return end
			ready = now + 0.55
			s.root.CFrame = CFrame.lookAlong(s.root.Position, (-p.dir * Vector3.new(1, 0, 1)).Unit)
			s.parryAt = 0
			if parry(s, -s.side, now) then tr[if s.side == 1 then "Parry" else "Parry2"]:Play(0.04) end
		end
	elseif mode == "Duelist" then
		task.spawn(function()
			while alive do
				task.wait(0.05)
				local target
				for _, o in states do
					if o.player and o.pending and type(o.pending.idx) == "string" and not o.answered and (o.root.Position - s.root.Position).Magnitude < 60 then target = o end
				end
				if not target or s.clash or s.down then continue end
				target.answered = true -- une réponse par sort
				task.delay(1, function() target.answered = nil end)
				local flat = Vector3.new(target.root.Position.X, s.root.Position.Y, target.root.Position.Z)
				s.root.CFrame = CFrame.lookAt(s.root.Position, flat)
				s.mana, s.ready.Disarm = MANA.max, nil
				-- il attend que ton sort soit presque parti
				local m = Cfg.M1[target.pending.idx]
				task.wait(math.max(0, m.cast - Cfg.M1.Disarm.cast - 0.17))
				if not begin(s, os.clock(), "Disarm") then continue end
				tr.CastDisarm:Play(0.05)
				task.wait(Cfg.M1.Disarm.cast)
				if not (alive and s.pending and target.root.Parent) then continue end
				s.pending = nil
				local origin = s.root.CFrame * Vector3.new(0.8, 0.7, -4.5)
				serial += 1
				fire(s, "Disarm", origin, (target.root.Position + Vector3.new(0, 0.4, 0) - origin).Unit, "d" .. serial)
			end
		end)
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
				if not (target and alive) or s.down then continue end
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

-- les passants (script Passants) : ils reçoivent les sorts, sans rien savoir faire. Leur réaction est là-bas
local function muggle(char)
	local s = register(char, nil, true)
	if s then s.react = function(kind) char:SetAttribute("React", kind) char:SetAttribute("Reacted", os.clock()) end end
end
CollectionService:GetInstanceAddedSignal("Muggle"):Connect(muggle)
for _, c in CollectionService:GetTagged("Muggle") do task.spawn(muggle, c) end
