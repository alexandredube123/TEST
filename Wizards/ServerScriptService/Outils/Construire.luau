-- Refait le quartier à partir des modèles de QuartierKit et du PlanQuartier. À lancer dans Studio, jamais en jeu.
local CS = game:GetService("CollectionService")
local kit, rad = script.Parent, math.rad
local AT = CFrame.new(0, 0.3, 430)
-- les images, une par matière (le fichier des modèles ne contient que les formes)
local TEX = {
	kit = 83020455590324, boutique = 108902596854305, bois = 120928456374300, ardoise = 108394560576146,
	crepi = 98362147094747, brique_brun = 94394532402611, brique_rouge = 107424594127904, haie = 99176457411858,
}
local ALONE = { Lampadaire = true, Cloture = true, Poteau = true, Portillon = true, Poubelle = true, Haie = true, HaieHaute = true } -- petites pièces qui ont leur ombre
local C = {}

function C.kit(id)
	for _, f in kit:GetChildren() do if f:IsA("Folder") then f:Destroy() end end
	local m = game:GetService("InsertService"):LoadAsset(id)
	local list = {}
	for _, p in m:GetDescendants() do if p:IsA("MeshPart") then table.insert(list, p) end end
	for _, p in list do
		for _, c in p:GetChildren() do c:Destroy() end
		local a, b = p.Name:match("^(.-)__(.+)$")
		p.TextureID = if TEX[b] then "rbxassetid://" .. string.format("%d", TEX[b]) else ""
		p:SetAttribute("Offset", CFrame.new(p.Position))
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
		p.Color, p.Material = Color3.new(1, 1, 1), Enum.Material.Plastic
		p.RenderFidelity, p.CollisionFidelity = Enum.RenderFidelity.Precise, Enum.CollisionFidelity.Box
		if b == "haie" then p.RenderFidelity = Enum.RenderFidelity.Automatic end -- beaucoup de feuilles : simplifiées de loin
		p.CastShadow = (b ~= "kit" or ALONE[a] == true) and a ~= "WandersIn" and a ~= "WandersVitre"
		if b == "vitre" then
			p.Material, p.Transparency, p.Color, p.Reflectance = Enum.Material.Glass, 0.78, Color3.fromRGB(196, 206, 196), 0.06
		end
		local f = kit:FindFirstChild(a) or Instance.new("Folder")
		f.Name, f.Parent = a, kit
		p.Name, p.Parent = b, f
	end
	m:Destroy()
end

local function folder(n)
	local f = Instance.new("Folder")
	f.Name = n
	return f
end
local function put(name, cf, parent, sx)
	for _, s in kit[name]:GetChildren() do
		local p = s:Clone()
		p.CFrame = cf * s:GetAttribute("Offset")
		if sx and sx ~= 1 then p.Size = Vector3.new(p.Size.X * sx, p.Size.Y, p.Size.Z) end
		p:SetAttribute("Offset", nil)
		p.Parent = parent
	end
end
local WARM = Color3.fromRGB(255, 206, 140)
local LAMPS = { -- éclairage de The Wanders, dans le repère du bâtiment : place, portée, force, couleur, ombres
	{ Vector3.new(0, 8.6, -2), 25, 1.7, WARM, true }, { Vector3.new(-1.9, 5.3, 0.6), 9, 1, Color3.fromRGB(214, 232, 150), false },
	{ Vector3.new(2, 19, 12.2), 12, 0.7, WARM, true }, { Vector3.new(-3.2, 8, -14), 9, 0.7, WARM, false }, { Vector3.new(-3, 9.5, 9), 13, 0.9, WARM, true },
}
function C.poser()
	local P = require(kit.PlanQuartier:Clone())
	local Q = workspace.Quartier
	for _, n in { "Batiments", "Portes", "Rue", "Collisions" } do if Q:FindFirstChild(n) then Q[n]:Destroy() end end
	local B = folder("Batiments")
	for _, b in P.bat do
		local mo = Instance.new("Model")
		mo.Name = b[1]
		local cf = AT * CFrame.new(b[2], 0.48, b[3]) * CFrame.Angles(0, rad(b[4]), 0)
		put(b[1], cf, mo)
		if b[1] == "Wanders" then
			mo.Name = "The Wanders"
			mo:SetAttribute("Origine", cf)
			local i = folder("Interieur")
			put("WandersIn", cf, i)
			put("WandersVitre", cf, mo)
			i.Parent = mo
			for _, l in LAMPS do
				local a = Instance.new("Attachment")
				a.Name, a.Parent = "Lampe", i.boutique
				a.WorldCFrame = cf * CFrame.new(l[1])
				local x = Instance.new("PointLight")
				x.Range, x.Brightness, x.Color, x.Shadows, x.Parent = l[2], l[3], l[4], l[5], a
			end
		end
		mo.Parent = B
	end
	B.Parent = Q
	local D = folder("Portes")
	for _, g in P.gon do
		local s = kit[g[1]]:GetChildren()[1]
		local p = s:Clone()
		p.Name = g[1]
		p.CFrame = AT * CFrame.new(g[2], g[3], g[4]) * CFrame.Angles(0, rad(g[5]), 0) * s:GetAttribute("Offset")
		p:SetAttribute("Offset", nil)
		p.Parent = D
		if g[1] == "PorteWanders" then -- la seule qui s'ouvre : on entre vraiment dans la boutique. Les autres portes sont fermées
			p:SetAttribute("Angle", 84)
			CS:AddTag(p, "Porte")
		end
	end
	D.Parent = Q
	local R = folder("Rue")
	for _, ob in P.obj do
		local cf = AT * CFrame.new(ob[2], ob[3], ob[4]) * CFrame.Angles(0, rad(ob[5]), 0)
		local f = folder("x")
		put(ob[1], cf, f, ob[6])
		for _, p in f:GetChildren() do
			p.Name = ob[1]
			if ob[1] == "Lampadaire" then
				local a = Instance.new("Attachment")
				a.Parent = p
				a.WorldCFrame = cf * CFrame.new(0, 12.1, 0)
				local l = Instance.new("PointLight")
				l.Range, l.Brightness, l.Color, l.Enabled, l.Parent = 26, 1.3, Color3.fromRGB(255, 214, 150), false, a
				CS:AddTag(l, "Reverbere")
			end
			p.Parent = R
		end
		f:Destroy()
	end
	R.Parent = Q
	local K = folder("Collisions")
	local function inv(class, name, cf, size, mat)
		local p = Instance.new(class)
		p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch, p.Material = name, true, 1, false, false, mat
		p.Size, p.CFrame = size, cf
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = K
	end
	-- une plaque triangulaire = deux coins. a, b, c : la face du dessus
	local function slab(a, b, c, thick, name, mat)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab).Unit
		local up, back = bc:Cross(right).Unit, bc.Unit
		local drop = right * (if right.Y > 0 then -thick / 2 else thick / 2)
		local h, z1, z2 = math.abs(ab:Dot(up)), math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
		if z1 > 0.05 then inv("WedgePart", name, CFrame.fromMatrix((a + b) / 2 + drop, right, up, back), Vector3.new(thick, h, z1), mat) end
		if z2 > 0.05 then inv("WedgePart", name, CFrame.fromMatrix((a + c) / 2 + drop, -right, up, -back), Vector3.new(thick, h, z2), mat) end
	end
	local base = AT.Position
	for _, c in P.col do
		if c[1] == "T" then -- un pan de toit, exactement celui qu'on voit
			slab(base + Vector3.new(c[2], c[3], c[4]), base + Vector3.new(c[5], c[6], c[7]), base + Vector3.new(c[8], c[9], c[10]), 0.8, "Toit", Enum.Material.Slate)
			continue
		end
		local cf = AT * CFrame.new(c[2], c[3], c[4]) * CFrame.Angles(0, rad(c[8]), 0)
		local size = Vector3.new(c[5], c[6], c[7])
		if c[1] == "W" then inv("WedgePart", "Toit", cf, size, Enum.Material.Slate)
		elseif c[1] == "P" then inv("Part", "Rampe", cf * CFrame.Angles(0, 0, rad(c[9])), size, Enum.Material.Wood)
		else inv("Part", "Mur", cf, size, Enum.Material.Brick) end
	end
	inv("Part", "Rue", CFrame.new(0, 0.23, 430), Vector3.new(444, 0.46, 384), Enum.Material.Cobblestone)
	-- trottoirs et cours : deux coins par triangle
	for _, t in P.rue do
		local a, b, c = Vector3.new(t[1], 0.79, t[2] + 430), Vector3.new(t[3], 0.79, t[4] + 430), Vector3.new(t[5], 0.79, t[6] + 430)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab).Unit
		local up, back = bc:Cross(right).Unit, bc.Unit
		local h, drop = math.abs(ab:Dot(up)), Vector3.new(0, -0.35, 0)
		local z1, z2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
		if z1 > 0.05 then inv("WedgePart", "Trottoir", CFrame.fromMatrix((a + b) / 2 + drop, right, up, back), Vector3.new(0.7, h, z1), Enum.Material.Cobblestone) end
		if z2 > 0.05 then inv("WedgePart", "Trottoir", CFrame.fromMatrix((a + c) / 2 + drop, -right, up, -back), Vector3.new(0.7, h, z2), Enum.Material.Cobblestone) end
	end
	K.Parent = Q
	return #K:GetChildren()
end
return C
