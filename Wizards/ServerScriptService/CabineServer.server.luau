-- Un seul joueur par combiné. Le serveur vérifie qu'il est bien dans la cabine, la libère s'il part, et fait lui-même le voyage d'une cabine à l'autre.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Phone = WZ:WaitForChild("Phone")
local Cfg = require(WZ:WaitForChild("Config"))
local T = Cfg.Travel
local held = {} -- [cabine] = joueur
local trips, last = {}, {} -- [joueur] = en voyage ; [joueur] = heure du dernier
local function near(player, model, far)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return root and hum and hum.Health > 0 and (root.Position - model:GetAttribute("Origine").Position).Magnitude < far
end
local function lock(model, on)
	model.CabinePorte:SetAttribute("Ferme", if on then true else nil)
	model:FindFirstChild("ProximityPrompt", true).Enabled = not on
end
local function free(model)
	held[model] = nil
	model:SetAttribute("Caller", nil)
	lock(model, false)
end
-- chaque cabine connaît son numéro dans la liste de Config
local byIndex = {}
for _, m in CollectionService:GetTagged("Cabine") do
	local at = m:GetAttribute("Origine").Position
	for i, b in Cfg.Booths do
		if ((b.at - at) * Vector3.new(1, 0, 1)).Magnitude < 5 then
			m:SetAttribute("Booth", i)
			byIndex[i] = m
		end
	end
end
local function go(player, from, i)
	local to = byIndex[i]
	if not to or to == from or trips[player] or not near(player, from, 5) then return end
	if held[to] or os.clock() - (last[player] or -9) < T.wait then return Phone:FireClient(player, "busy") end
	local char = player.Character
	local root, hum = char.HumanoidRootPart, char:FindFirstChildOfClass("Humanoid")
	trips[player], held[to] = true, player
	lock(to, true)
	char:SetAttribute("Travel", true)
	root.Anchored = true
	Phone:FireAllClients("in", char, from)
	local cf = to:GetAttribute("Origine")
	task.spawn(function() player:RequestStreamAroundAsync(cf.Position, 3) end)
	task.wait(T.suck + T.dark)
	local alive = player.Parent and char.Parent and hum.Health > 0
	if alive then
		local high = root.Position.Y - from:GetAttribute("Origine").Position.Y
		local spot = cf * CFrame.new(0, high, -0.55) -- dos à l'appareil, prêt à sortir
		root.CFrame = CFrame.lookAlong(spot.Position, cf.LookVector * Vector3.new(1, 0, 1))
		if held[from] == player then free(from) end
		Phone:FireAllClients("out", char, i, cf)
		task.wait(T.spit + 0.3)
	else
		Phone:FireAllClients("cancel", char)
	end
	if char.Parent then
		root.Anchored = false
		if player.Parent and alive then root:SetNetworkOwner(player) end
		char:SetAttribute("Travel", nil)
	end
	if held[from] == player then free(from) end
	free(to)
	trips[player], last[player] = nil, os.clock()
end
Phone.OnServerEvent:Connect(function(player, model, on, i)
	if typeof(model) ~= "Instance" or not CollectionService:HasTag(model, "Cabine") or trips[player] then return end
	if on == true then
		if held[model] or not near(player, model, 8) then return end
		for m, p in held do if p == player then free(m) end end
		held[model] = player
		model:SetAttribute("Caller", player.UserId)
		lock(model, true)
	elseif held[model] == player then
		if on == "go" then
			if typeof(i) == "number" then go(player, model, i) end
		else
			free(model)
		end
	end
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
while true do
	task.wait(1)
	for model, player in held do
		if not trips[player] and (not player.Parent or not near(player, model, 9)) then free(model) end
	end
end
