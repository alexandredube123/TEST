-- La barre de sorts : huit places, 1 à 4 sur les touches, 5 à 8 sur la deuxième page (Ctrl). L'ordre est choisi dans le grimoire et gardé par le serveur.
-- Lu partout ici : attribut Bar du joueur, une liste séparée par des virgules (rien entre deux virgules = place vide).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Barre = { ROW = 4, SIZE = 8 }

-- rend toujours huit places valides : un sort connu ou false, jamais deux fois le même
function Barre.clean(list)
	local out, seen = {}, {}
	for i = 1, Barre.SIZE do
		local n = type(list) == "table" and list[i] or nil
		if type(n) ~= "string" or seen[n] or not table.find(Cfg.Slots, n) then n = false end
		if n then seen[n] = true end
		out[i] = n
	end
	return out
end
function Barre.read(text)
	return Barre.clean(if type(text) == "string" then text:split(",") else Cfg.Slots)
end
function Barre.write(list)
	local t = {}
	for i = 1, Barre.SIZE do t[i] = list[i] or "" end
	return table.concat(t, ",")
end

if RunService:IsClient() then
	local UIS = game:GetService("UserInputService")
	local player = Players.LocalPlayer
	Barre.list = Barre.read(player:GetAttribute("Bar"))
	player:GetAttributeChangedSignal("Bar"):Connect(function() Barre.list = Barre.read(player:GetAttribute("Bar")) end)
	-- pose un sort sur une place ; s'il y en avait un autre, les deux échangent
	function Barre.put(name, i)
		local l = table.clone(Barre.list)
		local from = table.find(l, name)
		if from == i then
			l[i] = false -- encore la même place : on l'enlève
		else
			if from then l[from] = l[i] end
			l[i] = name
		end
		Barre.list = l
		WZ.Bar:FireServer(Barre.write(l))
	end
	-- Ctrl (ou LB à la manette) : un appui change de page, un autre revient. Sur le balai, Ctrl sert à descendre : la page ne bouge pas
	local PAGE = { [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.RightControl] = true, [Enum.KeyCode.ButtonL1] = true }
	local page = false
	UIS.InputBegan:Connect(function(input)
		local char = player.Character
		if not PAGE[input.KeyCode] or UIS:GetFocusedTextBox() or player:GetAttribute("Reading") or char and char:GetAttribute("Broom") then return end
		page = not page
	end)
	function Barre.second() return page end
	function Barre.key(i) return if i > Barre.ROW then "Ctrl " .. i - Barre.ROW else tostring(i) end
end
return Barre
