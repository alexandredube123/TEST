-- Apparence : garde le choix de chaque joueur et l'applique à chaque respawn.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Looks = require(WZ:WaitForChild("Looks"))
local Remote = WZ:WaitForChild("Look")

local okStore, store = pcall(function() return DataStoreService:GetDataStore("Looks_v1") end)
local last = {}

local function try(f)
	if not okStore then return false end
	for i = 1, 3 do
		local ok, r = pcall(f)
		if ok then return true, r end
		if i < 3 then task.wait(1) end
	end
	return false
end

local function dress(player)
	if player.Character then Looks.apply(player.Character, Looks.read(player)) end
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 5)
		if not char.Parent then char.AncestryChanged:Wait() end
		dress(player)
	end)
	dress(player)
	local ok, saved = try(function() return store:GetAsync("p" .. player.UserId) end)
	if not player.Parent then return end
	-- si le joueur a déjà choisi pendant le chargement, on garde son choix
	if player:GetAttribute("Look") then return end
	player:SetAttribute("Look", HttpService:JSONEncode(Looks.clean(saved)))
	dress(player)
	-- premier passage : le menu s'ouvre tout seul (aussi dans Studio, où la sauvegarde peut être coupée)
	player:SetAttribute("LookNew", if ok then saved == nil else game:GetService("RunService"):IsStudio())
end

Remote.OnServerEvent:Connect(function(player, look)
	if type(look) ~= "table" or os.clock() - (last[player] or -10) < 1.5 then return end
	last[player] = os.clock()
	look = Looks.clean(look)
	player:SetAttribute("Look", HttpService:JSONEncode(look))
	player:SetAttribute("LookNew", false)
	dress(player)
	if not try(function() store:SetAsync("p" .. player.UserId, look) end) then
		warn("Apparence non sauvegardée pour " .. player.Name)
	end
end)

Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
