-- Les bancs du parc : trois places chacun. Assis, on reprend ses esprits (CombatServer rend la santé mentale).
local CS = game:GetService("CollectionService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Remote = WZ:WaitForChild("Seat")
local PLACES = { 0, -2.05, 2.05 }
local POSES = { "SitA", "SitB", "SitC" }
local taken = {} -- [personnage] = { banc, place, repère }

local function rise(char)
	local t = taken[char]
	if not t then return end
	taken[char] = nil
	t.bench[t.i] = nil
	if char:GetAttribute("Sit") then char:SetAttribute("Sit", nil) end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = t.at * CFrame.new(0, 0.05, -1.35)
		root.Anchored = false
	end
end
local function sit(char, bench, cf)
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if taken[char] or not root or not hum or hum.Health <= 0 or hum.PlatformStand then return end
	for _, a in { "Broom", "Smoke", "Clash", "Agony", "Sit" } do if char:GetAttribute(a) then return end end
	local x = cf:PointToObjectSpace(root.Position).X
	local best, gap
	for i, p in PLACES do
		if (not bench[i] or not bench[i].Parent) and (not gap or math.abs(p - x) < gap) then best, gap = i, math.abs(p - x) end
	end
	if not best then return end
	bench[best] = char
	local at = cf * CFrame.new(PLACES[best], 3, -0.75)
	taken[char] = { bench = bench, i = best, at = at }
	root.Anchored = true
	root.CFrame = at
	char:SetAttribute("Sit", POSES[math.random(#POSES)])
	local link
	link = char:GetAttributeChangedSignal("Sit"):Connect(function() -- touché par un sort, ou relevé
		if not char:GetAttribute("Sit") then
			link:Disconnect()
			rise(char)
		end
	end)
	hum.Died:Once(function() rise(char) end)
	char.Destroying:Once(function()
		if taken[char] then
			taken[char] = nil
			bench[best] = nil
		end
	end)
end
local function set(model)
	local cf = model:GetAttribute("Origine")
	if not cf then return end
	local bench = {}
	local a = Instance.new("Attachment")
	a.Name, a.Parent = "Place", model:FindFirstChildWhichIsA("BasePart")
	a.WorldCFrame = cf * CFrame.new(0, 2.6, -0.8)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.KeyboardKeyCode, p.GamepadKeyCode = "Sit", "Bench", Enum.KeyCode.F, Enum.KeyCode.ButtonX
	p.MaxActivationDistance, p.RequiresLineOfSight, p.HoldDuration, p.Parent = 5.5, false, 0, a
	p.Triggered:Connect(function(player)
		if player.Character then sit(player.Character, bench, cf) end
	end)
end
for _, m in CS:GetTagged("Banc") do set(m) end
CS:GetInstanceAddedSignal("Banc"):Connect(set)
Remote.OnServerEvent:Connect(function(player)
	if player.Character then rise(player.Character) end
end)
