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
	-- rangée : une copie reste glissée à la hanche droite
	w.Transparency = 1
	if char:FindFirstChild("WandHip") then char.WandHip:Destroy() end
	local torso = char:WaitForChild("Torso")
	local function pin(part, c0, c1)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0, weld.C1 = torso, part, c0, c1
		weld.Parent = part
		part.Parent = char
	end
	local hip = src:Clone()
	hip.Name = "WandHip"
	pin(hip, Cfg.Hip, CFrame.new(hip:GetAttribute("Grip")))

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
		armed = player == nil, stun = 0, parryUntil = 0, parryAt = 0, side = 1, dodgeUntil = 0, dodgeAt = 0,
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

local function stun(s, t, now)
	s.stun = math.max(s.stun, now + t)
	s.pending, s.parryUntil = nil, 0
	if s.char:GetAttribute("Smoke") then s.char:SetAttribute("Smoke", nil) end -- un sort reçu le fait sortir de la fumée
	s.char:SetAttribute("Stun", (s.char:GetAttribute("Stun") or 0) + 1)
	s.char:SetAttribute("StunTime", t)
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
	p.owner, p.dir, p.pos, p.born = s, dir, pos, now - Cfg.Life + G.life
	p.speed = math.min(p.speed * G.speed, G.maxSpeed)
	p.params.FilterDescendantsInstances = { s.char }
	s.mana = math.min(MANA.max, s.mana + MANA.parryGain)
	s.parryUntil = math.max(s.parryUntil, now + 0.12) -- laisse parer deux sorts collés
	s.parryAt = now - G.cooldown + G.reward
	FX:FireAllClients("Deflect", p.id, pos, dir, p.speed, s.char, p.idx)
end

local function hitBody(i, p, s, pos, normal, now)
	if now <= s.parryUntil and p.dir:Dot(s.root.CFrame.LookVector) < -0.2 then
		return deflect(p, s, pos, now)
	end
	s.hum:TakeDamage(p.dmg)
	stun(s, Cfg.HitStun, now)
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

local function begin(s, now)
	if not s.armed or s.char:GetAttribute("Smoke") or s.stun > now or now < s.busy - 0.08 or s.mana < MANA.m1 then return end
	local idx = if now - s.lastAtk > Cfg.ComboReset + 0.15 then 1 else s.combo % 4 + 1
	s.combo, s.lastAtk, s.busy = idx, now, now + Cfg.M1[idx].len
	s.mana -= MANA.m1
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
	elseif what == "Equip" then
		if type(a) ~= "boolean" or s.armed == a or s.busy > now then return end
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
for _, p in Players:GetPla... (truncated)
