-- La position des joueurs pour ceux qui ont la carte ouverte, et seulement pour eux. Les autres ne reçoivent rien.
-- Le serveur l'envoie, car un joueur loin n'existe pas toujours chez les autres (le monde se charge par morceaux).
local Players = game:GetService("Players")
local Ping = game:GetService("ReplicatedStorage"):WaitForChild("WZ"):WaitForChild("MapPing")
local readers = {}
Ping.OnServerEvent:Connect(function(player, on)
	readers[player] = if on == true then true else nil
end)
Players.PlayerRemoving:Connect(function(player) readers[player] = nil end)
while true do
	task.wait(0.15)
	if next(readers) then
		local all = {}
		for _, p in Players:GetPlayers() do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root and not p:GetAttribute("Choosing") then
				table.insert(all, p.UserId)
				local look = root.CFrame.LookVector
				table.insert(all, math.round(root.Position.X * 10) / 10)
				table.insert(all, math.round(root.Position.Z * 10) / 10)
				table.insert(all, math.round(math.deg(math.atan2(look.X, look.Z)))) -- où il regarde
			end
		end
		for p in readers do Ping:FireClient(p, all) end
	end
end
