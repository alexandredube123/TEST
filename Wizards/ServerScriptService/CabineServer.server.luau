-- Un seul joueur par combiné. Le serveur vérifie qu'il est bien dans la cabine, et la libère s'il part.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Phone = game:GetService("ReplicatedStorage"):WaitForChild("WZ"):WaitForChild("Phone")
local held = {} -- [cabine] = joueur
local function near(player, model, far)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return root and hum and hum.Health > 0 and (root.Position - model:GetAttribute("Origine").Position).Magnitude < far
end
local function free(model)
	held[model] = nil
	model:SetAttribute("Caller", nil)
	model.CabinePorte:SetAttribute("Ferme", nil)
	model:FindFirstChild("ProximityPrompt", true).Enabled = true
end
Phone.OnServerEvent:Connect(function(player, model, on)
	if typeof(model) ~= "Instance" or not CollectionService:HasTag(model, "Cabine") then return end
	if on == true then
		if held[model] or not near(player, model, 8) then return end
		for m, p in held do if p == player then free(m) end end
		held[model] = player
		model:SetAttribute("Caller", player.UserId)
		model.CabinePorte:SetAttribute("Ferme", true)
		model:FindFirstChild("ProximityPrompt", true).Enabled = false
	elseif held[model] == player then
		free(model)
	end
end)
while true do
	task.wait(1)
	for model, player in held do
		if not player.Parent or not near(player, model, 9) then free(model) end
	end
end
