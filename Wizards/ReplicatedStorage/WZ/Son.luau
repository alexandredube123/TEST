-- Petits sons et poussière du déplacement (les mêmes que Kagura)
local BANK = {
	StoneStep = { { 9118685591, 0.9, 1.4, 0, 0.18 }, { 9118686853, 1.2, 1.4, 0, 0.18 } },
	Jump = { { 9114369930, 0.22, 1.4, 0, 0.24 } },
	Land = { { 9113469292, 0.22, 1.1, 0.19, 0.45 } },
	HeavyLand = { { 9113469292, 0.6, 0.86, 0.19, 0.9 } },
	Slide = { { 9125380604, 3, 1.08, 1.42, 0.75 } },
	Vault = { { 9118685591, 1.4, 1.25, 0, 0.4 } },
	Mantle = { { 9118686853, 1.8, 1.15, 0, 0.4 } },
}
-- magie, baguette, livre, fumée : tous dans un seul fichier audio, fabriqué pour le jeu. { début, fin, volume, hauteur au hasard (+/-), portée }
local SHEET = "rbxassetid://89080325844438"
local CUE = {
	Bolt1 = { 0.25, 0.67, 0.55 },
	Bolt2 = { 0.92, 1.34, 0.55 },
	Bolt3 = { 1.59, 2.01, 0.55 },
	Bolt4 = { 2.26, 2.68, 0.7 },
	Exarmo = { 2.93, 3.89, 0.9 },
	Crucio = { 4.14, 5.19, 0.85 },
	CrucioHold = { 5.44, 7.44, 0.5 },
	Sectumsempra = { 7.69, 8.39, 0.9 },
	Hit = { 8.64, 8.98, 0.7 },
	HeavyHit = { 9.23, 9.93, 0.9 },
	Parry = { 10.18, 11.08, 0.9 },
	SmokeIn = { 11.33, 12.15, 0.8 },
	SmokeOut = { 12.4, 13.2, 0.8 },
	Draw = { 13.45, 13.89, 0.55 },
	Sheathe = { 14.14, 14.58, 0.55 },
	BookOpen = { 14.83, 15.53, 0.6 },
	BookClose = { 15.78, 16.29, 0.6 },
	Disarm = { 16.54, 17.48, 0.8 },
	WandBond = { 17.73, 19.83, 0.7 },
	Tick = { 20.08, 20.31, 0.4 },
}
-- le fouet de la baguette dans l'air (Pro Sound Effects, bibliothèque de Roblox)
BANK.Swing = { { 9114164480, 0.5, 1.05, 0, 0.45 }, { 9119738189, 0.4, 0.95, 0, 0.45 }, { 9119740203, 0.4, 0.95, 0, 0.45 } }
BANK.Page = { { 9118835637, 0.55, 1.1, 0, 1.2 }, { 9118835414, 0.55, 1.15, 0, 1.2 } }
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")
local Son = {}

-- un personnage changé en fumée ne fait plus aucun bruit de pas, de saut ou de réception
local function smoky(at)
	local char = at.Parent
	return char ~= nil and (char:GetAttribute("Smoke") or char:GetAttribute("SmokeLocal"))
end

local function make(at)
	local s = Instance.new("Sound")
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 10, 110
	if typeof(at) == "Vector3" then -- un endroit dans l'air : un point d'attache, jeté ensuite
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = workspace.Terrain
		s.Parent = a
	else
		s.Parent = at
	end
	return s
end

-- at : une pièce, ou un point dans le monde
function Son.Cue(name, at, loud, pitch)
	local c = CUE[name]
	local where = if typeof(at) == "Vector3" then at else at.Position
	if not c or (workspace.CurrentCamera.CFrame.Position - where).Magnitude > 110 then return end
	local s = make(at)
	s.SoundId, s.Volume = SHEET, c[3] * (loud or 1)
	s.PlaybackSpeed = (pitch or 1) * (1 + (math.random() * 2 - 1) * (c[4] or 0.04))
	s.PlaybackRegionsEnabled, s.PlaybackRegion = true, NumberRange.new(c[1], c[2])
	s:Play()
	Debris:AddItem(if typeof(at) == "Vector3" then s.Parent else s, (c[2] - c[1]) / s.PlaybackSpeed + 0.6)
end
-- son tenu (Crucio) : tourne en boucle jusqu'à ce que la fonction rendue soit appelée
function Son.Hold(name, at)
	local c = CUE[name]
	local s = make(at)
	s.SoundId, s.Volume, s.Looped = SHEET, 0, true
	s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, NumberRange.new(c[1], c[2]), NumberRange.new(c[1], c[2])
	s:Play()
	game:GetService("TweenService"):Create(s, TweenInfo.new(0.12), { Volume = c[3] }):Play()
	return function()
		game:GetService("TweenService"):Create(s, TweenInfo.new(0.18), { Volume = 0 }):Play()
		Debris:AddItem(s, 0.25)
	end
end
task.spawn(function() -- prêts avant le premier sort
	local l = { SHEET }
	for _, bank in BANK do for _, b in bank do table.insert(l, "rbxassetid://" .. b[1]) end end
	local sounds = {}
	for i, x in l do
		sounds[i] = Instance.new("Sound")
		sounds[i].SoundId = x
	end
	ContentProvider:PreloadAsync(sounds)
	for _, x in sounds do x:Destroy() end
end)

function Son.Play(name, at, loud)
	local bank = BANK[name]
	if not bank or smoky(at) or (workspace.CurrentCamera.CFrame.Position - at.Position).Magnitude > 85 then return end
	local b = bank[math.random(#bank)]
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = "rbxassetid://" .. b[1], b[2] * (loud or 1), b[3] * (0.95 + math.random() * 0.1)
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 9, 85
	s.Parent = at
	s.TimePosition = b[4]
	s:Play()
	task.delay(b[5], function()
		for i = 3, 0, -1 do
			s.Volume *= i / 4
			task.wait(0.02)
		end
		s:Destroy()
	end)
end

function Son.Puff(position, direction, count)
	local a = Instance.new("Attachment")
	a.WorldPosition = position
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(150, 144, 134))
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.35, 0.6), NumberRange.new(1, 3), Vector2.new(70, 70)
	e.Rotation, e.RotSpeed, e.Drag = NumberRange.new(0, 360), NumberRange.new(-60, 60), 3
	e.Acceleration = direction * 4 + Vector3.new(0, 1.5, 0)
	e.Enabled = false
	e.Parent = a
	e:Emit(math.floor(count))
	Debris:AddItem(a, 0.8)
end

return Son
