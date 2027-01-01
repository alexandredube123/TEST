-- Les passants du quartier : des moldus qui se promènent sur les trottoirs. Ils ne savent rien de la magie : touchés, ils s'enfuient en courant.
-- Trottoirs : la liste des points où ils peuvent marcher, et ceux qui se suivent (vérifiés dans la vraie carte, rien ne les bloque).
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Cfg = require(WZ:WaitForChild("Config"))
local Looks = require(WZ:WaitForChild("Looks"))
local Walks = require(script:WaitForChild("Trottoirs"))
local COUNT = 8
local FEMALE = 2 -- numéro de « Female » dans Looks.Lists.Body
local rng = Random.new()
local box = Instance.new("Folder")
box.Name, box.Parent = "Passants", workspace
-- deux passants se croisent sans se bloquer
local Physics = game:GetService("PhysicsService")
Physics:RegisterCollisionGroup("Passants")
Physics:CollisionGroupSetCollidable("Passants", "Passants", false)

local nodes, links = {}, {}
for i, p in Walks.points do nodes[i], links[i] = Vector3.new(p[1], p[2], p[3]), {} end
for _, l in Walks.links do
	table.insert(links[l[1]], l[2])
	table.insert(links[l[2]], l[1])
end

local function dressed()
	local look = Looks.random()
	-- des gens ordinaires : pas de vêtement déchiré, et une coupe qui va avec le corps
	look.Hair = if look.Body == FEMALE then rng:NextInteger(6, 8) else rng:NextInteger(1, 5)
	if rng:NextNumber() < 0.6 then look.Glasses = 1 end
	return look
end
local people = {}
local function far(at) -- pas à côté d'un joueur, ni d'un autre passant
	for _, p in game:GetService("Players"):GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - at).Magnitude < 45 then return false end
	end
	for _, o in people do
		if o.Parent and (o:GetPivot().Position - at).Magnitude < 40 then return false end
	end
	return true
end
local function pick()
	for _ = 1, 40 do
		local i = rng:NextInteger(1, #nodes)
		if #links[i] > 0 and far(nodes[i]) then return i end
	end
	return rng:NextInteger(1, #nodes)
end

local function live(slot)
	local rig = ServerStorage:WaitForChild("Moldu"):Clone()
	local hum, root = rig.Humanoid, rig.HumanoidRootPart
	rig.Name = "Passant"
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.WalkSpeed, hum.MaxHealth, hum.Health = rng:NextNumber(5.4, 7.4), 100, 100
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = "Passants" end
	end
	local at, before = pick(), nil
	rig:PivotTo(CFrame.new(nodes[at] + Vector3.new(0, 3.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0))
	rig.Parent = box
	people[slot] = rig
	Looks.apply(rig, dressed())
	root:SetNetworkOwner(nil)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local function track(name)
		local a = Instance.new("Animation")
		a.AnimationId = Cfg.Anims[name]
		return animator:LoadAnimation(a)
	end
	local idle, hits, agony = track("IdleFree"), { track("Hit"), track("Hit2") }, track("Agony")
	idle:Play()
	CollectionService:AddTag(rig, "Muggle")

	local alive, scared, held = true, 0, false
	local back -- il revient sur ses pas
	rig:GetAttributeChangedSignal("Reacted"):Connect(function()
		local kind = rig:GetAttribute("React")
		if rig:GetAttribute("Down") then return end
		held = kind == "Agony"
		if held then agony:Play(0.05) else agony:Stop(0.1) end
		if kind and not held then hits[rng:NextInteger(1, 2)]:Play(0.05) end
		scared = os.clock() + 9
		if kind then hum:MoveTo(root.Position) end
	end)
	-- mis à terre : il ne marche plus ; relevé, il s'enfuit
	rig:GetAttributeChangedSignal("Down"):Connect(function()
		held = rig:GetAttribute("Down") ~= nil
		agony:Stop(0.1)
		hum:MoveTo(root.Position)
		scared = os.clock() + (if held then 20 else 9.5)
	end)
	hum.Died:Once(function() alive = false end)

	while alive and rig.Parent do
		local flee = os.clock() < scared
		if held or flee and scared - os.clock() > 8.4 then -- il encaisse
			task.wait(0.1)
			continue
		end
		-- la suite du trottoir, sans faire demi-tour s'il peut l'éviter. Effrayé, il prend le chemin qui l'éloigne du joueur le plus proche
		local choice, best = nil, -math.huge
		local danger
		if flee then
			for _, p in game:GetService("Players"):GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r and (not danger or (r.Position - root.Position).Magnitude < (danger - root.Position).Magnitude) then danger = r.Position end
			end
		end
		for _, n in links[at] do
			local score = rng:NextNumber()
			if n == before then score -= 3 end
			if (nodes[n] - nodes[at]).Magnitude > 9 then score -= 0.75 end -- traverser la rue : de temps en temps seulement
			if danger then score = (nodes[n] - danger).Magnitude end
			if score > best then choice, best = n, score end
		end
		choice, back = back or choice, nil
		if not choice then break end
		before, at = at, choice
		local goal = nodes[at]
		hum.WalkSpeed = if flee then 19 else rig:GetAttribute("Pace") or hum.WalkSpeed
		if not rig:GetAttribute("Pace") then rig:SetAttribute("Pace", hum.WalkSpeed) end
		local began, said = os.clock(), 0
		local spot, since = root.Position, os.clock() -- pour voir s'il est bloqué
		while alive do
			local gap = (goal - root.Position) * Vector3.new(1, 0, 1)
			if gap.Magnitude < 1.6 then break end
			if os.clock() - said > 1 then -- à redire régulièrement : l'ordre de marche expire
				hum:MoveTo(goal)
				said = os.clock()
			end
			if (root.Position - spot).Magnitude > 1.2 then
				spot, since = root.Position, os.clock()
			elseif os.clock() - since > 1.6 and before then -- quelqu'un ou quelque chose barre la route : il fait demi-tour
				back = before
				break
			end
			if os.clock() - began > 9 or held or (os.clock() < scared) ~= flee then break end
			task.wait(0.08)
		end
		if not flee and rng:NextNumber() < 0.05 then task.wait(rng:NextNumber(2, 6)) end -- il s'arrête un moment
	end
	task.wait(Cfg.Corpse)
	rig:Destroy()
	task.wait(4)
end
for i = 1, COUNT do
	task.spawn(function()
		task.wait(i * 0.3)
		while true do
			local ok, why = pcall(live, i)
			if not ok then
				warn("[Passants]", why)
				task.wait(5)
			end
		end
	end)
end
