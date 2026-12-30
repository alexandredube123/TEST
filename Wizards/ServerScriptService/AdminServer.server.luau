-- Panneau d'essai (U) : réservé au propriétaire du jeu, et à Studio. Tout est vérifié ici, jamais chez le joueur.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Looks = require(WZ:WaitForChild("Looks"))
local Remote = WZ:WaitForChild("Admin")
local RANK = 254 -- rang du groupe à partir duquel on y a droit (255 = propriétaire)
local allowed = {}

local function check(player)
	if RunService:IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User then return player.UserId == game.CreatorId end
	local ok, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
	return ok and rank >= RANK
end
local function join(player)
	if check(player) and player.Parent then
		allowed[player] = true
		player:SetAttribute("Admin", true)
	end
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(p) allowed[p] = nil end)

Remote.OnServerEvent:Connect(function(player, what, value)
	if not allowed[player] then return end
	if what == "Sanity" and type(value) == "number" and value == value then
		player:SetAttribute("Sanity", math.clamp(value, 0, 100))
	elseif what == "NoCooldown" and type(value) == "boolean" then
		player:SetAttribute("NoCooldown", value or nil)
	elseif what == "Cape" and (value == nil or value == "Open" or value == "Closed") then
		player:SetAttribute("Cape", value)
		local char = player.Character
		if char and char:FindFirstChild("Head") then
			char:SetAttribute("Cape", value)
			if value and char:FindFirstChild("Cape") then return end -- déjà sur lui : il relève ou baisse sa capuche
			Looks.apply(char, Looks.read(player))
		end
	elseif what == "Mask" and type(value) == "string" and Looks.Masks[value] then
		player:SetAttribute("Mask", value)
		local char = player.Character
		if char and char:FindFirstChild("Head") then
			char:SetAttribute("Mask", value)
			if char:GetAttribute("Cape") then Looks.apply(char, Looks.read(player)) end
		end
	elseif what == "Uniform" and (value == nil or type(value) == "string" and WZ.Outfits:FindFirstChild(value)) then
		player:SetAttribute("Uniform", value)
		local char = player.Character
		if char and char:FindFirstChild("Head") then
			char:SetAttribute("Uniform", value)
			Looks.apply(char, Looks.read(player))
		end
	end
end)
