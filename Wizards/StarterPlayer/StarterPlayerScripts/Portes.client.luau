-- Portes et portillons du quartier : ils s'ouvrent quand un personnage marche vers eux, et se referment derrière lui.
-- Tout se passe chez le joueur : rien à envoyer au serveur. Les portes n'ont pas de collision, donc on n'est jamais coincé.
-- Une porte = une pièce avec l'étiquette « Porte » et l'attribut Angle ; sa charnière est sur son bord, côté +X.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local WIDE, FAR = 2.7, 8 -- demi-largeur du passage, distance où elle réagit
local REACH = 110 -- au-delà, on ne la voit pas bouger
local SPEED = 9

local doors = {} -- [pièce] = état
local moving = {}
local function add(p)
	local closed = p.CFrame
	doors[p] = { closed = closed, hinge = closed * CFrame.new(p.Size.X / 2, 0, 0), angle = math.rad(p:GetAttribute("Angle") or 100), at = closed.Position, open = 0, goal = 0 }
end
CollectionService:GetInstanceAddedSignal("Porte"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Porte"):Connect(function(p)
	doors[p], moving[p] = nil, nil
end)
for _, p in CollectionService:GetTagged("Porte") do add(p) end

RunService.Heartbeat:Connect(function(dt)
	for p, d in moving do
		d.open += (d.goal - d.open) * (1 - math.exp(-SPEED * dt))
		if math.abs(d.goal - d.open) < 0.004 then
			d.open = d.goal
			moving[p] = nil
		end
		p.CFrame = d.hinge * CFrame.Angles(0, d.angle * d.open, 0) * CFrame.new(-p.Size.X / 2, 0, 0)
	end
end)

while true do
	task.wait(0.1)
	local eye = workspace.CurrentCamera.CFrame.Position
	local people = {}
	for _, c in CollectionService:GetTagged("Fighter") do
		local root = c:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - eye).Magnitude < REACH then table.insert(people, root) end
	end
	for p, d in doors do
		local want = false
		if (d.at - eye).Magnitude < REACH then
			for _, root in people do
				if (root.Position - d.at).Magnitude > FAR + 3 then continue end
				local rel = d.closed:PointToObjectSpace(root.Position)
				local side = math.abs(rel.X) < WIDE and math.abs(rel.Z) < FAR
				-- il doit marcher vers elle : passer devant sur le trottoir ne l'ouvre pas
				local v = d.closed:VectorToObjectSpace(root.AssemblyLinearVelocity)
				local comes = v.Z * -math.sign(rel.Z) > math.max(2, math.abs(v.X))
				if side and (comes or (d.goal == 1 and math.abs(rel.Z) < 5.5)) then
					want = true
					break
				end
			end
		end
		local goal = if want then 1 else 0
		if goal ~= d.goal then
			d.goal = goal
			moving[p] = d
		end
	end
	-- les réverbères s'allument la nuit
	local night = Lighting.ClockTime > 17.8 or Lighting.ClockTime < 6.6
	if night ~= Lighting:GetAttribute("Night") then
		Lighting:SetAttribute("Night", night)
		for _, l in CollectionService:GetTagged("Reverbere") do l.Enabled = night end
	end
end
