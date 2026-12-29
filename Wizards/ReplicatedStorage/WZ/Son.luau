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
-- les sons choisis pour le jeu : { numéro, volume, départ, durée }. Volumes réglés en mesurant chaque son : ils étaient très inégaux
local CUE = {
	Shot = { 9125640290, 0.43 }, -- un sort part
	Land = { 74283879394082, 1.5 }, -- il touche un ennemi
	ExarmoHit = { 9116406610, 0.46 },
	SectumHit = { 113792860184500, 0.13 },
	Parry = { 87337078478980, 0.09 }, -- sort paré : doux
	Draw = { 133331985238497, 0.12 }, Sheathe = { 107041805581188, 2.4 },
	BookTake = { 9113549440, 0.75, 0.36, 0.53 }, BookOpen = { 95995953662374, 0.77, 0.28, 0.4 }, BookClose = { 7244593699, 0.2, 0.1, 0.32 }, Page = { 128266063262896, 0.7, 0.34, 0.86 },
	Dodge = { 127183292018512, 0.36, 0.06, 0.69 }, Roll = { 95346889229417, 0.27, 0.1, 0.6 },
	SmokeIn = { 111572531250827, 0.6, 0.3, 2.9 },
	MapTap = { 89080325844438, 0.3, 17.73, 1.4 }, -- la baguette touche le papier, l'encre apparaît
	-- le téléphone : fabriqués pour le jeu, un seul fichier
	PhoneRing = { 130636716486316, 0.35, 0, 3 }, PhoneTone = { 130636716486316, 0.1, 3.25, 2 }, PhoneLift = { 130636716486316, 0.4, 5.5, 0.3 }, PhoneDrop = { 130636716486316, 0.5, 6.05, 0.32 }, PhoneTurn = { 130636716486316, 0.25, 6.62, 0.42 }, PhoneBack = { 130636716486316, 0.25, 7.29, 0.62 },
	PhoneSuck = { 85656298768325, 0.7, 3.2, 1.35 }, PhoneSpit = { 85656298768325, 0.7, 5, 0.8 }, -- aspiré, recraché
	LevelUp = { 77566342592571, 0.6 }, -- pour plus tard : monter de niveau
	-- fabriqués pour le jeu, tous les deux dans le même fichier
	CrucioHold = { 89080325844438, 0.35, 5.44, 2 }, WandBond = { 89080325844438, 0.6, 17.73, 2.1 },
}
for d = 0, 9 do CUE["PhoneKey" .. d] = { 85656298768325, 0.28, d * 0.3, 0.2 } end -- les touches
-- le fouet de la baguette dans l'air
BANK.Swing = { { 9114164480, 0.3, 1.05, 0, 0.45 }, { 9119738189, 0.25, 0.95, 0, 0.45 }, { 9119740203, 0.25, 0.95, 0, 0.45 } }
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
	s.SoundId, s.Volume = "rbxassetid://" .. string.format("%d", c[1]), c[2] * (loud or 1)
	s.PlaybackSpeed = (pitch or 1) * (0.97 + math.random() * 0.06)
	if c[3] then s.PlaybackRegionsEnabled, s.PlaybackRegion = true, NumberRange.new(c[3], c[3] + c[4]) end
	s:Play()
	Debris:AddItem(if typeof(at) == "Vector3" then s.Parent else s, (c[4] or 4) + 0.6)
end
-- son tenu (Crucio) : tourne en boucle jusqu'à ce que la fonction rendue soit appelée
function Son.Hold(name, at)
	local c = CUE[name]
	local s = make(at)
	s.SoundId, s.Volume, s.Looped = "rbxassetid://" .. string.format("%d", c[1]), 0, true
	s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion = true, NumberRange.new(c[3], c[3] + c[4]), NumberRange.new(c[3], c[3] + c[4])
	s:Play()
	game:GetService("TweenService"):Create(s, TweenInfo.new(0.12), { Volume = c[2] }):Play()
	return function()
		game:GetService("TweenService"):Create(s, TweenInfo.new(0.18), { Volume = 0 }):Play()
		Debris:AddItem(s, 0.25)
	end
end
task.spawn(function() -- prêts avant le premier sort
	local l = {}
	for _, c in CUE do table.insert(l, "rbxassetid://" .. string.format("%d", c[1])) end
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
