-- Client : touches, animations, visée et retour visuel. Le serveur décide du reste.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local WZ = RS:WaitForChild("WZ")
local Cfg = require(WZ:WaitForChild("Config"))
local Spell = require(WZ:WaitForChild("SpellFX"))
local Combat, FX = WZ:WaitForChild("Combat"), WZ:WaitForChild("FX")
local Parkour = require(WZ:WaitForChild("Parkour"))
local Grimoire = require(WZ:WaitForChild("Grimoire"))
local Carte = require(WZ:WaitForChild("Carte"))
local Telephone = require(WZ:WaitForChild("Telephone"))
local Groupe = require(WZ:WaitForChild("Groupe"))
local Duel = require(WZ:WaitForChild("Duel"))
local Folie = require(WZ:WaitForChild("Folie"))
local Cape = require(WZ:WaitForChild("Cape"))
require(WZ:WaitForChild("Balai"))
local Banc = require(WZ:WaitForChild("Banc"))
local Panneau = require(WZ:WaitForChild("Panneau"))
local Barre = require(WZ:WaitForChild("Barre"))
local Coupe = require(WZ:WaitForChild("Coupe"))
require(WZ:WaitForChild("Fumee")) -- nuages de fumée de tous les personnages
local ctx = RS:WaitForChild("Inputs"):WaitForChild("CombatContext")
local player = Players.LocalPlayer

local anims = {}
for k, v in Cfg.Anims do
	local a = Instance.new("Animation")
	a.AnimationId = v
	anims[k] = a
end
task.spawn(function()
	local l = {}
	for _, a in anims do table.insert(l, a) end
	game:GetService("ContentProvider"):PreloadAsync(l)
end)

local me -- état du personnage actuel
local shotN = 0
local shake = 0
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

local function loose() return player:GetAttribute("NoCooldown") == true end -- panneau d'essai : ni délai ni mana
-- rend le point visé, et le mort visé s'il y en a un
local function aimPoint()
	local cam = workspace.CurrentCamera
	local p = UIS:GetMouseLocation()
	local ray = cam:ViewportPointToRay(p.X, p.Y)
	aimParams.FilterDescendantsInstances = { me.char, workspace:FindFirstChild("SpellFX") }
	-- on part de la hauteur du personnage pour ne jamais viser derrière lui
	local skip = math.max(0, (me.root.Position - ray.Origin):Dot(ray.Direction))
	local o = ray.Origin + ray.Direction * skip
	local r = workspace:Raycast(o, ray.Direction * 400, aimParams)
	local spot, prey = Coupe.aim(o, ray.Direction, if r then r.Distance else 200)
	if prey then return spot, prey end
	return r and r.Position or o + ray.Direction * 400
end

local function setSpeed()
	if not me then return end
	local now, w = os.clock(), Cfg.Walk
	me.base = if me.down then Cfg.Down.crawl elseif me.agony or me.clash or me.lift or now < (me.rising or 0) then 0 elseif me.channel or now < me.stun then w.stun elseif now < me.parrying or me.shield then w.parry elseif now < me.busy then w.attack elseif me.sprint and not me.book then w.sprint else w.base
end

-- attaque, sort, parade ou esquive : stance de combat pendant quelques secondes, puis retour au repos
local function enterCombat()
	if me then me.combat = os.clock() + Cfg.CombatTime end
end

local attack, launch
local function fireShot(idx, n)
	local wand = me.char:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	local origin = tip and tip.WorldPosition or me.root.CFrame * Vector3.new(0.8, 0.7, -4)
	local goal, prey = aimPoint()
	local d = goal - origin
	local look = me.root.CFrame.LookVector
	if d.Magnitude < 1 or d.Unit:Dot(look) < 0.15 then d, prey = look, nil end
	d = d.Unit
	shotN += 1
	local tone, dark = Folie.shade(me.char, Cfg.M1[idx].color)
	Spell.impact(origin, d, "Muzzle", tone, dark)
	Spell.shot(player.UserId .. ":" .. shotN, idx, origin, d, nil, me.char, true, false, n)
	if not Cfg.M1[idx].kill then prey = nil end
	Combat:FireServer("Fire", origin, d, shotN, prey, prey and goal)
end

-- pendant un clash, le clic pousse au lieu d'attaquer
local function pushClash()
	if Duel.press() then Combat:FireServer("Push") end
end
function attack()
	local now = os.clock()
	if me and me.clash then return pushClash() end
	if not me or not me.armed or me.book or me.move or now < me.ready or now < me.stun or me.hum.Health <= 0 then return end
	if now < me.daze then
		me.queued = me.daze - now < 0.2 -- encore sonné : un clic tout à la fin est gardé
		return
	end
	if now < me.parrying then
		me.queued = me.parrying - now < 0.3
		return
	end
	if now < me.busy then
		me.queued = me.busy - now < 0.3 -- un clic un peu en avance enchaîne quand même
		return
	end
	if not loose() and (me.char:GetAttribute("Mana") or 0) < Cfg.Mana.m1 then return end
	me.combo = if now - me.last > Cfg.ComboReset then 1 else me.combo % 4 + 1
	Combat:FireServer("Attack")
	launch(me.combo, "M1_" .. me.combo, now)
end
-- Protego : le bouclier tient tant que la touche est tenue. C'est le serveur qui le baisse
local function unshield()
	local s = me
	if not s or not s.shield then return end
	s.shield, s.held = nil, nil
	if s.busy == math.huge then s.busy = os.clock() + 0.15 end
	s.face = os.clock() + 0.3
	s.tr.CastProtego:Stop(0.12)
	s.tr.ProtegoHold:Stop(0.16)
	enterCombat()
	setSpeed()
	task.delay(0.17, function() if me == s then setSpeed() end end)
end
local function shield(slot, now)
	local s, mark = me, {}
	s.shield, s.held, s.busy, s.queued, s.last = mark, slot, math.huge, false, s.last + 1e-4
	enterCombat()
	if s.cur then s.cur:Stop(0.06) end
	if s.react then s.react:Stop(0.05) end
	s.cur = s.tr.ProtegoHold
	s.tr.CastProtego:Play(0.04)
	setSpeed()
	Combat:FireServer("Cast", "Protego")
	task.delay(0.34, function()
		if me == s and s.shield == mark then s.tr.ProtegoHold:Play(0.05) end
	end)
	task.delay(0.6, function() -- le serveur a refusé
		if me == s and s.shield == mark and not s.char:GetAttribute("Shield") then unshield() end
	end)
end
-- sort du grimoire : comme une attaque, avec son coût et son délai. slot : la touche, 1 à 4 ; Ctrl change de page
local function cast(slot, name)
	local now = os.clock()
	name = name or Barre.list[slot + (if Barre.second() then Barre.ROW else 0)]
	local m = name and Cfg.Spells[name]
	-- riposte : juste après une parade réussie, R coupe la fin du geste et part vite
	local quick = m and m.quick and me and now < (me.riposte or 0) and not me.clash
	if quick and now < me.parrying then
		me.parrying = 0
		if me.parry then me.parry:Stop(0.05) end
	end
	if not m or not me or not me.armed or me.book or me.move or now < me.ready or now < me.stun or now < me.daze or now < me.parrying or now < me.busy or me.hum.Health <= 0 then return end
	if not loose() then
		if now < (me.cool[name] or 0) or (me.char:GetAttribute("Mana") or 0) < m.mana then return end
		me.cool[name] = now + m.cooldown
	else
		me.cool[name] = nil
	end
	if m.shield then return shield(slot, now) end
	if m.light then
		Combat:FireServer("Cast", name)
		if not me.char:GetAttribute("Lumos") then
			me.busy, me.last, me.queued = now + m.len, me.last + 1e-4, false
			me.tr.CastLumos:Play(0.08)
		end
		return
	end
	me.held = if m.hold then slot else nil
	Combat:FireServer("Cast", name)
	launch(name, m.anim, now, if quick then m.quick else 1)
	if m.kill then Spell.charge(me.char, m.cast, m.color) end
	if m.punish then
		Spell.charge(me.char, m.cast / (if quick then m.quick else 1))
		me.riposte = nil
	end
end
-- la touche est relâchée : Crucio s'arrête
local function letGo(slot)
	if me and me.held == slot then
		me.held = nil
		Combat:FireServer("Release")
	end
end
-- le lien est posé : le bras reste tendu vers la victime jusqu'à la fin
local function channel(victim)
	me.channel, me.last, me.busy, me.queued = victim, me.last + 1e-4, math.huge, false
	enterCombat()
	me.tr.CrucioHold:Play(0.05)
	Spell.feel("cast")
	setSpeed()
end
local function unchannel()
	if not me or not me.channel then return end
	me.channel, me.held = nil, nil
	if me.busy == math.huge then me.busy = os.clock() + 0.2 end
	me.face = os.clock() + 0.5
	me.tr.CrucioHold:Stop(0.1)
	if me.cur then me.cur:Stop(0.05) end
	Spell.feel(if me.agony then "pain" else nil)
	enterCombat()
	setSpeed()
	local owner = me
	task.delay(0.22, function() if me == owner then setSpeed() end end)
end

function launch(idx, clip, now, pace)
	local m = Cfg.M1[idx]
	pace = pace or 1
	local len = m.len / pace
	me.casting, me.last, me.busy, me.queued = idx, now, now + len, false
	me.face = now + len + 0.45 -- continue de viser un instant : le corps ne pivote pas entre deux sorts
	enterCombat()
	if me.cur then me.cur:Stop(0.08) end
	if me.react then me.react:Stop(0.05) end
	me.cur = me.tr[clip]
	me.cur:Play(0.05, 1, pace) -- fondu court : le coup doit claquer
	setSpeed()
	local owner, token = me, now
	for n, at in m.casts or { m.cast } do
		task.delay(at / pace, function()
			if me == owner and me.last == token and os.clock() >= me.stun then fireShot(idx, n) end
		end)
	end
	task.delay(len, function()
		if me ~= owner or me.last ~= token then return end
		setSpeed()
		if me.queued then attack() end
	end)
end

-- parade : un appui = un geste. Elle chasse le sort sur le côté, une fois à droite, une fois à gauche
local function parry()
	local now = os.clock()
	if not me or not me.armed or me.book or me.move or now < me.ready or now < me.stun or now < me.parryReady or me.hum.Health <= 0 then return end
	if now < me.busy then
		local m = Cfg.M1[me.casting]
		if now < me.last + (if m.casts then m.casts[#m.casts] else m.cast) + 0.05 then return end -- le sort part d'abord, puis la parade coupe la fin du geste
		me.last += 1e-4
		me.busy = 0
		if me.cur then me.cur:Stop(0.08) end
	end
	local G = Cfg.Guard
	me.parryReady, me.parrying, me.face, me.queued = now + G.cooldown, now + G.gesture, now + G.gesture + 0.2, false
	me.side = -me.side
	enterCombat()
	if me.react then me.react:Stop(0.05) end
	if me.parry then me.parry:Stop(0) end
	me.parry = me.tr[if me.side == 1 then "Parry" else "Parry2"]
	me.parry:Play(0.04)
	Combat:FireServer("Parry", me.side)
	setSpeed()
	local owner, until_ = me, me.parrying
	task.delay(G.gesture, function()
		if me ~= owner or me.parrying ~= until_ then return end
		setSpeed()
		if me.queued then attack() end
	end)
end

ctx:WaitForChild("Attack").Pressed:Connect(function() attack() end)
ctx:WaitForChild("Block").Pressed:Connect(function() parry() end)
for i = 1, Barre.ROW do
	local key = ctx:WaitForChild("Spell" .. i)
	key.Pressed:Connect(function() cast(i) end)
	key.Released:Connect(function() letGo(i) end)
end
if Cfg.Later.Critical then ctx:WaitForChild("Critical").Pressed:Connect(function()
	if not UIS:GetFocusedTextBox() then cast(nil, "Critical") end
end) end
UIS.WindowFocusReleased:Connect(function()
	if me and me.held then letGo(me.held) end
end)
local function setSprint(on)
	if me then
		me.sprint = on
		setSpeed()
	end
end
-- W deux fois de suite pour sprinter, tant qu'on garde W enfoncé (manette : L3)
local lastW = -math.huge
UIS.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.W or UIS:GetFocusedTextBox() or not ctx.Enabled then return end
	if os.clock() - lastW < Cfg.Parkour.DoubleTap then setSprint(true) end
	lastW = os.clock()
end)
UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.W then setSprint(false) end
end)
UIS.WindowFocusReleased:Connect(function() setSprint(false) end)
ctx:WaitForChild("Sprint").Pressed:Connect(function() setSprint(not (me and me.sprint)) end)
-- Shift sert à glisser : le verrouillage de souris de Roblox passe sur Alt gauche
task.spawn(function()
	local at = game:GetService("StarterPlayer")
	for _, name in { "PlayerModule", "InputContexts", "CameraContext", "MouseLockSwitchAction", "KeyboardPrimaryBinding" } do
		at = at and at:WaitForChild(name, 10)
	end
	if at and at:IsA("InputBinding") and at.KeyCode == Enum.KeyCode.LeftShift then at.KeyCode = Enum.KeyCode.LeftAlt end
end)

-- Z : sortir ou ranger la baguette
local function equip(on)
	local now = os.clock()
	if not me or me.armed == on or me.book or me.char:GetAttribute("Disarmed") or me.move or now < me.ready or now < me.busy or now < me.stun or now < me.parrying or me.hum.Health <= 0 then return end
	me.armed = on
	me.ready = now + (if on then 0.5 else 0.7)
	me.combat = 0
	Combat:FireServer("Equip", on)
	me.tr[if on then "Draw" else "Sheathe"]:Play(0.08)
	local s = me -- chez soi, l'échange hanche / main est exactement calé sur le geste
	task.delay(if on then Cfg.DrawAt else Cfg.SheatheAt, function()
		local w, hip = s.char:FindFirstChild("Wand"), s.char:FindFirstChild("WandHip")
		if w and hip and s.armed == on then w.Transparency, hip.Transparency = on and 0 or 1, on and 1 or 0 end
	end)
end
ctx:WaitForChild("Wand").Pressed:Connect(function()
	if me then equip(not me.armed) end
end)

-- T : relever la capuche et mettre le masque, ou l'inverse. Le geste part quand l'attribut Cape change (aussi depuis le panneau d'essai)
ctx:WaitForChild("Hood").Pressed:Connect(function()
	local s, now = me, os.clock()
	local cape = s and s.char:GetAttribute("Cape")
	if not cape or UIS:GetFocusedTextBox() or s.book or s.move or s.clash or s.char:GetAttribute("Disarmed") or now < s.ready or now < s.busy or now < s.stun or now < s.parrying or now < (s.hoodAt or 0) or s.hum.Health <= 0 or s.hum.Sit then return end
	s.hoodAt = now + 1.7
	Combat:FireServer("Hood", cape == "Open")
	s.char:SetAttribute("Cape", if cape == "Open" then "Closed" else "Open")
end)

-- H : prendre le grimoire à la ceinture et l'ouvrir ; M : la carte dans la poche. La même touche referme et range
local THINGS = {
	Book = { "BookOpen", "BookRead", "BookClose", ui = Grimoire, t = Cfg.Book },
	Map = { "MapOpen", "MapRead", "MapClose", ui = Carte, t = Cfg.Map },
}
local function closeBook(cut) -- cut : lâché tout de suite (coup reçu, esquive, saut de mur...)
	local s = me
	if not s or not s.book or (s.book ~= "read" and not cut) then return end
	if s.thing == "Phone" then return Telephone.leave(true) end
	if s.thing == "Bench" then return Banc.leave() end
	local thing = THINGS[s.thing]
	thing.ui.close()
	if thing.ui.leave then thing.ui.leave() end
	local mark = {}
	s.bookMark = mark
	for i = 1, 3 do
		if s.tr[thing[i]].IsPlaying then s.tr[thing[i]]:Stop(0.05) end
	end
	s.book = nil
	if not cut then
		s.book = "close"
		s.tr[thing[3]]:Play(0.05)
		task.delay(thing.t.close, function()
			if s.bookMark == mark then s.book = nil end
		end)
	end
	setSpeed()
end
local function openBook(kind)
	local s, now = me, os.clock()
	if not s or s.move or now < s.ready or now < s.busy or now < s.stun or now < s.parrying or s.hum.Health <= 0 or s.hum.Sit or player:GetAttribute("Reading") or player:GetAttribute("Choosing") or player.PlayerGui:FindFirstChild("LookMenu") and player.PlayerGui.LookMenu.Enabled then return end
	if kind == "Map" and s.char:GetAttribute("Disarmed") then return end -- il faut sa baguette pour la réveiller
	local mark, thing = {}, THINGS[kind]
	s.book, s.bookMark, s.combat, s.thing = "open", mark, 0, kind
	setSpeed()
	s.tr[thing[1]]:Play(0.05)
	if thing.ui.look then thing.ui.look(s.char) end
	task.delay(thing.t.open, function()
		if s.bookMark ~= mark or me ~= s then return end
		s.book = "read"
		s.tr[thing[2]]:Play(0.1)
		thing.ui.open()
	end)
end
for kind in THINGS do
	ctx:WaitForChild(kind).Pressed:Connect(function()
		if UIS:GetFocusedTextBox() then return end
		if me and me.book then
			if me.thing == kind then closeBook() end
		else
			openBook(kind)
		end
	end)
end

Parkour.bind(ctx, function() return me end)
Telephone.start(function() return me end)
Banc.start(function() return me end)
Groupe.start(ctx)
Panneau.start(ctx)

local function onChar(char)
	local hum = char:WaitForChild("Humanoid")
	local root = char:WaitForChild("HumanoidRootPart")
	local animator = hum:WaitForChild("Animator")
	local s = { char = char, hum = hum, root = root, tr = {}, combo = 0, casting = 1, cool = {}, last = 0, busy = 0, stun = 0, daze = 0, face = 0, ready = 0, armed = false, base = Cfg.Walk.base, parrying = 0, parryReady = 0, side = -1, combat = 0, enterCombat = enterCombat }
	for k, a in anims do
		s.tr[k] = animator:LoadAnimation(a)
	end
	hum.WalkSpeed = Cfg.Walk.base
	Grimoire.close()
	Carte.close()
	me = s
	Parkour.spawn(s)
	char:GetAttributeChangedSignal("Disarmed"):Connect(function()
		s.armed = not char:GetAttribute("Disarmed")
	end)
	s.cape = char:GetAttribute("Cape")
	char:GetAttributeChangedSignal("Cape"):Connect(function()
		local cape = char:GetAttribute("Cape")
		if me == s and s.cape and cape and cape ~= s.cape and not s.move and not s.book and hum.Health > 0 then
			s.combat, s.ready = 0, os.clock() + (if cape == "Closed" then 1.75 else 1.65)
			s.tr[if cape == "Closed" then "HoodUp" else "HoodDown"]:Play(0.1)
		end
		s.cape = cape
	end)
	char:GetAttributeChangedSignal("Shield"):Connect(function()
		if me == s and not char:GetAttribute("Shield") then unshield() end
	end)
	-- victime de Crucio : plus aucun contrôle tant que ça dure
	char:GetAttributeChangedSignal("Agony"):Connect(function()
		local on = char:GetAttribute("Agony") == true
		s.agony = on or nil
		if s.down then
			s.tr.Agony:Stop(0.1)
			return Spell.feel(nil)
		end
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, not on)
		if on then
			s.stun, s.busy, s.queued = math.huge, 0, false
			if s.react then s.react:Stop(0.05) end
			s.tr.Agony:Play(0.05)
			Spell.feel("pain")
		else
			s.stun, s.daze = os.clock() + 0.15, os.clock() + 0.45
			s.tr.Agony:Stop(0.1)
			Spell.feel(nil)
			task.delay(0.17, function() if me == s then setSpeed() end end)
		end
		setSpeed()
	end)
	Duel.stop()
	Spell.feel(nil)
	-- à terre : il ne peut que ramper. Relevé, il reprend ses commandes à la fin du geste
	char:GetAttributeChangedSignal("Down"):Connect(function()
		local D, now = Cfg.Down, os.clock()
		if char:GetAttribute("Down") then
			s.down, s.rising = true, nil
			unshield()
			s.stun, s.busy, s.parrying, s.queued, s.sprint, s.face, s.held, s.channel = math.huge, 0, 0, false, false, 0, nil, nil
			s.last += 1e-4
			s.combat = 0
			for _, t in { s.cur or false, s.react or false, s.parry or false, s.tr.Agony } do if t then t:Stop(0.1) end end
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			Spell.feel(nil)
			shake = 1.6
		elseif s.down then
			s.down, s.rising = nil, now + D.rise
			s.stun, s.daze = now + D.rise, now + D.rise
			task.delay(D.rise + 0.02, function()
				if s.down then return end
				hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				if me == s then setSpeed() end
			end)
		end
		if me == s then setSpeed() end
	end)
	char:GetAttributeChangedSignal("Lifting"):Connect(function()
		if char:GetAttribute("Lifting") then return end
		s.lift = nil
		if s.busy == math.huge then s.busy = os.clock() + 0.1 end
		if me == s then
			setSpeed()
			task.delay(0.12, function() if me == s then setSpeed() end end)
		end
	end)
	char:GetAttributeChangedSignal("Stun"):Connect(function()
		if s.down then return end
		local kind = char:GetAttribute("StunKind")
		local S = Cfg.Stun[kind] or Cfg.Stun.Hit
		local t = S.freeze
		s.stun, s.daze = os.clock() + t, math.max(s.daze, os.clock() + S.daze)
		s.parrying, s.busy, s.queued = 0, 0, false
		s.last += 1e-4 -- le sort en préparation est annulé
		enterCombat()
		if not s.move and os.clock() - (s.flung or 0) > 0.6 then -- celui qui a dévié garde son geste
			s.flip = not s.flip
			if s.react then s.react:Stop(0.05) end
			s.react = s.tr[if kind ~= "Hit" then "Parried" elseif s.flip then "Hit" else "Hit2"]
			s.react:Play(0.04)
		end
		local mark = s.daze
		task.delay(s.daze - os.clock() + 0.01, function()
			if me == s and s.daze == mark and s.queued then attack() end
		end)
		if s.parry then s.parry:Stop(0.1) end
		if s.cur then s.cur:Stop(0.1) end
		setSpeed()
		task.delay(t + 0.02, function()
			if me == s then setSpeed() end
		end)
	end)
end
-- le plus proche à terre, à portée de main
local function fallen()
	local best, far = nil, Cfg.Down.reach
	for _, c in game:GetService("CollectionService"):GetTagged("Fighter") do
		local r = c ~= me.char and c:GetAttribute("Down") and c:FindFirstChild("HumanoidRootPart")
		local gap = r and (r.Position - me.root.Position).Magnitude
		if gap and gap < far then best, far = c, gap end
	end
	return best
end
local function canLift(s)
	local now = os.clock()
	if s ~= me or s.down or s.lift or s.move or s.book or s.clash or now < s.ready or now < s.busy or now < s.stun or now < s.parrying or s.hum.Health <= 0 or s.hum.Sit then return nil end
	return fallen()
end
-- B, à côté de quelqu'un à terre : on l'aide à se relever
function Parkour.lift(s)
	local who = canLift(s)
	if not who then return false end
	s.lift, s.busy, s.queued, s.combat = who, math.huge, false, 0
	s.last += 1e-4
	setSpeed()
	Combat:FireServer("Lift", who)
	task.delay(0.6, function() -- le serveur a refusé
		if s.lift == who and not s.char:GetAttribute("Lifting") then
			s.lift, s.busy = nil, 0
			if me == s then setSpeed() end
		end
	end)
	return true
end

player.CharacterAdded:Connect(onChar)
if player.Character then task.spawn(onChar, player.Character) end

-- fin d'un clash, gagné, perdu ou dévié : il retrouve ses commandes
local function endClash()
	local s, now = me, os.clock()
	s.clash, s.channel = nil, nil
	s.char:SetAttribute("PullLocal", nil)
	if s.stun == math.huge then s.stun = now end
	if s.busy == math.huge then s.busy = now + 0.15 end
	s.face, s.still = 0, now + 0.6 -- il reste face à l'autre le temps de reprendre ses esprits
	if s.down then s.stun = math.huge else s.hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
	if s.grapple then s.grapple:Stop(0.12) end
	Duel.stop()
	enterCombat()
	setSpeed()
	task.delay(0.2, function() if me == s then setSpeed() end end)
end
Duel.flick(function(side)
	if me and me.clash then Combat:FireServer("Fling", side) end
end, function(x)
	if me and me.clash then Combat:FireServer("Pull", x) end
end)
FX.OnClientEvent:Connect(function(what, a, b, c, d, e, f, g, h)
	if what == "ClashFling" then
		Spell.snap(a, c)
		if me and me.clash == a then
			endClash()
			shake = 2
			if b == me.char then
				me.flung = os.clock()
				me.tr.ClashFling:Play(0.03)
			end
		end
	elseif what == "Clash" then
		Spell.clash(a, b, c, d, e)
		if me and (b == me.char or c == me.char) then
			local s = me
			unshield()
			s.clash, s.foe, s.held, s.queued, s.last = a, if b == s.char then c else b, nil, false, s.last + 1e-4
			s.channel = nil
			s.stun, s.busy = math.huge, math.huge -- plus rien d'autre à faire que pousser
			s.hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			if s.cur then s.cur:Stop(0.08) end
			if s.react then s.react:Stop(0.05) end
			s.grapple = s.tr[(if b == s.char then f else g) or "Clash"]
			s.grapple:Play(0.08)
			enterCombat()
			setSpeed()
			Duel.start(b == s.char, d, e)
		end
	elseif what == "ClashPush" then
		Spell.push(a, b, true)
		if me and me.clash == a then
			Duel.move(b)
			shake = math.max(shake, 0.4)
		end
	elseif what == "ClashEnd" then
		Spell.unclash(a, b, c)
		if me and me.clash == a then
			endClash()
			shake = 1.4
		end
	elseif what == "Charge" then
		if not (me and a == me.char) then Spell.charge(a, b, c) end
	elseif what == "Shot" then
		if not (me and e == me.char) then
			Spell.shot(a, b, c, d, nil, e, false, false, f)
		end
	elseif what == "End" then
		Spell.stop(a, b, c, d, e, f, g)
		if (d == "Heavy" or d == "Cleave") and me then shake = math.max(shake, 1.6 * math.clamp(1 - (b - me.root.Position).Magnitude / 60, 0, 1)) end
	elseif what == "ShieldHit" then
		Spell.shieldHit(a, b, c)
		if me and a == me.char then shake = math.max(shake, if c then 1.3 else 0.5) end
	elseif what == "Hold" then
		Spell.hold(a, b)
		if me and a == me.char then channel(b) end
	elseif what == "HoldEnd" then
		Spell.unhold(a)
		if me and a == me.char then unchannel() end
	elseif what == "Deflect" then
		local mine = me and e == me.char
		Spell.impact(b, c, "Parry")
		Spell.shot(a, f, b, c, d, e, mine, true, h)
		-- chez celui dont le sort est paré, la baguette crache des étincelles
		local tip = g and g:FindFirstChild("Wand") and g.Wand:FindFirstChild("Tip")
		if tip then Spell.impact(tip.WorldPosition, tip.WorldCFrame.LookVector, "Backfire") end
		if me and g == me.char then shake = 0.35 end
		if mine then
			-- le choc fige le geste un instant, puis il repart
			local p, now = me.parry, os.clock()
			me.parryReady = math.min(me.parryReady, now + Cfg.Guard.reward)
			me.riposte = now + Cfg.Riposte
			if p and p.IsPlaying then
				p.TimePosition = math.max(p.TimePosition, 0.1)
				p:AdjustSpeed(0.1)
				task.delay(0.08, function() p:AdjustSpeed(1) end)
			end
			shake = 0.55
		end
	elseif what == "Disarm" then
		Spell.disarm(a, b, c)
		if me and a == me.char then shake = 1.2 end
	elseif what == "Knock" and me then
		me.root.AssemblyLinearVelocity = a
		shake = 0.8
	end
end)

RunService.PreSimulation:Connect(function(dt)
	if not me or not me.root.Parent then return end
	Parkour.step(me, dt)
	if me.book and (me.move or os.clock() < me.stun or me.hum.Health <= 0) then closeBook(true) end
	local attacking = os.clock() < me.busy

	-- idle et marche
	local tr, hum = me.tr, me.hum
	local ground = not me.move and hum.FloorMaterial ~= Enum.Material.Air and hum.Health > 0 and not hum.Sit
	local vel = me.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local walking = ground and vel.Magnitude > 0.8 and hum.MoveDirection.Magnitude > 0.05
	local fight = me.armed and os.clock() < me.combat
	local pose = if not ground then nil elseif fight then "Combat" elseif me.armed then "Idle" else "IdleFree"
	if pose ~= me.pose and not me.move then
		local slow = me.pose == "Combat" and pose ~= nil -- on baisse la baguette tranquillement
		if me.pose then tr[me.pose]:Stop(slow and 0.4 or 0.18) end
		if pose then tr[pose]:Play(slow and 0.4 or 0.2) end
		me.pose = pose
	end
	local fast = me.sprint and not me.book and not attacking and os.clock() >= me.parrying and vel.Magnitude > 13
	local gait = if not walking then nil
		elseif fast then (me.armed and "Sprint" or "SprintFree")
		elseif fight then "CombatWalk"
		else (me.armed and "Walk" or "WalkFree")
	if gait ~= me.gait then
		local from, to = me.gait and tr[me.gait], gait and tr[gait]
		me.gait = gait
		if from then from:Stop(0.2) end
		if to then
			to:Play(0.16)
			-- le même pied continue quand on change d'allure
			if from then to.TimePosition = from.TimePosition / math.max(from.Length, 0.01) * to.Length end
		end
		me.rate = nil
	end
	if gait then
		local v = vel.Magnitude
		local rate = if fast then math.clamp(v / Cfg.Walk.sprint, 0.7, 1.15) else math.clamp(1.28 * (v / 10) ^ 0.65, 0.5, 1.7)
		if not me.rate or math.abs(rate - me.rate) > 0.05 then
			me.rate = rate
			tr[gait]:AdjustSpeed(rate)
		end
	end

	-- le corps se tourne vers la visée pour attaquer et pour parer
	local parrying = os.clock() < me.parrying
	-- souris verrouillée (shift lock) : Roblox tourne déjà le personnage avec la caméra. On n'y touche jamais, sinon il se « déverrouille » un instant
	local locked = UIS.MouseBehavior == Enum.MouseBehavior.LockCenter
	if locked then me.easing = 0 end
	local active = not locked and not me.move and (attacking or parrying or (os.clock() < me.face and not me.sprint))
	-- la visée finie, il se retourne vers sa course en douceur : sans ça, le corps et les jambes claquent d'un coup
	if active then me.easing = os.clock() + 0.4 end
	local easing = not active and not me.move and os.clock() < (me.easing or 0) and me.hum.MoveDirection.Magnitude > 0.05 and me.hum.Health > 0
	if easing then
		local look, want = me.root.CFrame.LookVector * Vector3.new(1, 0, 1), me.hum.MoveDirection.Unit
		local angle = math.atan2(look:Cross(want).Y, look:Dot(want))
		if math.abs(angle) < 0.06 then
			me.easing, easing = 0, false
		else
			me.root.CFrame *= CFrame.Angles(0, math.clamp(angle * (1 - math.exp(-11 * dt)), -9 * dt, 9 * dt), 0)
		end
	end
	-- clash : les deux se font face et ne tournent plus, même avec la souris verrouillée
	local foe = if me.lift then me.lift:FindFirstChild("HumanoidRootPart") else (me.clash or os.clock() < (me.still or 0) and not me.move and not me.down) and me.foe and me.foe:FindFirstChild("HumanoidRootPart")
	if foe then active, easing = false, false end
	local free = not foe and not active and not easing and (not me.move or me.move == "SlideJump")
	if free ~= me.free then
		me.free = free
		me.hum.AutoRotate = free
	end
	if foe then
		local d = (foe.Position - me.root.Position) * Vector3.new(1, 0, 1)
		if d.Magnitude > 0.5 then
			me.root.CFrame = me.root.CFrame:Lerp(CFrame.lookAlong(me.root.Position, d.Unit), 1 - math.exp(-22 * dt))
			me.root.AssemblyAngularVelocity = Vector3.zero
		end
	end
	if active and me.hum.Health > 0 then
		local pos = me.root.Position
		local prey = me.channel and me.channel:FindFirstChild("HumanoidRootPart")
		local d = ((if prey then prey.Position else aimPoint()) - pos) * Vector3.new(1, 0, 1)
		if d.Magnitude > 1 then
			me.root.CFrame = me.root.CFrame:Lerp(CFrame.lookAlong(pos, d.Unit), 1 - math.exp((if parrying then -26 else -14) * dt))
		end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	Spell.step(dt)
	Folie.step(dt)
	Cape.step(dt)
	if me and me.agony then shake = math.max(shake, 0.5) end
	if me and me.clash then
		shake = math.max(shake, 0.28)
		local x = Duel.step(dt, me.root)
		me.char:SetAttribute("PullLocal", x)
		shake = math.max(shake, 0.9 * math.abs(x) ^ 3)
	end
	if shake > 0.01 then
		shake *= math.exp(-14 * dt)
		local r = shake * 0.02
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * r, (math.random() - 0.5) * r, 0)
	end
end)

require(WZ:WaitForChild("Hud")).start(function() return me end, canLift)
