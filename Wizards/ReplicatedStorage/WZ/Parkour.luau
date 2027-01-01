-- Parkour repris de Kagura : glissade, saut glissé, course sur les murs, escalade, saut de mur, rétablissement, obstacles.
-- Une seule action à la fois : me.move = nil | "Slide" | "SlideJump" | "Vault" | "Mantle" | "Climb" | "WallRun" | "Dodge" | "Roll" | "Smoke" | "Broom"
-- Le combat regarde me.move : pas de sort ni de garde pendant une action, tout reprend dès qu'elle finit.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Decor = require(WZ:WaitForChild("Decor"))
local Corps = require(WZ:WaitForChild("Corps"))
local Son = require(WZ:WaitForChild("Son"))
local Combat = WZ:WaitForChild("Combat")
local P = Cfg.Parkour
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local State = Enum.HumanoidStateType

local M = {}
local me -- le personnage actuel
local token = 0 -- change à chaque action : une ancienne action qui voit un autre numéro s'arrête
local jumpAsked = false
local jumpAction -- Espace (ou le bouton de saut) : le garder enfoncé accroche au mur
local nextSlideAt, nextClimbAt, nextWallAt, nextVaultAt = 0, 0, 0, 0
local lastWall = Vector3.zero
local lateJump, lateJumpUntil = nil, 0 -- on peut encore sauter juste après la fin du mur
local pushingSince, mantledAt = nil, -math.huge
local carry = 0 -- élan gagné par le parkour ; il redescend en douceur
local side = 1

local function alive(s) return s == me and s.hum.Health > 0 and s.root.Parent ~= nil end
-- la direction que le joueur demande avec ses touches, même quand un geste impose la sienne
local moveAction
task.spawn(function()
	local at = game:GetService("StarterPlayer")
	for _, name in { "PlayerModule", "InputContexts", "CharacterContext", "MoveAction" } do
		at = at and at:WaitForChild(name, 10)
	end
	moveAction = at
end)
local function wish() -- x : droite, y : avant ; puis la direction au sol, selon la caméra
	local v = moveAction and moveAction:GetState() or Vector2.zero
	if v.Magnitude < 0.1 then return nil, Vector2.zero end
	local look = Decor.Flat(workspace.CurrentCamera.CFrame.LookVector) or Vector3.zAxis
	return Decor.Flat(look * v.Y + look:Cross(UP) * v.X), v
end
local function move0(s) return s.hum.MoveDirection end
local function held() return jumpAction ~= nil and jumpAction:GetState() == true end
local function flatSpeed(s) return (s.root.AssemblyLinearVelocity * FLAT).Magnitude end
local function sprinting(s) return s.sprint and s.hum.MoveDirection.Magnitude > 0.05 end
local function free(s)
	local now = os.clock()
	return alive(s) and not s.move and not s.char:GetAttribute("Sit") and now >= s.parrying and now >= s.busy and now >= s.stun
end

---------------------------------------------------------------- entrer, jouer, sortir
local function play(s, name, rate)
	if s.moveTrack then s.moveTrack:Stop(0) end
	s.moveTrack = s.tr[name]
	s.moveTrack:Play(0, 1, rate or 1) -- le fondu est fait par Corps, avec l'élan
end
local function stop(s)
	if s.moveTrack then s.moveTrack:Stop(0) end
	s.moveTrack = nil
end
local function enter(s, name)
	token += 1
	s.move, s.push = name, nil
	jumpAsked = false
	return token
end
local function leave(s, mine)
	if token ~= mine or not s.move then return end
	s.move, s.push = nil, nil
	s.free = nil
	if s.pacing then -- la course reprend à partir de la vitesse actuelle, sans à-coup
		s.pacing = math.min(s.pacing, math.max(flatSpeed(s), 8))
		s.hum.WalkSpeed = s.pacing
	end
	s.hum.AutoRotate = true
end
function M.cancel(s)
	if not s.move then return end
	token += 1
	stop(s)
	s.move, s.push, s.free = nil, nil, nil
	s.hum.AutoRotate = true
end

---------------------------------------------------------------- pousser le corps
local function turnToward(from, to, limit)
	local angle = math.atan2(from:Cross(to).Y, from:Dot(to))
	return CFrame.Angles(0, math.clamp(angle, -limit, limit), 0):VectorToWorldSpace(from)
end
local function pusher(root)
	local a = Instance.new("Attachment")
	a.Parent = root
	local v = Instance.new("LinearVelocity")
	v.Attachment0, v.RelativeTo = a, Enum.ActuatorRelativeTo.World
	return v, a
end
-- poussée qui s'essouffle. turn : dirigeable, en degrés par seconde ; keep : part de la vitesse encore là à la fin
local function dash(s, direction, speed, duration, mine, turn, keep, blocked)
	blocked = blocked or Decor.Blocked
	local push, a = pusher(s.root)
	push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	push.MaxAxesForce = Vector3.new(1e5, 0, 1e5)
	push.VectorVelocity = direction * speed
	push.Parent = s.root
	local began, dt = os.clock(), 0
	while os.clock() - began < duration and alive(s) and token == mine do
		local wanted = s.hum.MoveDirection
		if turn and wanted.Magnitude > 0.1 then direction = turnToward(direction, wanted.Unit, math.rad(turn) * dt) end
		local left = 1 - (os.clock() - began) / duration
		push.VectorVelocity = if blocked(s.root, direction, 1.7) then Vector3.zero else direction * speed * (keep + (1 - keep) * left)
		dt = RunService.PreSimulation:Wait()
	end
	push:Destroy()
	a:Destroy()
end
-- déplace le personnage sur une courbe. Renvoie false si interrompu
-- soft : 0 = vitesse constante, 1 = part de zéro et finit à zéro
local function travel(s, control, goal, facing, duration, mine, soft)
	local root = s.root
	local start, began = root.Position, os.clock()
	while true do
		local dt = RunService.PreSimulation:Wait()
		if token ~= mine or not alive(s) then return false end
		local x = math.min((os.clock() - began + dt) / duration, 1)
		local u = x + (x * x * (3 - 2 * x) - x) * soft
		local pace = 1 + (6 * x * (1 - x) - 1) * soft
		root.CFrame = root.CFrame.Rotation:Lerp(CFrame.lookAt(Vector3.zero, facing), 1 - math.exp(-14 * dt)) + (start * (1 - u) ^ 2 + control * 2 * u * (1 - u) + goal * u ^ 2)
		root.AssemblyLinearVelocity = ((control - start) * (1 - u) + (goal - control) * u) * 2 * pace / duration
		root.AssemblyAngularVelocity = Vector3.zero
		if x >= 1 then return true end
	end
end
-- contre un mur : vitesse et orientation guidées en douceur
local function grip(s, stance)
	local root = s.root
	local push, a = pusher(root)
	push.MaxForce = 1e5
	push.VectorVelocity = root.AssemblyLinearVelocity
	push.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode, align.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
	align.MaxTorque, align.Responsiveness = 1e6, 45
	align.CFrame = root.CFrame.Rotation
	align.Parent = root
	s.hum.AutoRotate = false
	play(s, stance)
	local current = root.AssemblyLinearVelocity
	return function(velocity, facing, dt)
		current = current:Lerp(velocity, 1 - math.exp(-15 * dt))
		push.VectorVelocity = current
		align.CFrame = CFrame.lookAt(Vector3.zero, facing)
	end, function()
		push:Destroy()
		align:Destroy()
		a:Destroy()
		s.hum.AutoRotate = true
		if s.moveTrack == s.tr[stance] then stop(s) end
	end
end
-- fin d'un mouvement : on garde la vitesse, et un saut demandé pendant le mouvement part tout de suite
local function land(s, direction, speed, mine)
	carry = speed
	local jumping = jumpAsked
	jumpAsked = false
	s.root.AssemblyLinearVelocity = direction * speed + Vector3.new(0, if jumping then 46 else 0, 0)
	if jumping then
		stop(s)
		s.hum:ChangeState(State.Jumping)
	end
	leave(s, mine)
end

---------------------------------------------------------------- glissade
local function low(s) -- plafond bas : impossible de se relever
	return Decor.Blocked(s.root, UP, 2.4) or Decor.Blocked(s.root, UP * 0.9 + s.root.CFrame.LookVector * 0.4, 2.2)
end
-- on garde la vitesse de la course avec une petite poussée ; le sol freine, une pente relance, une montée arrête
local function slide()
	local s = me
	if not s or not free(s) or os.clock() < nextSlideAt or s.hum.FloorMaterial == Enum.Material.Air or flatSpeed(s) < 13 then return end
	local C = P.Slide
	local root = s.root
	local direction = Decor.Flat(root.AssemblyLinearVelocity) or Decor.Flat(root.CFrame.LookVector)
	local mine = enter(s, "Slide")
	play(s, "Slide")
	Son.Play("Slide", root)
	local speed = flatSpeed(s)
	local boost = math.max(0, math.min(speed + C.push, C.max) - speed)
	local push, a = pusher(root)
	push.ForceLimitMode, push.MaxAxesForce = Enum.ForceLimitMode.PerAxis, Vector3.new(1e5, 0, 1e5)
	push.VectorVelocity = direction * speed
	push.Parent = root
	-- le corps suit la glissade, pas la touche : on courbe la trajectoire, on ne pivote pas sur place
	local align = Instance.new("AlignOrientation")
	align.Mode, align.Attachment0, align.MaxTorque, align.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, a, 1e6, 60
	align.CFrame, align.Parent = CFrame.lookAlong(Vector3.zero, direction), root
	s.hum.AutoRotate = false
	local turning = 0
	local began, dust, dt, hit, frozen, idle = os.clock(), 0, 1 / 60, false, false, 0
	while token == mine and alive(s) do
		local time = os.clock() - began
		local under = low(s)
		if time > C.time + (if under then 2.5 else 0) or (speed < C.min and not under) then break end
		-- plus aucune touche de déplacement : il se relève (sauf sous un plafond bas)
		idle = if s.hum.MoveDirection.Magnitude > 0.05 then 0 else idle + dt
		if idle > 0.08 and time > 0.12 and not under then break end
		-- la poussée arrive en un dixième de seconde, puis le frottement gagne peu à peu
		local gain = math.min(boost, C.push / 0.1 * dt)
		boost -= gain
		speed += gain + (Decor.Slope(root, direction) * C.slope - C.friction * math.min(time / 0.3, 1)) * dt
		speed = math.min(speed, C.max + 8)
		if under then speed = math.max(speed, 15) end
		local wanted = s.hum.MoveDirection
		local angle = if wanted.Magnitude > 0.1 then math.atan2(direction:Cross(wanted).Y, direction:Dot(wanted)) else 0
		local most = math.rad(C.turn)
		turning += (math.clamp(angle * 3, -most, most) - turning) * (1 - math.exp(-5 * dt)) -- le virage s'installe peu à peu
		direction = CFrame.Angles(0, turning * dt, 0):VectorToWorldSpace(direction)
		align.CFrame = CFrame.lookAlong(Vector3.zero, direction)
		push.VectorVelocity = direction * speed
		if Decor.Low(root, direction, 1.9 + speed * dt * 1.4) then -- un mur arrête la glissade
			hit = true
			break
		end
		-- il reste couché tant qu'il glisse, puis se relève
		if not frozen and s.moveTrack and s.moveTrack.TimePosition > 0.42 then
			frozen = true
			s.moveTrack:AdjustSpeed(0)
		end
		if os.clock() > dust then
			dust = os.clock() + 1.6 / math.max(speed, 8)
			Son.Puff(root.Position + direction * 1.6 - UP * 2.8, -direction, 2)
		end
		dt = RunService.PreSimulation:Wait()
	end
	push:Destroy()
	align:Destroy()
	a:Destroy()
	nextSlideAt = os.clock() + C.cooldown
	if token ~= mine or not alive(s) then return end
	carry = if hit or idle > 0 then 0 else speed
	stop(s) -- il se relève tout de suite, même arrêté : le clip, lui, reste couché
	leave(s, mine)
end
-- saut pendant une glissade : il ramasse les jambes, pousse et part en grande enjambée
local function slideJump(s)
	local direction = Decor.Flat(s.root.AssemblyLinearVelocity) or s.root.CFrame.LookVector
	if low(s) then return end
	local mine = enter(s, "SlideJump")
	play(s, "SlideJump")
	Son.Play("Jump", s.root, 1.6)
	Son.Puff(s.root.Position - UP * 2.8, -direction, 7)
	local J = P.SlideJump
	local speed = math.min(flatSpeed(s) + J.push, J.max)
	carry = speed
	s.hum:ChangeState(State.Jumping)
	task.spawn(dash, s, direction, speed, 0.5, mine, 90, 0.86)
	RunService.PreSimulation:Wait()
	s.root.AssemblyLinearVelocity = direction * speed + UP * J.up
	task.wait(0.16)
	if token ~= mine or not alive(s) then return end
	leave(s, mine) -- le salto continue, mais on peut déjà courir sur un mur ou s'accrocher
end

---------------------------------------------------------------- murs
-- push : la poussée loin du mur + ce qui reste de l'élan
local function wallJump(s, push, mine, up)
	local J = P.WallJump
	local direction, speed = push.Unit, math.min(push.Magnitude, J.max)
	s.root.CFrame = CFrame.lookAt(s.root.Position, s.root.Position + direction)
	s.root.AssemblyLinearVelocity = direction * speed + UP * (up or J.up)
	Son.Puff(s.root.Position - UP * 2 - direction, -direction, 5)
	Corps.hop(s.char)
	nextClimbAt = os.clock() + 0.25
	carry = speed
	task.spawn(dash, s, direction, speed, 0.28, mine, nil, 0.92)
end
-- propulsion : il se ramasse contre le mur, pousse des bras et des jambes, et jaillit vers le haut
local function wallUp(s, into, mine)
	local root = s.root
	s.grip -= P.Climb.leap
	play(s, "WallUp")
	s.hum.AutoRotate = false
	root.CFrame = CFrame.lookAlong(root.Position, into)
	local push, a = pusher(root)
	push.MaxForce, push.VectorVelocity, push.Parent = 1e5, into * 1.5 - UP * 3, root
	local t = os.clock()
	while os.clock() - t < 0.1 and token == mine and alive(s) do RunService.PreSimulation:Wait() end
	push:Destroy()
	a:Destroy()
	nextClimbAt = os.clock() + 0.3
	if token ~= mine or not alive(s) then return end
	root.AssemblyLinearVelocity = UP * P.WallJump.above - into * 2.5
	root.AssemblyAngularVelocity = Vector3.zero
	Son.Puff(root.Position - UP * 2.6 + into, -into, 9)
	Son.Play("Jump", root, 1.15)
	carry = 0
end
-- saut depuis un mur, vers là où regarde la caméra. S'il regarde le mur : propulsion vers le haut
local function aimJump(s, normal, mine)
	local J, look = P.WallJump, workspace.CurrentCamera.CFrame.LookVector
	local flat = Decor.Flat(look) or -normal
	local out = flat:Dot(normal)
	if out < -0.5 or look.Y > 0.85 then return wallUp(s, -normal, mine) end
	-- la caméra peut longer le mur : on garde toujours assez d'écart pour ne pas le frotter
	local direction = Decor.Flat(flat - normal * out + normal * math.max(out, 0.4)) or normal
	lastWall, nextWallAt = normal, os.clock() + 0.6 -- il quitte vraiment ce mur, il ne se remet pas à courir dessus
	wallJump(s, direction * J.aim * (1 - 0.3 * math.max(look.Y, 0)), mine, J.up + 14 * math.clamp(look.Y, -0.5, 0.85))
end
-- saut depuis une course sur un mur : il part vers là où regarde la caméra. Plus elle regarde haut, plus il monte
local function lookJump(s, normal, along, speed, mine)
	local J, look = P.WallJump, workspace.CurrentCamera.CFrame.LookVector
	local flat = Decor.Flat(look) or along
	local out = flat:Dot(normal)
	-- même s'il regarde le mur, il s'en écarte assez pour ne pas le frotter
	local direction = Decor.Flat(flat - normal * out + normal * math.max(out, 0.35)) or normal
	-- à la troisième personne, la caméra regarde un peu vers le bas : c'est ça, « tout droit »
	local rise = math.clamp((look.Y + 0.12) / 0.72, -0.5, 1)
	local pace = math.max(J.aim, speed * J.keep + math.max(direction:Dot(along), 0) * speed * 0.2) * (1 - 0.6 * math.max(rise, 0) ^ 1.5)
	wallJump(s, direction * pace, mine, J.up + (if rise > 0 then J.sky * rise else 22 * rise))
end
local function mantle(s, goal, into)
	local mine = enter(s, "Mantle")
	local from = s.root.Position
	-- petit rebord : un geste rapide ; grand rebord : le temps de se hisser
	local duration = math.clamp(0.26 + 0.08 * (goal.Y - from.Y), 0.32, P.Mantle + 0.06)
	play(s, "Mantle", 0.42 / duration)
	Son.Play("Mantle", s.root)
	if travel(s, Vector3.new(from.X, goal.Y + 0.8, from.Z), goal, into, duration, mine, 0.55) then
		nextClimbAt, mantledAt = os.clock() + 0.12, os.clock()
		land(s, into, 8, mine)
		if s.hum.MoveDirection.Magnitude > 0.05 and s.moveTrack == s.tr.Mantle then stop(s) end
	end
end
local function vault(s, obstacle, direction)
	local speed = math.max(flatSpeed(s), Cfg.Walk.base)
	local mine = enter(s, "Vault")
	local from, goal = s.root.Position, obstacle.To
	local control = (from + goal) / 2
	control = Vector3.new(control.X, 2 * math.max(obstacle.Top + 1.65, goal.Y) - (from.Y + goal.Y) / 2, control.Z)
	-- un geste vif : la main touche à peine l'obstacle
	local duration = math.clamp(((goal - from) * FLAT).Magnitude / speed * 1.05, P.Vault.min, P.Vault.max)
	play(s, "Vault", 0.5 / duration) -- la main gauche est posée pendant la première demi-seconde du clip
	Son.Play("Vault", s.root)
	Son.Puff(from - UP * 2.6, -direction, 3)
	if travel(s, control, goal, direction, duration, mine, 0) then
		nextVaultAt = os.clock() + 0.08
		land(s, direction, math.max(((goal - from) * FLAT).Magnitude / duration, speed * 0.92), mine) -- il garde presque tout son élan
		task.delay(0.1, function() -- la réception se fond dans la course
			if s.moveTrack == s.tr.Vault then stop(s) end
		end)
	end
end
-- petite marche qui bloque : on monte dessus sans animation et sans perdre sa vitesse
local function stepUp(s, ledge, direction)
	nextVaultAt = os.clock() + 0.12
	local root, mine = s.root, token
	local began, from, done = os.clock(), root.Position.Y, 0
	local rise, speed = ledge.Top + 3.05 - from, s.hum.WalkSpeed
	repeat
		local dt = RunService.PreSimulation:Wait()
		if token ~= mine or not alive(s) then return end
		local u = math.min((os.clock() - began + dt) / 0.09, 1)
		root.CFrame += Vector3.new(0, rise * u - done, 0) + (if u > 0.6 then direction * speed * dt else Vector3.zero)
		done = rise * u
		root.AssemblyLinearVelocity = direction * speed * FLAT
	until u >= 1
end

-- Espace maintenu : il est accroché. W monte, S descend, A et D longent le mur, sans touche il reste en place.
-- Espace relâché puis réappuyé : saut dans la direction visée
local function climb(s, wall)
	local C = P.Climb
	local mine = enter(s, "Climb")
	local root = s.root
	local normal = Decor.Flat(wall.Normal)
	local set, finish = grip(s, "Climb")
	local clip = s.tr.Climb
	local began, dt = os.clock(), 1 / 60
	local ledge, over, leap, released = nil, false, false, nil
	local lost, out = 0, 0
	while token == mine and alive(s) do
		local now = os.clock()
		local time = now - began
		local hit = Decor.Front(root, -normal, 4.6)
		wall = hit or wall
		ledge = Decor.Ledge(root, wall)
		local _, keys = wish()
		local up = if math.abs(keys.Y) > 0.1 then math.sign(keys.Y) else 0
		released = if held() then nil else released or now
		lost = if hit then 0 else lost + dt
		s.grip -= dt * (if keys.Magnitude > 0.1 then 1 else C.rest)
		if jumpAsked then
			leap = true
			break
		elseif ledge and up > 0 then
			over = true
			break
		elseif lost > 0.12 or s.grip <= 0 or (released and now - released > C.grace) or (up < 0 and time > 0.2 and Decor.Height(root) < 0.2) then
			break
		end
		if hit then
			local target = Decor.Flat(hit.Normal) or normal
			normal = Decor.Flat(normal:Lerp(target, 1 - math.exp(-12 * dt))) or target
		end
		-- surplomb : on s'écarte pour passer par-dessus
		local ceiling = up > 0 and Decor.Overhead(root, normal, 3.2)
		if ceiling and Decor.Around(root, normal, 2.6, UP, 4) then out = 0.3 end
		out = math.max(out - dt, 0)
		local gap = (root.Position - wall.Position):Dot(normal)
		local want = if out > 0 then 3.5 else 1.25
		-- de côté : on suit le mur, et on s'arrête à son bord
		local across = workspace.CurrentCamera.CFrame.RightVector * FLAT * keys.X
		across -= normal * across:Dot(normal)
		if across.Magnitude < 0.2 or not Decor.Beside(root, normal, across.Unit) then across = Vector3.zero end
		-- chaque traction donne un élan : on monte par à-coups souples, au rythme des bras
		local length = math.max(clip.Length, 0.1)
		local phase = clip.TimePosition / length % 1
		local pull = 1 + 0.38 * math.cos(4 * math.pi * (phase - 0.28))
		local rise = if up > 0 then (if ceiling then (if out > 0 then 6 else 0) else C.speed * math.min(0.45 + time * 2.2, 1) * pull)
			elseif up < 0 then -C.down
			elseif s.grip < 0.9 then -2.5 -- ses mains glissent : il va lâcher
			else 0
		set(Vector3.new(0, rise, 0) + across * C.side - normal * math.clamp((gap - want) * 9, -16, 16), -normal, dt)
		local pace
		if up ~= 0 or across.Magnitude > 0 then
			local v = root.AssemblyLinearVelocity.Y
			pace = if up ~= 0 then math.clamp(v / 4.1, -2.4, 3) else across.Magnitude * C.side / 4.1 -- les mains ne glissent pas sur la pierre
			if up > 0 then pace = math.max(pace, 0.5) end
		else -- immobile : il finit son geste, les deux mains sur le mur, et respire
			local rest = if phase > 0.25 and phase < 0.75 then 0.5 else 0
			pace = math.clamp(-((phase - rest + 0.5) % 1 - 0.5) * 9, -1.6, 1.6) + 0.05 * math.sin(time * 2.3)
		end
		clip:AdjustSpeed(pace * length)
		dt = RunService.PreSimulation:Wait()
	end
	finish()
	if token ~= mine or not alive(s) then return end
	nextClimbAt = os.clock() + 0.3
	if over then return mantle(s, ledge, -normal) end
	if leap then
		aimJump(s, normal, mine)
	elseif lost > 0.12 and root.AssemblyLinearVelocity.Y > 3 then -- on a dépassé le haut du mur : petit élan pour retomber dessus
		root.AssemblyLinearVelocity = -normal * 13 + UP * 18
	end
	leave(s, mine)
end

local function wallRun(s, which, wall)
	local W = P.WallRun
	local mine = enter(s, "WallRun")
	side = which
	local root = s.root
	local entry = root.AssemblyLinearVelocity
	-- on garde la vitesse d'arrivée, puis elle rejoint celle de la course sur le mur
	local speed = math.clamp((entry * FLAT).Magnitude, 16, W.max)
	local lift = math.clamp(entry.Y * 0.55, -10, 14)
	local set, finish = grip(s, if which == 1 then "WallRunRight" else "WallRunLeft")
	s.moveTrack:AdjustSpeed(1.02)
	local began, dt = os.clock(), 1 / 60
	local normal, along, leap = Decor.Flat(wall.Normal), Decor.Flat(entry) or root.CFrame.LookVector, false
	local quiet, lost, out = 0, 0, 0
	while token == mine and alive(s) do
		local time = os.clock() - began
		local hit = Decor.Touch(root, normal, 5.2)
		lost = if hit then 0 else lost + dt
		if jumpAsked then
			leap = true
			break
		elseif lost > 0.16 or time > W.time then
			break
		end
		if hit then
			local target = Decor.Flat(hit.Normal) or normal
			normal = Decor.Flat(normal:Lerp(target, 1 - math.exp(-12 * dt))) or target
		end
		along = Decor.Flat(along - normal * along:Dot(normal)) or along
		-- une pierre dépasse devant : on la contourne ; un vrai mur arrête la course
		if Decor.Bump(root, normal, along, 5) then
			if Decor.Around(root, normal, 2.6, along, 6) then
				out = 0.32
			elseif out <= 0 and Decor.Blocked(root, along, 2.2) then
				break
			end
		end
		out = math.max(out - dt, 0)
		local move = s.hum.MoveDirection
		quiet = if move.Magnitude < 0.1 or move:Dot(along) < -0.2 then quiet + dt else 0
		if quiet > 0.12 or (time > 0.25 and Decor.Height(root) < 0.2) then break end
		speed += (W.speed - speed) * (1 - math.exp(-0.9 * dt))
		-- le poids gagne peu à peu : il monte sur son élan, plane, puis glisse vers le bas de plus en plus vite
		local x = time / W.time
		local curve = 7 - 8 * x - 14 * x * x
		local vertical = lift + (curve - lift) * math.min(time / 0.3, 1)
		local pull = if hit then math.clamp((hit.Distance - (if out > 0 then 4 else 2.32)) * 9, -24, 18) else 8
		set(along * speed + Vector3.new(0, vertical, 0) - normal * pull, along, dt)
		dt = RunService.PreSimulation:Wait()
	end
	finish()
	lastWall, nextWallAt = normal, os.clock() + 0.6
	if token ~= mine or not alive(s) then return end
	if leap then
		lookJump(s, normal, along, speed, mine)
	else
		carry = speed
		lateJump, lateJumpUntil = { normal, along, speed }, os.clock() + 0.3
	end
	leave(s, mine)
end

---------------------------------------------------------------- chercher quoi faire, à chaque image
local function find(s)
	local now, root, hum = os.clock(), s.root, s.hum
	local move, state = hum.MoveDirection, hum:GetState()
	local inAir = state == State.Freefall or state == State.Jumping
	if not inAir then
		lastWall, s.grip = Vector3.zero, P.Climb.time
		local t = s.moveTrack -- retombé avant la fin du salto ou de l'élan au mur : la réception prend le relais
		if t and not s.move and (t == s.tr.SlideJump or t == s.tr.WallUp) and t.TimePosition > 0.25 then stop(s) end
	end
	local grab = inAir and held()
	if (move.Magnitude < 0.1 and not grab) or not free(s) or hum.Sit then return end
	local direction = if move.Magnitude < 0.1 then Decor.Flat(root.CFrame.LookVector) or Vector3.zAxis else move.Unit
	if not inAir then
		pushingSince = if flatSpeed(s) < 4 then pushingSince or now else nil
		if pushingSince and now - pushingSince > 0.05 and now > nextVaultAt then
			local o = Decor.Obstacle(root, direction, 2.6)
			if o and (o.Rise < 2.7 or o.Stair) then
				pushingSince = nil
				return task.spawn(stepUp, s, o, direction)
			elseif o and now - pushingSince > 0.09 and (o.Top - (root.Position.Y - 3) < 3.4 or now - mantledAt < 1.2) then
				pushingSince = nil
				return task.spawn(vault, s, o, direction)
			end
		end
		if now - mantledAt < 0.8 and now > nextClimbAt then -- petit palier : on repart aussitôt vers le haut
			local wall = Decor.Front(root, direction, 2.2)
			if wall then
				local ledge = Decor.Ledge(root, wall)
				if ledge then return task.spawn(mantle, s, ledge, Decor.Flat(-wall.Normal)) end
				if held() then return task.spawn(climb, s, wall) end
			end
		end
		if sprinting(s) and now > nextVaultAt then
			local o = Decor.Obstacle(root, direction, 3.6 * math.clamp(flatSpeed(s) / Cfg.Walk.sprint, 1, 1.6))
			if o and o.Rise >= 2.7 and not o.Stair then task.spawn(vault, s, o, direction) end
		end
		return
	end
	if now > nextClimbAt then
		local reach = if grab then 3.2 else 2.4
		local wall = Decor.Front(root, direction, reach)
		if not wall and grab then -- Espace maintenu : le mur visé compte aussi
			local look = Decor.Flat(workspace.CurrentCamera.CFrame.LookVector)
			wall = look and Decor.Front(root, look, reach)
		end
		if wall then
			local ledge = Decor.Ledge(root, wall)
			if ledge then
				return task.spawn(mantle, s, ledge, Decor.Flat(-wall.Normal))
			elseif grab and (s.grip or 0) > 0.3 and root.AssemblyLinearVelocity.Y > -70 then
				return task.spawn(climb, s, wall)
			end
		end
	end
	local v = root.AssemblyLinearVelocity
	if (v * FLAT).Magnitude > 9 and v.Y > -55 and Decor.Height(root) > 0.8 then
		local which, wall = Decor.Side(root, direction)
		if which and wall and (now > nextWallAt or lastWall:Dot(wall.Normal) < 0.7) then task.spawn(wallRun, s, which, wall) end
	end
end

local function onJump()
	local s = me
	if not s or not alive(s) then return end
	if s.move == "Slide" then
		slideJump(s)
	elseif s.move then
		jumpAsked = true
	elseif os.clock() < lateJumpUntil then
		lateJumpUntil = 0
		lookJump(s, lateJump[1], lateJump[2], lateJump[3], token)
	elseif free(s) and s.hum.FloorMaterial ~= Enum.Material.Air then
		local direction = Decor.Flat(s.hum.MoveDirection)
		local o = direction and Decor.Obstacle(s.root, direction, 3)
		if o and o.Rise >= 2.4 and not o.Stair then vault(s, o, direction) end
	end
end

---------------------------------------------------------------- esquive (Q)
local AXIS = { DodgeF = Vector2.new(0, 1), DodgeB = Vector2.new(0, -1), DodgeR = Vector2.new(1, 0), DodgeL = Vector2.new(-1, 0) }
local function dodgeName(dir, look, old)
	local v = Vector2.new(dir:Dot(look:Cross(UP)), dir:Dot(look))
	if old and v:Dot(AXIS[old]) > 0.5 then return old end -- on ne change de geste que si la direction a vraiment changé
	if math.abs(v.X) > math.abs(v.Y) * 0.9 then return if v.X > 0 then "DodgeR" else "DodgeL" end
	return if v.Y > 0 then "DodgeF" else "DodgeB"
end
function M.dodge(s)
	local now = os.clock()
	if not s or not alive(s) or (s.move and s.move ~= "Slide") or now < s.stun or now < (s.dodgeReady or 0) or s.hum.FloorMaterial == Enum.Material.Air then return end
	if now < s.parrying then -- l'esquive coupe la fin d'une parade
		s.parrying = 0
		if s.parry then s.parry:Stop(0) end
	end
	if now < s.busy then -- l'esquive coupe un sort en cours
		s.last += 1e-4
		s.busy, s.queued = 0, false
		if s.cur then s.cur:Stop(0) end
	end
	s.dodgeReady = now + P.Dodge.cooldown
	s.dodgePress, s.rolled = now, false
	s.enterCombat()
	-- il regarde toujours là où regarde la caméra : c'est le geste qui change selon la direction, jamais le corps qui se tourne
	local look = Decor.Flat(workspace.CurrentCamera.CFrame.LookVector) or s.root.CFrame.LookVector
	local dir = Decor.Flat(s.hum.MoveDirection) or -look
	enter(s, "Dodge")
	s.hum.AutoRotate = false
	s.dodgeName = dodgeName(dir, look)
	play(s, s.dodgeName)
	s.dodgeCam = look
	s.push = dir
	s.dir, s.look, s.moveAt, s.dodgeFrom = dir, look, now, math.max(0, (s.root.AssemblyLinearVelocity * FLAT):Dot(dir))
	Son.Puff(s.root.Position - UP * 2.8, -dir, 5)
	Combat:FireServer("Dodge")
end
local function stepDodge(s, dt)
	local t = os.clock() - s.moveAt
	-- on peut courber l'esquive : elle suit les touches ; sans touche, elle suit la souris
	local cam = Decor.Flat(workspace.CurrentCamera.CFrame.LookVector) or s.dodgeCam
	local want = wish()
	if want then
		s.dir = turnToward(s.dir, want, math.rad(P.Dodge.steer) * dt)
	elseif s.dodgeCam then
		s.dir = turnToward(s.dir, CFrame.fromMatrix(Vector3.zero, cam:Cross(UP), UP):VectorToWorldSpace(CFrame.fromMatrix(Vector3.zero, s.dodgeCam:Cross(UP), UP):VectorToObjectSpace(s.dir)), math.rad(P.Dodge.steer) * dt)
	end
	s.dodgeCam = cam
	s.look = cam
	-- courbée assez tôt, l'esquive prend le geste de sa nouvelle direction
	local name = dodgeName(s.dir, cam, s.dodgeName)
	if name ~= s.dodgeName and t < 0.24 then
		s.dodgeName = name
		play(s, name)
		s.moveTrack.TimePosition = t
	end
	s.push = s.dir
	-- la jambe pousse (6 centièmes), il vole, puis le pied freine
	local D = P.Dodge
	local rise, fall = math.clamp(t / 0.06, 0, 1), math.clamp((t - 0.1) / (D.time - 0.1), 0, 1)
	local top = D.speed + s.dodgeFrom * 0.25
	s.hum.WalkSpeed = if t < 0.1 then s.dodgeFrom + (top - s.dodgeFrom) * (1 - (1 - rise) ^ 2) else 7 + (top - 7) * (1 - fall) ^ 1.7
	s.root.CFrame = s.root.CFrame:Lerp(CFrame.lookAlong(s.root.Position, s.look), 1 - math.exp(-34 * dt))
	s.root.AssemblyAngularVelocity = Vector3.zero
	if t > D.time then
		if s.hum.MoveDirection.Magnitude > 0.05 then stop(s) end
		carry, s.pacing = 0, 8
		leave(s, token)
	end
end

---------------------------------------------------------------- roulade (Q deux fois) : l'esquive se transforme, il plonge et roule bien plus loin
-- quatre roulades différentes : il garde les yeux devant lui, et roule en avant, en arrière ou sur le côté
local ROLL = { DodgeF = "Roll", DodgeB = "RollB", DodgeL = "RollL", DodgeR = "RollR" }
local function rollLook(kind, dir) -- où regarde le corps pour que la roulade parte exactement dans la bonne direction
	if kind == "Roll" then return dir elseif kind == "RollB" then return -dir elseif kind == "RollR" then return UP:Cross(dir) end
	return dir:Cross(UP)
end
function M.roll(s)
	local R, now = P.Roll, os.clock()
	if not s or not alive(s) or s.rolled or now - (s.dodgePress or -9) > R.window or now < s.stun or (s.move and s.move ~= "Dodge") then return false end
	s.rolled = true
	local dir = wish() or s.dir or s.root.CFrame.LookVector
	enter(s, "Roll")
	s.hum.AutoRotate = false
	s.rollName = ROLL[dodgeName(dir, Decor.Flat(workspace.CurrentCamera.CFrame.LookVector) or s.root.CFrame.LookVector)]
	play(s, s.rollName)
	s.dir, s.moveAt, s.rollFrom = dir, now, math.max(flatSpeed(s), 14)
	s.push = dir -- sans attendre l'image suivante : sinon il s'arrête net entre l'esquive et la roulade
	s.hum.WalkSpeed = s.rollFrom
	s.dodgeReady = now + R.cooldown
	s.enterCombat()
	Son.Play("Slide", s.root, 1.25)
	Son.Puff(s.root.Position - UP * 2.8, -dir, 8)
	Combat:FireServer("Roll")
	return true
end
local function stepRoll(s, dt)
	local R, t = P.Roll, os.clock() - s.moveAt
	local want = wish()
	if want then s.dir = turnToward(s.dir, want, math.rad(R.steer) * dt) end
	s.push = s.dir
	-- il plonge d'un coup, garde sa vitesse sur le dos, puis la rend à la course en se relevant
	local x = math.clamp((t - R.time * 0.5) / (R.time * 0.5), 0, 1)
	local last = if want then Cfg.Walk.sprint * 0.8 else 9
	local up = 1 - (1 - math.clamp(t / 0.12, 0, 1)) ^ 2
	s.hum.WalkSpeed = if t < 0.12 then s.rollFrom + (R.speed - s.rollFrom) * up else R.speed + (last - R.speed) * x * x
	s.root.CFrame = s.root.CFrame:Lerp(CFrame.lookAlong(s.root.Position, rollLook(s.rollName, s.dir)), 1 - math.exp(-16 * dt))
	s.root.AssemblyAngularVelocity = Vector3.zero
	if t > R.time then
		if want then stop(s) end
		carry, s.pacing = if want then last else 0, last
		leave(s, token)
	end
end

---------------------------------------------------------------- fumée (E) : il disparaît dans un nuage noir et vole
-- W suit la caméra, même vers le haut ; A, D et S aussi ; Espace monte. E encore : il se repose
local function smoke()
	local s, now = me, os.clock()
	if s and s.move == "Smoke" then
		s.smokeStop = true
		return
	end
	if not s or not free(s) or s.hum.Sit or not game.Players.LocalPlayer:GetAttribute("NoCooldown") and now < (s.smokeReady or 0) then return end
	local F, root, hum = P.Smoke, s.root, s.hum
	local mine = enter(s, "Smoke")
	s.smokeStop = false
	play(s, "SmokeIn")
	Combat:FireServer("Smoke", true)
	s.char:SetAttribute("SmokeLocal", true)
	hum.PlatformStand = true
	hum.AutoRotate = false
	local push, a = pusher(root)
	push.MaxForce = 1e6
	local align = Instance.new("AlignOrientation")
	align.Mode, align.Attachment0, align.MaxTorque, align.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, a, 1e6, 30
	align.CFrame = root.CFrame.Rotation
	local velocity = root.AssemblyLinearVelocity
	push.VectorVelocity, push.Parent, align.Parent = velocity, root, root
	local began, dt, leapt = now, 1 / 60, false
	while token == mine and alive(s) and not (s.smokeStop and os.clock() - began > 0.75) do
		local time = os.clock() - began
		local cam = workspace.CurrentCamera.CFrame
		local _, v = wish()
		local target = cam.LookVector * v.Y + cam.RightVector * v.X
		if hum.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then target += UP * 0.8 end
		local speed = if s.sprint then F.fast else F.speed
		target = if target.Magnitude > 0.1 then target.Unit * speed else Vector3.new(0, 2.2 * math.sin(time * 2.2), 0) -- sans touche, il flotte sur place
		if time < 0.24 then
			target = velocity * 0.25 -- il se ramasse, bras croisés
		elseif time < 0.56 then
			target = target * 0.5 + UP * 36 -- puis il tourne sur lui-même et jaillit pendant que son corps se défait
		end
		if time > 0.24 and not leapt then
			leapt = true
			Son.Puff(root.Position - UP * 2.8, Vector3.zero, 12)
			Son.Play("Jump", root, 0.8)
		end
		velocity = velocity:Lerp(target, 1 - math.exp(-(if time < 0.56 then 12 else F.turn) * dt))
		push.VectorVelocity = velocity
		local flat = Decor.Flat(velocity)
		if flat and (velocity * FLAT).Magnitude > 4 then align.CFrame = CFrame.lookAlong(Vector3.zero, flat) end
		dt = RunService.PreSimulation:Wait()
	end
	push:Destroy()
	align:Destroy()
	a:Destroy()
	hum.PlatformStand = false
	hum.AutoRotate = true
	s.smokeReady = os.clock() + F.cooldown
	s.char:SetAttribute("SmokeLocal", nil)
	Combat:FireServer("Smoke", false)
	if not alive(s) then return end
	hum:ChangeState(State.Freefall)
	if token ~= mine then return end -- un sort l'a fait sortir de la fumée : il tombe
	local flat = Decor.Flat(velocity) or root.CFrame.LookVector
	root.CFrame = CFrame.lookAlong(root.Position, flat)
	-- près du sol : il se pose un genou plié ; en l'air : il retombe avec une partie de son élan
	local height = Decor.Height(root)
	-- il garde une bonne partie de la vitesse du vol : il sort en courant au sol, ou continue sur sa lancée en l'air
	local keep = (velocity * FLAT).Magnitude * F.keep
	if height < 7 then keep = math.min(keep, F.land) end
	root.AssemblyLinearVelocity = flat * keep + UP * math.clamp(velocity.Y * 0.8, -40, 26)
	carry = keep
	if keep > 6 then task.spawn(dash, s, flat, keep, if height < 7 then 0.55 else 0.8, mine, 140, 0.6) end
	if height < 7 then
		play(s, "SmokeOut")
		s.pacing = math.clamp(keep, 6, P.Accel.max)
		s.hum.WalkSpeed = s.pacing
		local t = os.clock()
		while os.clock() - t < 0.26 and token == mine and alive(s) do RunService.PreSimulation:Wait() end
		if token ~= mine or not alive(s) then return end
		if hum.MoveDirection.Magnitude > 0.05 then stop(s) end
	else
		stop(s)
	end
	leave(s, mine)
end

---------------------------------------------------------------- balai (B) : il l'appelle, saute dessus et s'envole
-- W suit la caméra, même vers le haut ; A, D et S aussi ; Espace monte, Ctrl descend, la course accélère. G encore : il descend
local BROOM = Cfg.Broom
local function fly()
	local s, now = me, os.clock()
	if UserInputService:GetFocusedTextBox() then return end
	if s and s.move == "Broom" then
		s.broomStop = true
		return
	end
	if s and M.lift and M.lift(s) then return end -- quelqu'un est à terre juste à côté : il l'aide
	if not s or not free(s) or s.clash or s.hum.Sit or not game.Players.LocalPlayer:GetAttribute("NoCooldown") and now < (s.broomReady or 0) then return end
	local root, hum, char = s.root, s.hum, s.char
	local mine = enter(s, "Broom")
	s.broomStop = false
	play(s, "BroomCall")
	Combat:FireServer("Broom", true)
	char:SetAttribute("Broom", true) -- montré tout de suite ici ; le serveur le dit aux autres
	s.push = Vector3.zero -- il l'attend sur place
	hum.AutoRotate = false
	local began, dt = now, 1 / 60
	local function on() return token == mine and alive(s) and char:GetAttribute("Broom") end
	while on() and os.clock() - began < BROOM.call do RunService.PreSimulation:Wait() end
	s.push = nil
	local velocity = root.AssemblyLinearVelocity
	if on() then
		hum.PlatformStand = true
		local push, a = pusher(root)
		push.MaxForce = 1e6
		local align = Instance.new("AlignOrientation")
		align.Mode, align.Attachment0, align.MaxTorque, align.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, a, 1e6, 18
		align.CFrame = root.CFrame.Rotation
		push.VectorVelocity, push.Parent, align.Parent = velocity, root, root
		local riding = false
		began = os.clock()
		while on() and not (s.broomStop and os.clock() - began > 0.4) do
			local time = os.clock() - began
			if not riding and time > 1.04 - BROOM.call then
				riding = true
				play(s, "BroomRide")
			end
			local cam = workspace.CurrentCamera.CFrame
			local _, v = wish()
			-- la caméra est au-dessus de lui et regarde un peu vers le bas : c'est l'horizon. Il faut vraiment viser le ciel ou le sol pour monter ou piquer
			local aim = math.asin(math.clamp(cam.LookVector.Y, -1, 1)) + math.rad(13)
			aim = math.sign(aim) * math.max(math.abs(aim) - math.rad(9), 0) * 1.15
			local ahead = Decor.Flat(cam.LookVector) or root.CFrame.LookVector
			local target = (ahead * math.cos(aim) + UP * math.sin(aim)) * v.Y + cam.RightVector * v.X
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then target += UP * 0.8 end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then target -= UP * 0.8 end
			local speed = if s.sprint then BROOM.fast else BROOM.speed
			target = if target.Magnitude > 0.1 then target.Unit * speed else Vector3.new(0, 1.5 * math.sin(time * 2.1), 0) -- il flotte sur place
			if time < 0.4 then target = target * 0.6 + UP * 17 end -- le balai le soulève
			velocity = velocity:Lerp(target, 1 - math.exp(-(if time < 0.4 then 9 else BROOM.turn) * dt))
			-- il rase le sol sans jamais le toucher
			local height = Decor.Height(root)
			if height < 3 then velocity = Vector3.new(velocity.X, math.max(velocity.Y, (1.1 - height) * 5), velocity.Z) end
			push.VectorVelocity = velocity
			local flat = Decor.Flat(velocity)
			if flat and (velocity * FLAT).Magnitude > 4 then align.CFrame = CFrame.lookAlong(Vector3.zero, flat) end
			dt = RunService.PreSimulation:Wait()
		end
		push:Destroy()
		align:Destroy()
		a:Destroy()
		hum.PlatformStand = false
	end
	hum.AutoRotate = true
	s.broomReady = os.clock() + BROOM.cooldown
	char:SetAttribute("Broom", nil)
	Combat:FireServer("Broom", false)
	if not alive(s) then return end
	hum:ChangeState(State.Freefall)
	if token ~= mine then return end -- un sort l'a fait tomber
	local flat = Decor.Flat(velocity) or root.CFrame.LookVector
	root.CFrame = CFrame.lookAlong(root.Position, flat)
	-- il saute du balai en gardant une partie de l'élan
	local keep = math.min((velocity * FLAT).Magnitude * 0.6, 34)
	root.AssemblyLinearVelocity = flat * keep + UP * math.clamp(velocity.Y * 0.5 + 8, -20, 20)
	carry = keep
	stop(s)
	leave(s, mine)
end

---------------------------------------------------------------- boucle
function M.spawn(s)
	token += 1
	me = s
	carry, pushingSince, s.grip = 0, nil, P.Climb.time
	nextSlideAt, nextClimbAt, nextWallAt, nextVaultAt, lateJumpUntil = 0, 0, 0, 0, 0
	s.moveTrack, s.move, s.push = nil, nil, nil
end

function M.step(s, dt)
	local hum = s.hum
	if s ~= me or hum.Health <= 0 then
		s.push = nil
		return
	end
	local now = os.clock()
	if now < s.stun and s.move then
		M.cancel(s)
		carry = 0
	end
	-- l'élan gagné redescend en douceur ; sinon la vitesse monte et descend sans à-coup
	local A = P.Accel
	local ground = hum.FloorMaterial ~= Enum.Material.Air
	carry = math.max(0, carry - (if ground then A.ground else A.air) * dt)
	local held = now < s.parrying or now < s.busy or now < s.stun
	local want = if held then s.base else math.max(s.base, math.min(carry, A.max))
	s.pacing = s.pacing or want
	if hum.MoveDirection.Magnitude < 0.05 and ground and not s.move then s.pacing = math.min(s.pacing, math.max(flatSpeed(s), 6)) end -- on repart de l'arrêt en prenant sa vitesse
	s.pacing = if not held and math.min(carry, A.max) > s.pacing then math.min(carry, A.max) else s.pacing + math.clamp(want - s.pacing, (if held then -80 else -A.down) * dt, A.up * dt)
	if s.move and s.move ~= "SlideJump" then s.pacing = math.clamp(flatSpeed(s), 8, A.max) end -- pendant un geste, la course suit la vraie vitesse
	if s.move == "Dodge" then
		stepDodge(s, dt)
		return
	elseif s.move == "Roll" then
		stepRoll(s, dt)
		return
	end
	hum.WalkSpeed = s.pacing
	find(s)
end

function M.bind(ctx, current)
	jumpAction = ctx:WaitForChild("Jump")
	jumpAction.Pressed:Connect(onJump)
	ctx:WaitForChild("Slide").Pressed:Connect(slide)
	ctx:WaitForChild("Smoke").Pressed:Connect(smoke)
	ctx:WaitForChild("Broom").Pressed:Connect(fly)
	ctx:WaitForChild("Dodge").Pressed:Connect(function()
		local s = current()
		if not M.roll(s) then M.dodge(s) end
	end)
	-- après les touches du joueur : l'esquive impose sa direction
	RunService:BindToRenderStep("ParkourMove", Enum.RenderPriority.Input.Value + 1, function()
		if me and me.push then me.hum:Move(me.push, false) end
	end)
	local drop, fov, roll, base = 0, 0, 0, workspace.CurrentCamera.FieldOfView
	RunService.RenderStepped:Connect(function(dt)
		if not me then return end
		local k = 1 - math.exp(-9 * dt)
		drop += ((if me.move == "Slide" then -1.5 elseif me.move == "Roll" then -0.7 elseif me.move == "Dodge" then -0.3 else 0) - drop) * k
		roll += ((if me.move == "WallRun" then side * P.WallRun.tilt else 0) - roll) * k
		fov += (math.clamp((flatSpeed(me) - 14) * 0.5, 0, if me.move == "Smoke" or me.move == "Broom" then 18 else 11) - fov) * k * 0.6
		me.hum.CameraOffset = Vector3.new(0, drop, 0)
		local cam = workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then return end -- un menu tient la caméra
		cam.FieldOfView = base + fov
		if math.abs(roll) > 0.05 then cam.CFrame *= CFrame.Angles(0, 0, math.rad(roll)) end
	end)
end

return M
