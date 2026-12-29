-- Le marchand de baguettes de The Wanders, derrière son comptoir.
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Looks = require(WZ:WaitForChild("Looks"))
local Cfg = require(WZ:WaitForChild("Config"))
local shop = workspace:WaitForChild("Quartier"):WaitForChild("Batiments"):WaitForChild("The Wanders")

local man = WZ.Mannequin:Clone()
man.Name = "Shopkeeper"
local origin = shop:GetAttribute("Origine")
man:PivotTo(origin * CFrame.new(-4.6, 4.45, -2.75) * CFrame.Angles(0, math.rad(-90), 0))
man.HumanoidRootPart.Anchored = true
man.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
man.Humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
man.Parent = workspace
Looks.apply(man, { Body = 1, Eyes = 10, Brows = 2, Nose = 5, Mouth = 4, Hair = 3, Glasses = 2, Outfit = 3, Coat = 2, Skin = 2, HairColor = 9, EyeColor = 1 })
local idle = Instance.new("Animation")
idle.AnimationId = Cfg.Anims.IdleFree
man.Humanoid.Animator:LoadAnimation(idle):Play()

-- le comptoir est entre les deux : l'invite est posée sur le bord côté client
local spot = Instance.new("Attachment")
spot.Name = "Counter"
spot.WorldCFrame = origin * CFrame.new(-0.4, 4.5, -3.9)
spot.Parent = workspace.Terrain
local ask = Instance.new("ProximityPrompt")
ask.Name = "WandPrompt"
ask.Style = Enum.ProximityPromptStyle.Custom
ask.KeyboardKeyCode, ask.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonL1
ask.MaxActivationDistance, ask.RequiresLineOfSight = 9, false
ask.Parent = spot
