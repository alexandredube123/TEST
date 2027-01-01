-- Le corps en mouvement, d'après l'animateur de Kagura. Tourne chez chaque joueur, pour tous les combattants proches.
-- Les pistes Roblox (Animator) disent seulement QUOI jouer, et sont déjà partagées avec les autres joueurs.
-- Ici on calcule la pose : transitions qui gardent l'élan, pieds dans la vraie direction, inertie des bras, virages, amorti.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Cfg = require(script.Parent:WaitForChild("Config"))
local Clips = require(script.Parent:WaitForChild("Clips"))
local Son = require(script.Parent:WaitForChild("Son"))
local MapProp = require(script.Parent:WaitForChild("MapProp"))
local Coupe = require(script.Parent:WaitForChild("Coupe"))

local JOINTS = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg", "Katana" } -- Katana : l'objet tenu, ici la baguette
local PI = math.pi

-- geste : durée du passage vers lui (secondes). Tout le reste (repos, marche...) est de la locomotion
local FADE = {
	M1_1 = 0.07, M1_2 = 0.07, M1_3 = 0.07, M1_4 = 0.09, Critical = 0.1, Clash = 0.1, Clash2 = 0.1, Clash3 = 0.1, ClashFling = 0.05, SitA = 0.34, SitB = 0.34, SitC = 0.34, HoodDown = 0.14, HoodUp = 0.14, CastAvada = 0.1, CastDelere = 0.1, CastSecarer = 0.08, Slain = 0.07, BroomCall = 0.12, BroomRide = 0.16, CastCrucio = 0.08, CrucioHold = 0.12, CastSectum = 0.08, CastProtego = 0.05, ProtegoHold = 0.08, CastLumos = 0.1, Agony = 0.09, Door = 0.1, Parry = 0.07, Parry2 = 0.07, Draw = 0.16, Sheathe = 0.16, CastDisarm = 0.08, BookOpen = 0.12, BookRead = 0.12, BookClose = 0.1, MapOpen = 0.12, MapRead = 0.12, MapClose = 0.1, Hit = 0.05, Hit2 = 0.05, Parried = 0.06,
	Knockdown = 0.12, Crawl = 0.3, GetUp = 0.2, Revive = 0.16,
	Slide = 0.13, SlideJump = 0.11, Vault = 0.13, Mantle = 0.12, WallUp = 0.07, Climb = 0.15, WallRunLeft = 0.16, WallRunRight = 0.16,
	SmokeIn = 0.08, SmokeOut = 0.05, DodgeL = 0.08, DodgeR = 0.08, DodgeB = 0.08, DodgeF = 0.08, Roll = 0.12, RollB = 0.12, RollL = 0.12, RollR = 0.12,
}
local PLANTED = { Slain = true, Knockdown = true, Crawl = true, GetUp = true, Revive = true, Agony = true, Clash = true, Clash2 = true, Clash3 = true, ClashFling = true, SitA = true, SitB = true, SitC = true, BroomCall = true, BroomRide = true, Slide = true, SlideJump = true, Vault = true, Mantle = true, WallUp = true, Climb = true, WallRunLeft = true, WallRunRight = true, SmokeIn = true, SmokeOut = true, DodgeL = true, DodgeR = true, DodgeB = true, DodgeF = true, Roll = true, RollB = true, RollL = true, RollR = true } -- les jambes viennent du clip
local FREE_LEGS = { Slain = true, Knockdown = true, Crawl = true, GetUp = true, BroomRide = true, WallUp = true, WallRunLeft = true, WallRunRight = true, SmokeIn = true, Roll = true, RollB = true, RollL = true, RollR = true } -- acrobaties : elles suivent le torse exactement
local ARM_LAG = { Vault = 0.08, SlideJump = 0.1, WallRunLeft = 0.1, WallRunRight = 0.1, Slide = 0.08 }
-- en mouvement, seul ce bras fait le geste : le reste continue de marcher ou de courir
local WAND_ARM = { ["Right Arm"] = true, Katana = true }
local AWAY = { HoodDown = true, HoodUp = true, SitA = true, SitB = true, SitC = true, BroomCall = true, BroomRide = true } -- la baguette attend à la hanche
local ONE_ARM = { Draw = WAND_ARM, Sheathe = WAND_ARM, Door = { ["Left Arm"] = true } }
local STANCES = { Idle = true, IdleFree = true, Combat = true }
local WALK = { Idle = "Walk", IdleFree = "WalkFree", Combat = "CombatWalk" }

-- le bruit d'un geste, au moment exact où il arrive (secondes) : entendu par tout le monde autour
local NOISE = {
	M1_1 = { { 0.03, "Swing" } }, M1_2 = { { 0.03, "Swing" } }, M1_3 = { { 0.03, "Swing" } }, M1_4 = { { 0.05, "Swing" } },
	CastDisarm = { { 0.08, "Swing" } }, CastCrucio = { { 0.1, "Swing" } }, CastAvada = { { 0.12, "Swing" }, { 0.64, "Swing" } }, CastDelere = { { 0.1, "Swing" }, { 0.52, "Swing" } },
	HoodDown = { { 0.26, "Sheathe", true }, { 1.36, "BookTake", true } }, HoodUp = { { 0.24, "BookTake", true }, { 0.98, "Sheathe", true } },
	CastSectum = { { 0.1, "Swing" }, { 0.32, "Swing" } }, CastSecarer = { { 0.08, "Swing" }, { 0.4, "Swing" } },
	CastProtego = { { 0.05, "Swing" } }, CastLumos = { { 0.1, "Swing" } },
	Parry = { { 0, "Swing" } }, Parry2 = { { 0, "Swing" } },
	Draw = { { 0.02, "Draw", true } }, Sheathe = { { 0.18, "Sheathe", true } },
	BookOpen = { { 0.2, "BookTake", true }, { 0.66, "BookOpen", true } }, BookClose = { { 0.04, "BookClose", true }, { 0.46, "BookTake", true } },
	MapOpen = { { 0.28, "BookTake", true }, { 0.7, "Page", true }, { 1.08, "Page", true }, { 1.52, "Draw", true }, { 1.9, "MapTap", true } }, MapClose = { { 0.08, "Page", true }, { 0.6, "BookTake", true } },
	SmokeIn = { { 0, "SmokeIn", true } },
	Knockdown = { { 0.5, "Land" } }, Revive = { { 0.3, "Sheathe", true } },
	DodgeL = { { 0, "Dodge", true } }, DodgeR = { { 0, "Dodge", true } }, DodgeF = { { 0, "Dodge", true } }, DodgeB = { { 0, "Dodge", true } },
	Roll = { { 0, "Roll", true } }, RollB = { { 0, "Roll", true } }, RollL = { { 0, "Roll", true } }, RollR = { { 0, "Roll", true } },
}

---------------------------------------------------------------- outils
local function sample(clip, joint, time)
	local track = clip.Tracks[joint]
	if not track then return nil end
	local times, frames = track.Times, track.Frames
	local low, high = 1, #times
	if time <= times[1] then return frames[1] elseif time >= times[high] then return frames[high] end
	while high - low > 1 do
		local middle = (low + high) // 2
		if times[middle] <= time then low = middle else high = middle end
	end
	return frames[low]:Lerp(frames[high], (time - times[low]) / (times[high] - times[low]))
end
local function mix(a, b, k)
	if not a or not b then return b or a end
	return if k <= 0.001 then a elseif k >= 0.999 then b else a:Lerp(b, k)
end
local function approach(current, target, rate, dt)
	return current + (target - current) * (1 - math.exp(-rate * dt))
end
-- ressort amorti : part et arrive en douceur
local function glide(current, speed, target, time, dt)
	local omega = 2 / time
	local decay = math.exp(-omega * dt)
	local gap = current - target
	local push = (speed + gap * omega) * dt
	return target + (gap + push) * decay, (speed - push * omega) * decay
end
local function toVector(frame)
	local axis, angle = frame:ToAxisAngle()
	return axis * angle
end
local function fromVector(v)
	local a = v.Magnitude
	return if a > 1e-5 then CFrame.fromAxisAngle(v / a, a) else CFrame.identity
end
local function clampLength(v, limit)
	return if v.Magnitude > limit then v.Unit * limit else v
end
-- 0 avant a, 1 après b, en douceur entre les deux
local function ramp(a, b, t)
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function wrap(a) return (a + PI) % (2 * PI) - PI end

---------------------------------------------------------------- jambes (la pièce Leg est le tibia, la cuisse est déduite)
local THIGH, SHIN = 0.75, 2
local function solveShin(torso, foot, side, yaw, bend)
	local hip = torso:PointToWorldSpace(Vector3.new(0.5 * side, -0.25, 0))
	local facing = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local reach = foot - hip
	local distance = math.clamp(reach.Magnitude, SHIN - THIGH + 0.01, THIGH + SHIN - 0.005)
	local direction = reach.Unit
	local pole = (facing - direction * facing:Dot(direction)).Unit
	local along = (THIGH ^ 2 + distance ^ 2 - SHIN ^ 2) / (2 * distance)
	local knee = hip + direction * along + pole * math.sqrt(math.max(0, THIGH ^ 2 - along ^ 2)) * bend
	local up = (knee - foot).Unit
	local back = -(facing - up * facing:Dot(up)).Unit
	return CFrame.fromMatrix(foot, up:Cross(back), up, back)
end

-- course : { phase, angle de la cuisse, angle du tibia } en degrés, + vers l'avant. Il pose le pied, pousse loin derrière,
-- le talon remonte vers les fesses, puis le genou monte haut devant
local RUN = { { 0, 34, 8 }, { 0.14, 8, -12 }, { 0.32, -20, -30 }, { 0.42, -16, -66 }, { 0.54, 16, -100 }, { 0.66, 52, -78 }, { 0.78, 74, -22 }, { 0.89, 58, 12 } }
local function runKey(i)
	local key = RUN[(i - 1) % #RUN + 1]
	return key[1] + (i - 1) // #RUN, key[2], key[3]
end
local function runAngles(phase)
	phase %= 1
	local i = #RUN
	while RUN[i][1] > phase do i -= 1 end
	local t0, f0, u0 = runKey(i - 1)
	local t1, f1, u1 = runKey(i)
	local t2, f2, u2 = runKey(i + 1)
	local t3, f3, u3 = runKey(i + 2)
	local h = t2 - t1
	local x = (phase - t1) / h
	local function curve(a, b, c, d)
		local m1, m2 = (c - a) / (t2 - t0) * h, (d - b) / (t3 - t1) * h
		return (2 * x ^ 3 - 3 * x * x + 1) * b + (x ^ 3 - 2 * x * x + x) * m1 + (3 * x * x - 2 * x ^ 3) * c + (x ^ 3 - x * x) * m2
	end
	return math.rad(curve(f0, f1, f2, f3)), math.rad(curve(u0, u1, u2, u3))
end
-- repère du pied, comme solveShin
local function runLeg(torso, side, phase, yaw)
	local thigh, shin = runAngles(phase)
	local hip = torso:PointToWorldSpace(Vector3.new(0.46 * side, -0.25, 0))
	local way = CFrame.Angles(0, yaw, 0)
	local knee = hip + way * Vector3.new(0, -math.cos(thigh), -math.sin(thigh)) * THIGH
	return CFrame.new(knee) * way * CFrame.Angles(shin, 0, 0) * CFrame.new(0, -SHIN, 0)
end
-- marche : le pied au sol recule à vitesse constante, il ne patine pas ; il décolle et se pose en douceur
local GROUND = 0.56
local function walkStep(p)
	if p < GROUND then return 1 - 2 * p / GROUND, 0 end
	local h = 1 - GROUND
	local u = (p - GROUND) / h
	local v = -2 / GROUND * h
	return (2 * u ^ 3 - 3 * u * u + 1) * -1 + (u ^ 3 - 2 * u * u + u) * v + (3 * u * u - 2 * u ^ 3) + (u ^ 3 - u * u) * v, math.sin(PI * u) ^ 1.5
end
local function walkFoot(side, phase, direction, yaw, amplitude)
	local reach, up = walkStep(phase)
	local forward = (0.86 - 0.16 * math.abs(direction.X) - 0.18 * math.max(0, direction.Z)) * amplitude * reach - 0.04
	local lift = up * (0.24 + 0.08 * math.abs(direction.Z)) * math.min(amplitude, 1)
	local width = 0.48
	return Vector3.new(width * side * math.cos(yaw), -3, -width * side * math.sin(yaw)) + direction * forward + Vector3.new(0, lift, 0)
end
-- en stance de combat, le bassin reste de profil et chaque pied suit la vraie direction
local HIPS = math.rad(38)
local function guardFoot(side, phase, direction, speed)
	local reach, up = walkStep(phase)
	local step = math.clamp(0.5 + speed * 0.045, 0.5, 1)
	local across, along = math.abs(direction.X), math.abs(direction.Z)
	return Vector3.new(side * (0.18 + 0.2 * along), -3 + up * 0.32 * direction.Magnitude, -side * 0.36 * across) + direction * (reach * step)
end

---------------------------------------------------------------- personnages
local names = {} -- numéro de l'animation -> nom
for name, id in Cfg.Anims do names[id] = name end
local rigs = {}
local Corps = { Rigs = rigs }

local function add(char)
	if rigs[char] then return end
	local hum = char:WaitForChild("Humanoid", 5)
	local animator = hum and hum:WaitForChild("Animator", 5)
	local root, torso = char:WaitForChild("HumanoidRootPart", 5), char:WaitForChild("Torso", 5)
	if not (animator and root and torso) then return end
	local rig = {
		char = char, hum = hum, root = root,
		motors = {
			Torso = root:WaitForChild("RootJoint", 5), Head = torso:WaitForChild("Neck", 5),
			["Right Arm"] = torso:WaitForChild("Right Shoulder", 5), ["Left Arm"] = torso:WaitForChild("Left Shoulder", 5),
			["Right Leg"] = torso:WaitForChild("Right Hip", 5), ["Left Leg"] = torso:WaitForChild("Left Hip", 5),
		},
		mine = char == game:GetService("Players").LocalPlayer.Character,
		tracks = {}, serial = 0, last = 0,
		stance = "IdleFree", clock = math.random() * 5, phase = 0,
		move = 0, moveV = 0, sprint = 0, sprintV = 0, guard = 0, air = 0, airTime = 0, falling = 1, fallSpeed = 0,
		stride = Vector3.zero, strideV = Vector3.zero, speed = 0, slow = 0, slower = 0,
		yaw = 0, yawV = 0, turn = 0, body = 0, feet = HIPS, back = false,
		dip = 0, dipV = 0, drift = Vector3.zero, lag = Vector3.zero, lagV = Vector3.zero, lagW = 0,
		look = root.CFrame.LookVector, out = {}, before = {}, offsets = {}, omega = 20, dt = 1 / 60,
	}
	for _, m in rig.motors do if not m then return end end
	local function see(t)
		local name = t.Animation and names[t.Animation.AnimationId]
		if name then
			rig.serial += 1
			rig.tracks[name] = { track = t, serial = rig.serial }
		end
	end
	animator.AnimationPlayed:Connect(see)
	for _, t in animator:GetPlayingAnimationTracks() do see(t) end
	rigs[char] = rig
	char.Destroying:Once(function() rigs[char] = nil end)
end

local function airborne(rig)
	if rig.mine then
		local s = rig.hum:GetState()
		return s == Enum.HumanoidStateType.Jumping or s == Enum.HumanoidStateType.Freefall
	end
	return math.abs(rig.root.AssemblyLinearVelocity.Y) > 6
end

-- place du combiné contre l'oreille gauche, dans le repère de la tête
local EAR_UP = Vector3.new(-0.1, 0.84, 0.54).Unit
local EAR_IN = (Vector3.new(1, 0.05, 0.12) - EAR_UP * Vector3.new(1, 0.05, 0.12):Dot(EAR_UP)).Unit
local EAR = CFrame.fromMatrix(Vector3.new(-0.64, 0.05, 0.02) - EAR_UP * 0.55 - EAR_IN * 0.2, EAR_UP:Cross(EAR_IN), EAR_UP, EAR_IN)
-- place le combiné, et ses pièces avec lui
local function hang(part, cf)
	part.CFrame = cf
	for _, c in part:GetChildren() do
		local at = c:GetAttribute("Suit")
		if at then c.CFrame = cf * at end
	end
end
Corps.hang = hang
-- lâché d'un coup : le bras revient, le combiné reste où il est
function Corps.dropPhone(char)
	if rigs[char] then rigs[char].phone = nil end
end
-- part : le combiné pris, ou nil pour le reposer
function Corps.phone(char, part)
	task.spawn(function()
		local rig = rigs[char]
		for _ = 1, 20 do
			if rig then break end
			task.wait(0.1)
			rig = rigs[char]
		end
		if not rig then return end
		if part then rig.phone, rig.phoneT = { part = part, on = true }, 0 elseif rig.phone then rig.phone.on = false end
	end)
end

-- rejoue l'impulsion du saut (saut depuis un mur)
function Corps.hop(char)
	if rigs[char] then rigs[char].wasAir = false end
end

-- la folie : de petits coups de tête, de plus en plus souvent. Un ressort très raide, frappé au hasard
local rng = Random.new()
local function twitch(rig, dt)
	local mad = 1 - (rig.char:GetAttribute("Sanity") or 100) / Cfg.Sanity.max
	local w = rig.tic
	if not w then
		w = { a = Vector3.zero, v = Vector3.zero, at = 0 }
		rig.tic = w
	end
	local from = Cfg.Sanity.twitch
	if mad > from then
		local k = (mad - from) / (1 - from)
		if w.at == 0 then w.at = rig.clock + rng:NextNumber(0.5, 4) end
		if rig.clock > w.at then
			local hard = (0.17 + 0.23 * k) * rng:NextNumber(0.6, 1.2) -- un petit tressaillement, pas une secousse
			local way = if rng:NextNumber() < 0.5 then -1 else 1
			w.v += Vector3.new(rng:NextNumber(-4, 5), way * rng:NextNumber(5, 13), way * rng:NextNumber(4, 13)) * hard
			w.at = rig.clock + (if rng:NextNumber() < 0.12 + 0.16 * k then rng:NextNumber(0.12, 0.26) else (18 - 11 * k) * rng:NextNumber(0.5, 1.5)) -- parfois deux ou trois de suite
		end
	else
		w.at = 0
	end
	for _ = 1, 2 do
		w.v += (w.a * -340 - w.v * 21) * dt / 2
		w.a += w.v * dt / 2
	end
	return w.a
end

local function step(rig, dt)
	local motors, root = rig.motors, rig.root
	dt = math.clamp(dt, 1 / 500, 0.1)
	local wand = rig.char:FindFirstChild("Wand")
	motors.Katana = wand and wand:FindFirstChild("WandJoint")

	-- ce que l'Animator joue en ce moment
	local action, best = nil, -1
	for name, t in rig.tracks do
		if not t.track.IsPlaying then
			rig.tracks[name] = nil
		elseif FADE[name] and Clips.Has(name) then
			if t.serial > best then action, best = { name = name, time = t.track.TimePosition, serial = t.serial }, t.serial end
		end
	end
	-- mort : chaque membre va là où la physique l'a mis
	if Coupe.of(rig.char) then
		local at, base = Coupe.step(rig.char, dt), root.CFrame
		local torso = at.Torso
		for joint, cf in at do
			local m = motors[joint]
			if m then m.Transform = m.C0:Inverse() * (if joint == "Torso" then base else torso):Inverse() * cf * m.C1 end
		end
		-- le grimoire reste sur le morceau où est la ceinture
		local cut, book = Coupe.of(rig.char).split.Torso, rig.char:FindFirstChild("BookBack")
		local tie = book and book:FindFirstChildOfClass("Weld")
		if tie then
			local hip = Cfg.Book.Hip
			local x = cut and (if hip.Y < cut.y then cut.low else cut.high)
			tie.C0 = if x then torso:Inverse() * x.part.CFrame * x.rel * hip else hip
		end
		return
	end
	-- mort debout ou par terre : aucune piste Roblox ne joue plus, la chute est faite ici. Effacé par Delere, il reste figé là où il en était
	local slain = rig.char:GetAttribute("Slain")
	if slain then
		rig.slain = if slain == "Dust" and (rig.slain or 0) < 0.12 then math.min((rig.slain or 0) + dt, 0.1) else (rig.slain or 0) + dt
		action = { name = "Slain", time = math.min(rig.slain, Clips.Get("Slain").Length), serial = 1e9 }
	end
	-- à terre : il tombe, rampe, puis se relève (gestes de Kagura, joués d'après l'attribut Down). Lifting : il aide quelqu'un
	if slain then
		rig.fell, rig.up, rig.lift = nil, nil, nil
	elseif rig.char:GetAttribute("Down") then
		rig.fell, rig.up, rig.lift = (rig.fell or if rig.clock < 0.3 then 2 else 0) + dt, nil, nil
		local lying = rig.fell > Clips.Get("Knockdown").Length
		action = { name = if lying then "Crawl" else "Knockdown", time = rig.fell, serial = if lying then 1e8 + 1 else 1e8 }
	else
		if rig.fell then rig.fell, rig.up = nil, 0 end
		if rig.up then
			rig.up += dt
			if rig.up < Clips.Get("GetUp").Length then action = { name = "GetUp", time = rig.up, serial = 1e8 + 2 } else rig.up = nil end
		end
		rig.lift = if rig.char:GetAttribute("Lifting") and not rig.up then (rig.lift or 0) + dt else nil
		if rig.lift then action = { name = "Revive", time = rig.lift, serial = 1e8 + 3 } end
	end
	local stance = rig.stance
	for name in STANCES do
		if rig.tracks[name] and (not rig.tracks[stance] or rig.tracks[name].serial > rig.tracks[stance].serial) then stance = name end
	end
	local fade
	if stance ~= rig.stance then
		fade = if rig.stance == "Combat" then 0.5 else 0.3
		rig.stance = stance
	end
	local current = action and action.name
	if action and action.serial ~= rig.last then
		fade = FADE[current]
	elseif not action and rig.last ~= 0 then
		fade = if rig.lastName == "Slide" then 0.34 elseif PLANTED[rig.lastName] then 0.26 else 0.32
	end
	if action and action.serial ~= rig.last then
		rig.noise = 1
		-- un geste repris en cours de route ne rejoue pas ses bruits déjà passés
		while NOISE[current] and NOISE[current][rig.noise] and NOISE[current][rig.noise][1] < action.time - 0.15 do rig.noise += 1 end
	end
	rig.last, rig.lastName = action and action.serial or 0, current
	local noises = NOISE[current]
	local noise = noises and noises[rig.noise]
	if noise and action.time >= noise[1] then
		rig.noise += 1
		if noise[3] then Son.Cue(noise[2], root) else Son.Play(noise[2], root) end
	end

	-- mouvement, dans le repère du personnage
	local velocity = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local flat = velocity * Vector3.new(1, 0, 1)
	local speed = flat.Magnitude
	local raw = airborne(rig)
	local inAir = raw and not (action and PLANTED[current])
	local moving = speed > 0.8
	rig.move, rig.moveV = glide(rig.move, rig.moveV, if moving then 1 else 0, if moving then 0.13 else 0.2, dt)
	rig.speed = approach(rig.speed, speed, 12, dt)
	rig.slow = approach(rig.slow, speed, 5, dt)
	if moving then rig.stride, rig.strideV = glide(rig.stride, rig.strideV, flat.Unit, 0.15, dt) end
	local direction = clampLength(rig.stride, 1)

	-- virages : le corps penche vers l'intérieur et suit avec un léger retard
	local look = root.CFrame.LookVector
	local rate = math.asin(math.clamp(rig.look:Cross(look).Y, -1, 1)) / dt
	rig.look = look
	rig.body = approach(math.clamp(rig.body - rate * dt * 0.7, -0.4, 0.4), 0, 8.5, dt)
	local bank = math.clamp(rate / 7, -1, 1) * math.min(speed / 10, 1)
	rig.turn = approach(rig.turn, bank, if math.abs(bank) > math.abs(rig.turn) then 8 else 4.5, dt)

	-- saut, chute, atterrissage : pas de roulade, les genoux et le dos encaissent
	local wasAir = rig.wasAir
	rig.wasAir = inAir
	rig.air = approach(rig.air, if inAir then 1 else 0, if inAir then 13 else 14, dt)
	if inAir then
		if not wasAir then
			rig.airTime, rig.falling = 0, if velocity.Y > 12 then 0 else 1
			rig.leap = if speed > 13 then "JumpRun" else "Jump"
			if velocity.Y > 12 then Son.Play("Jump", root) end
		end
		rig.airTime += dt
		rig.falling = approach(rig.falling, if velocity.Y < 2 or rig.airTime > 0.5 then 1 else 0, 7, dt)
	end
	if raw then
		rig.fallSpeed = -velocity.Y
	elseif rig.wasRaw and not (action and PLANTED[current]) then
		rig.dipV = -math.clamp(rig.fallSpeed / 6.5, 2.5, 17)
		if rig.fallSpeed > 14 then Son.Play(if rig.fallSpeed > 70 then "HeavyLand" else "Land", root) end
		if rig.fallSpeed > 40 then Son.Puff(root.Position - Vector3.new(0, 2.8, 0), Vector3.zero, math.clamp(rig.fallSpeed / 9, 4, 12)) end
	end
	rig.wasRaw = raw
	local steps = math.ceil(dt / 0.02)
	for _ = 1, steps do
		local h = dt / steps
		rig.dipV += (-120 * rig.dip - 17 * rig.dipV) * h
		rig.dip = math.max(rig.dip + rig.dipV * h, -0.85)
	end

	-- cadence
	rig.clock += dt
	local running = (rig.tracks.Sprint or rig.tracks.SprintFree) ~= nil and moving
	rig.sprint, rig.sprintV = glide(rig.sprint, rig.sprintV, if running then 1 else 0, 0.2, dt)
	local pace = rig.speed / 10
	local cadence = 1.12 * math.clamp(pace, 0.05, 2) ^ 0.62
	cadence += (2.05 * math.clamp(rig.speed / Cfg.Walk.sprint, 0.7, 1.4) ^ 0.5 - cadence) * rig.sprint
	local phase0 = rig.phase
	rig.phase = (rig.phase + dt * cadence * (if inAir then 0.15 else 1)) % 1
	if phase0 % 0.5 > rig.phase % 0.5 and rig.sprint > 0.6 and not inAir and not action then
		Son.Puff(root.Position - look * 0.6 - Vector3.new(0, 2.85, 0), -look, 2)
	end
	if (current == "WallRunLeft" or current == "WallRunRight" or current == "Climb") then -- un pied pousse sur le mur
		local clip = Clips.Get(current)
		local p = action.time / clip.Length % 0.5
		-- le chemin vraiment fait par les mains : immobile, il respire autour du même point et ne doit faire aucun bruit
		local gone = (p - (rig.wallP or p) + 0.25) % 0.5 - 0.25
		rig.wallP = p
		rig.wallD = (rig.wallD or 0.4) + gone
		if math.abs(rig.wallD) >= 0.5 then
			rig.wallD = 0
			Son.Play("StoneStep", root)
			if current ~= "Climb" then
				Son.Puff(root.CFrame:PointToWorldSpace(Vector3.new(if current == "WallRunRight" then 1.5 else -1.5, -2.2, 0.4)), -look, 2)
			end
		end
	else
		rig.wallP, rig.wallD = nil, nil
	end

	-- pose de base : repos <-> marche <-> course, puis saut et chute, ou le geste en cours
	local ground = if action and PLANTED[current] then 0 else rig.move
	local influence = if action and not ONE_ARM[current] then (if PLANTED[current] then 0 else 0.4) elseif stance == "Combat" then 0.45 else 1
	local idle, walk = Clips.Get(stance), Clips.Get(WALK[stance])
	local sprint = Clips.Get(if stance == "IdleFree" then "SprintFree" else "Sprint")
	local jump, fall = Clips.Get(rig.leap or "Jump"), Clips.Get("Fall")
	local doing = action and Clips.Get(current)
	local creep = current == "Crawl" and Clips.Get("Downed")
	if creep then
		rig.creep = ((rig.creep or 0) + dt * rig.speed / 3.6) % 1
		rig.creepW = approach(rig.creepW or 0, if speed > 0.6 then 1 else 0, 6, dt)
	end
	local pose = {}
	for _, joint in JOINTS do
		if not motors[joint] then continue end
		local frame = doing and sample(doing, joint, if doing.Loop then action.time % doing.Length else action.time)
		if creep and frame then frame = mix(sample(creep, joint, rig.clock % creep.Length), sample(doing, joint, rig.creep * doing.Length), rig.creepW) end
		local arm = ONE_ARM[current]
		local keep = if frame and arm and not arm[joint] then (if current == "Door" then 1 else math.max(rig.move, rig.air)) else 0
		if not frame or keep > 0 then
			local gesture = frame
			frame = mix(
				sample(idle, joint, rig.clock % idle.Length),
				mix(sample(walk, joint, rig.phase * walk.Length), sample(sprint, joint, rig.phase * sprint.Length), rig.sprint),
				ground)
			if rig.air > 0.01 then
				frame = mix(frame, mix(sample(jump, joint, rig.airTime), sample(fall, joint, rig.airTime % fall.Length), rig.falling), rig.air)
			end
			if gesture then frame = mix(gesture, frame, keep) end
		end
		pose[joint] = frame
	end

	-- torse : il tourne et penche avec la direction, pique au départ, se retient à l'arrêt, encaisse à l'atterrissage
	local reverse = math.clamp((0.45 - direction.Z) / 0.3, -1, 1)
	rig.yaw, rig.yawV = glide(rig.yaw, rig.yawV, -direction.X * reverse * math.rad(38) * ground * (if stance == "Combat" then 0 else 1), 0.12, dt)
	local yaw = (rig.yaw + math.rad(3) * rig.turn + rig.body) * influence
	local free = if action and PLANTED[current] then 0 else 1
	local pitch = ((-direction.Z - 1) * 5 * ground + 7 * math.clamp((speed - rig.slow) / 14, -1, 1)) * influence + rig.dip * -30 * free
	local tilt = (-3.5 * direction.X * ground + (4.5 + 3 * rig.sprint) * rig.turn) * influence
	-- glissade : il se couche dans le virage, tourne les épaules, et le sol le secoue un peu
	rig.steer = approach(rig.steer or 0, if current == "Slide" then math.clamp(rate / 0.7, -1, 1) else 0, 6, dt)
	if current == "Slide" then
		tilt += 0.6 * math.sin(rig.clock * 31)
		pitch += 0.8 * math.sin(rig.clock * 23)
	end
	-- clash : le corps tire avec les fils
	local pull = if rig.char:GetAttribute("Clash") then rig.char:GetAttribute("PullLocal") or rig.char:GetAttribute("Pull") or 0 else 0
	rig.pull, rig.pullV = glide(rig.pull or 0, rig.pullV or 0, pull, 0.12, dt)
	tilt -= 7 * rig.pull
	yaw -= math.rad(20) * rig.pull
	tilt += 15 * rig.steer
	yaw += math.rad(12) * rig.steer
	-- en vol : le balai pique, se cabre et se couche dans les virages ; le corps suit d'un bloc
	if current == "BroomRide" then
		local climb = if speed + math.abs(velocity.Y) > 6 then math.atan2(velocity.Y, math.max(speed, 14)) else 0
		rig.flyP = approach(rig.flyP or 0, -math.deg(climb) * 0.8, 5, dt)
		rig.flyR = approach(rig.flyR or 0, math.clamp(rate / 2.4, -1, 1) * 34, 4, dt)
		pitch, tilt, yaw = rig.flyP, rig.flyR, 0
	else
		rig.flyP, rig.flyR = 0, 0
	end
	local lean = CFrame.Angles(-math.rad(pitch), 0, 0) * CFrame.Angles(0, 0, math.rad(tilt)) * CFrame.Angles(0, yaw, 0)
	rig.lean, rig.seat = lean, nil
	local rootMotor, neck = motors.Torso, motors.Head
	local torso = rootMotor.C0.Rotation * pose.Torso * rootMotor.C1.Rotation:Inverse()
	local body = CFrame.new(torso.Position + Vector3.new(0, rig.dip * free, 0)) * lean * torso.Rotation
	rig.seat = body.Position
	pose.Torso = rootMotor.C0.Rotation:Inverse() * body * rootMotor.C1.Rotation

	-- inertie des bras : ils traînent au départ, dépassent un peu à l'arrêt, flottent dans les sauts
	rig.drift = approach(rig.drift, velocity, 6.5, dt)
	local heave = clampLength(velocity - rig.drift, 22)
	for _ = 1, steps do
		local h = dt / steps
		rig.lagV += ((heave - rig.lag) * 120 - rig.lagV * 14) * h
		rig.lag += rig.lagV * h
	end
	rig.lagW = approach(rig.lagW, if action then ARM_LAG[current] or 0 elseif stance == "Combat" then 0.02 else 0.12, 14, dt) -- en stance, les bras restent fermes
	local lag = clampLength(rig.lag, 34) * math.rad(0.95) * rig.lagW
	local sway = math.sin(rig.phase * 2 * PI) * math.rad(2.2) * ground * (if stance == "Combat" and not action then 1 else 0) -- en stance : un seul petit balancement par pas
	for side, joint in { [1] = "Right Arm", [-1] = "Left Arm" } do
		local shoulder = motors[joint].C0.Rotation
		pose[joint] = shoulder:Inverse() * CFrame.Angles(lag.Z + side * sway, 0, -lag.X + side * (-0.7 * lag.Y - rig.dip * 0.35 * free) + 0.05 * rig.turn * rig.lagW) * shoulder * pose[joint]
	end

	-- la tête continue de regarder devant, et regarde un peu dans le virage
	local head = (torso * neck.C0 * pose.Head * neck.C1.Rotation:Inverse()).Rotation
	local base = body * neck.C0
	local tic = twitch(rig, dt)
	pose.Head = base:Inverse() * CFrame.new(base.Position) * CFrame.Angles(tic.X, yaw * 0.3 + 0.2 * rig.turn * influence + tic.Y, tic.Z) * head * neck.C1.Rotation

	-- jambes
	rig.guard = approach(rig.guard, if stance == "Combat" and rig.sprint < 0.5 then 1 else 0, 9, dt)
	if direction.Magnitude > 0.2 then
		local diff = wrap(math.atan2(-direction.X, -direction.Z) - HIPS)
		if rig.back then
			if math.abs(diff) < math.rad(75) then rig.back = false end
		elseif math.abs(diff) > math.rad(110) then
			rig.back = true
		end
		if rig.back then diff = wrap(diff + PI) end
		rig.feet += math.clamp(wrap(HIPS + diff * 0.65 - rig.feet) * (1 - math.exp(-12 * dt)), -6.5 * dt, 6.5 * dt) -- jamais plus vite qu'un vrai pas de côté
	end
	local legs = ground * (1 - rig.air)
	local amplitude = 1.08 * math.clamp(pace, 0.1, 1.3) ^ 0.5
	local follow = Vector3.new(torso.X, 0, torso.Z) * 0.8
	for side, joint in { [1] = "Right Leg", [-1] = "Left Leg" } do
		if FREE_LEGS[current] then continue end
		local motor = motors[joint]
		local foot = torso * motor.C0 * pose[joint] * motor.C1:Inverse() * CFrame.new(0, -1, 0)
		local facing = foot.LookVector
		foot = solveShin(body, foot.Position, side, math.atan2(-facing.X, -facing.Z), if action and PLANTED[current] then 1 else 0.6)
		if legs > 0.01 then
			local p = (rig.phase + (if side == 1 then 0 else 0.5)) % 1
			local walking = solveShin(body, walkFoot(side, p, direction, rig.yaw, amplitude) + follow, side, rig.yaw, 0.7)
			if rig.guard > 0.01 then
				walking = walking:Lerp(solveShin(body, guardFoot(side, p, direction, rig.speed), side, rig.feet, 0.6), rig.guard)
			end
			if rig.sprint > 0.01 then walking = walking:Lerp(runLeg(body, side, p, rig.yaw), rig.sprint) end
			foot = foot:Lerp(walking, legs)
		end
		pose[joint] = (body * motor.C0):Inverse() * foot * CFrame.new(0, 1, 0) * motor.C1
	end

	-- transition : on part de la pose ET de la vitesse actuelles, puis l'écart se résorbe
	if fade then
		rig.omega = 4.6 / fade
		for joint, frame in pose do
			local now, before = rig.out[joint], rig.before[joint]
			if now and before then
				local inverse = frame:Inverse()
				local gap, old = inverse * now, inverse * before
				rig.offsets[joint] = {
					p = gap.Position, r = toVector(gap),
					pv = clampLength((gap.Position - old.Position) / rig.dt, 10), rv = clampLength(toVector(old:Inverse() * gap) / rig.dt, 16),
				}
			end
		end
	end
	local omega = rig.omega
	local decay = math.exp(-omega * dt)
	for joint, o in rig.offsets do
		if not pose[joint] then
			rig.offsets[joint] = nil
			continue
		end
		local p, r = o.pv + o.p * omega, o.rv + o.r * omega
		o.p, o.pv = (o.p + p * dt) * decay, (o.pv - p * omega * dt) * decay
		o.r, o.rv = (o.r + r * dt) * decay, (o.rv - r * omega * dt) * decay
		pose[joint] *= CFrame.new(o.p) * fromVector(o.r)
		if o.p.Magnitude < 0.002 and o.r.Magnitude < 0.002 and o.rv.Magnitude < 0.02 then rig.offsets[joint] = nil end
	end

	-- le grimoire : à la ceinture, puis dans la main gauche. Il s'ouvre et se ferme avec le geste
	local book = rig.char:FindFirstChild("BookBack")
	local tie = book and book:FindFirstChildOfClass("Weld")
	if tie and pose["Left Arm"] then
		local B, t = Cfg.Book, action and action.time or 0
		local held, open, cut = 0, 0, false
		if current == "BookOpen" then
			held, open = ramp(0.25, 0.36, t), ramp(0.68, 0.95, t)
		elseif current == "BookRead" then
			held, open = 1, 1
		elseif current == "BookClose" then
			held, open = 1 - ramp(0.52, 0.62, t), 1 - ramp(0.06, 0.3, t)
		else -- geste interrompu : il retourne vite à sa place
			held, open, cut = approach(rig.held or 0, 0, 12, dt), approach(rig.open or 0, 0, 16, dt), true
			if held < 0.005 then held, open = 0, 0 end
		end
		rig.held, rig.open = held, open
		-- la baguette passe à la hanche le temps de la lecture : les deux mains sont libres
		local stash = AWAY[current] or current == "BookRead" or (current == "BookOpen" and t > 0.2) or (current == "BookClose" and t < 0.7)
		local hip = rig.char:FindFirstChild("WandHip")
		if stash ~= (rig.stash or false) and wand and hip then
			rig.stash = stash
			if stash and wand.Transparency == 0 then
				rig.stashed, wand.Transparency, hip.Transparency = true, 1, 0
			elseif rig.stashed and not stash then
				rig.stashed, wand.Transparency, hip.Transparency = nil, 0, 1
			end
		end
		local at = B.Hip
		local coat = rig.char:GetAttribute("Coat")
		local depth = (if coat then B.coat[coat] or 0.2 else 0) + (if rig.char:GetAttribute("Female") then B.female else 0)
		if depth ~= 0 then at = CFrame.new(0, 0, depth) * at end
		if held > 0 then
			local motor = motors["Left Arm"]
			at = at:Lerp(motor.C0 * pose["Left Arm"] * motor.C1:Inverse() * B.Grip, held)
			if cut then at = CFrame.new(-2.4 * held * (1 - held), 0, 0) * at end -- par le côté, jamais à travers le corps
		end
		tie.C0 = at
		if open ~= rig.opened then
			rig.opened = open
			local a, back = math.rad(B.angle) * open, book:GetAttribute("Offset"):Inverse()
			local front, spine, strap = rig.char:FindFirstChild("BookFront"), rig.char:FindFirstChild("BookSpine"), rig.char:FindFirstChild("BookStrap")
			if front and spine and strap then
				front:FindFirstChildOfClass("Weld").C0 = back * CFrame.Angles(0, -a, 0)
				spine:FindFirstChildOfClass("Weld").C0 = back * CFrame.Angles(0, -a / 2, 0) * CFrame.new(-B.thick / 2 * a / PI, 0, 0)
				strap.Transparency = if open > 0.02 then 1 else 0
			end
		end
	end

	-- la carte : les deux mains la déplient, puis la baguette sort de l'étui pour la réveiller
	local mapping = current == "MapOpen" or current == "MapRead" or current == "MapClose"
	if mapping or rig.map then MapProp.step(rig, mapping and current or nil, action and action.time or 0) end
	if mapping and rig.map and wand and wand.Transparency < 1 and motors.Katana and pose.Katana and pose["Right Arm"] and pose["Left Arm"] then
		-- la pointe se pose sur le papier et ne le traverse jamais, quelle que soit la longueur de la baguette
		local R, L = motors["Right Arm"], motors["Left Arm"]
		local right, left = R.C0 * pose["Right Arm"] * R.C1:Inverse(), L.C0 * pose["Left Arm"] * L.C1:Inverse()
		right = MapProp.lift(left, right, right * motors.Katana.C0 * pose.Katana, R.C0.Position, current, action.time)
		pose["Right Arm"] = R.C0:Inverse() * right * R.C1
		local held = right * motors.Katana.C0 * pose.Katana
		local fixed = MapProp.touch(left, held, wand, current, action.time)
		if fixed then pose.Katana = (right * motors.Katana.C0):Inverse() * fixed end
	end
	local thigh = rig.char:FindFirstChild("WandHip")
	if wand and thigh and (mapping or rig.mapWand) then
		if mapping and not rig.mapWand and (wand.Transparency == 0 or thigh.Transparency == 0) then
			rig.mapWand = if wand.Transparency == 0 then "hand" else "hip"
		end
		if rig.mapWand then
			local t = action and action.time or 0
			local hold = rig.mapWand == "hand"
			if current == "MapOpen" then
				hold = t > 1.54 or (hold and t < 0.2)
			elseif current == "MapRead" then
				hold = true
			elseif current == "MapClose" then
				hold = hold or t < 0.66
			else
				rig.mapWand = nil
			end
			wand.Transparency, thigh.Transparency = if hold then 0 else 1, if hold then 1 else 0
		end
	end

	-- Lumos : hors du combat, il porte sa baguette levée devant lui, comme une lampe
	local lit = rig.char:GetAttribute("Lumos") and not action and stance ~= "Combat" and wand and wand.Transparency == 0
	rig.lamp, rig.lampV = glide(rig.lamp or 0, rig.lampV or 0, if lit then 1 - 0.55 * rig.sprint else 0, 0.22, dt)
	if rig.lamp > 0.004 and pose["Right Arm"] and pose.Katana then
		local motor = motors["Right Arm"]
		local bob = math.sin(rig.phase * 4 * PI) * 0.03 * ground + math.sin(rig.clock * 1.5) * 0.015
		local arm = CFrame.new(1.42, 0.5, 0) * CFrame.Angles(math.rad(62) + bob, math.rad(6), math.rad(-4)) * CFrame.new(0.05, -0.5, 0)
		pose["Right Arm"] = pose["Right Arm"]:Lerp(motor.C0:Inverse() * arm * motor.C1, rig.lamp)
		pose.Katana = pose.Katana:Lerp(CFrame.identity, rig.lamp)
	end

	-- le téléphone : la main va au combiné, puis le porte à l'oreille (et l'inverse pour raccrocher)
	local phone = rig.phone
	if phone and pose["Left Arm"] then
		rig.phoneT = math.clamp((rig.phoneT or 0) + (if phone.on then dt else -dt * 1.3), 0, 0.8)
		local t = rig.phoneT
		local reach, up = ramp(0, 0.3, t), ramp(0.32, 0.8, t)
		local rootAt = root.CFrame * rootMotor.C0 * pose.Torso * rootMotor.C1:Inverse()
		local neckAt = rootAt * neck.C0 * pose.Head * neck.C1:Inverse()
		local rest = phone.part:GetAttribute("Repos")
		local held = rest:Lerp(neckAt * EAR * (phone.part:GetAttribute("Milieu") or CFrame.identity), up) + Vector3.new(0, 0.12 * math.sin(PI * up), 0)
		hang(phone.part, held)
		local shoulder = Vector3.new(-1.4, 0.55, -0.05):Lerp(Vector3.new(-1.52, 0.44, 0.1), up) -- le coude s'écarte, la main reste sur le manche
		local goal = rootAt:PointToObjectSpace((held * CFrame.new(0, -0.05, -0.1)).Position)
		local way = (goal - shoulder).Unit
		local axis = Vector3.new(0, -1, 0):Cross(way)
		local turn = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(-way.Y, -1, 1)))
		local arm = CFrame.new(shoulder + way * 0.5) * turn
		local motor = motors["Left Arm"]
		pose["Left Arm"] = pose["Left Arm"]:Lerp(motor.C0:Inverse() * arm * motor.C1, reach)
		if t <= 0 and not phone.on then
			hang(phone.part, rest)
			rig.phone = nil
		end
	end

	rig.before, rig.out, rig.dt = rig.out, pose, dt
	for joint, frame in pose do motors[joint].Transform = frame end
end

CollectionService:GetInstanceAddedSignal("Fighter"):Connect(add)
for _, c in CollectionService:GetTagged("Fighter") do task.spawn(add, c) end
RunService.PreSimulation:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, rig in rigs do
		if rig.root.Parent and (rig.hum.Health > 0 or rig.char:GetAttribute("Slain")) and not rig.hum.Sit and (rig.root.Position - eye).Magnitude < 170 then step(rig, dt) end
	end
end)

return Corps
