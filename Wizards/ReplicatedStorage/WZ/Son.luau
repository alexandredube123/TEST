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
local Debris = game:GetService("Debris")
local Son = {}

function Son.Play(name, at, loud)
	local bank = BANK[name]
	if not bank or (workspace.CurrentCamera.CFrame.Position - at.Position).Magnitude > 85 then return end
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
