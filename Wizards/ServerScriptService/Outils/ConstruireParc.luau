-- Pose les arbres, le parc et les cabines à partir des modèles de QuartierKit.Parc et du PlanParc. À lancer dans Studio, jamais en jeu.
local CS = game:GetService("CollectionService")
local kit, rad = script.Parent, math.rad
local AT = CFrame.new(0, 0.795, 430) -- niveau de l'herbe
local C = {}
local TEX = {
	feuilles = "rbxassetid://82421213046669", herbe = "rbxassetid://138217014382117", gravier = "rbxassetid://93172064613589",
}
local MATT, ATLAS, CORD = "rbxassetid://140105206199378", "rbxassetid://103618775935236", "rbxassetid://133435927468963"
-- une pièce s'appelle « Objet__matière ». Chaque matière : image, relief, brillance, teinte. Les images se répètent : elles restent nettes de près
local MAT = {
	platane = { 107611807684024, 106938128181424 }, ecorce = { 80017687282025, 105060918784688 }, ecorce_mort = { 80017687282025, 105060918784688, nil, Color3.fromRGB(196, 200, 204) },
	bois = { 71287455945241, 130317196071732 }, fonte = { 121850841295088, 137895900207967, 81197166622902 }, rouge = { 104067605050589, 120895895589353, 118341316793182 },
	pierre = { 99725912423157, 126942157005425 }, ardoise = { 90519678631165, 126678797030625 }, beton = { 83715047286038, 115193460048798 },
	noir = { 122330091493638, nil, 128918803093494 }, zinc = { 100724583732353, 132330960188313, 111932929038800 }, acier = { 109991410697829, nil, 128918803093494 },
	acier_peint = { 109991410697829, nil, nil, Color3.fromRGB(150, 164, 150) }, laiton = { 109991410697829, nil, 128918803093494, Color3.fromRGB(236, 190, 104) },
}
local MAIN = { Cabine = "rouge", CabinePorte = "rouge", Combine = "noir" } -- la pièce qui porte les autres
local function url(n) return "rbxassetid://" .. string.format("%d", n) end
local function paint(p, mat)
	if mat == "atlas" then p.TextureID = ATLAS return end
	if mat == "lampe" then p.TextureID, p.Material, p.Color = "", Enum.Material.Neon, Color3.fromRGB(255, 232, 190) return end
	local m = MAT[mat]
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap, s.RoughnessMap = url(m[1]), if m[3] then url(m[3]) else MATT
	if m[2] then s.NormalMap = url(m[2]) end
	if m[4] then s.Color = m[4] end
	s.Parent, p.TextureID = p, ""
end
local TREES = { Platane = true, Tilleul = true, Automne = true, Mort = true, Jeune = true }
local TRUNK = { Platane = 1.1, Tilleul = 0.9, Automne = 1.05, Mort = 1.1, Jeune = 0.35 }

-- range les pièces importées : une par nom, avec leur place d'origine dans l'attribut Offset
function C.kit(ids)
	local dir = kit:FindFirstChild("Parc") or Instance.new("Folder")
	dir.Name, dir.Parent = "Parc", kit
	for _, id in ids do
		local m = game:GetService("InsertService"):LoadAsset(id)
		for _, p in m:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			for _, c in p:GetChildren() do c:Destroy() end
			local base, mat = p.Name:match("^(.-)__(.+)$")
			for _, n in { p.Name, base or p.Name } do
				local old = dir:FindFirstChild(n)
				if old then old:Destroy() end
			end
			local leaf = p.Name:match("_Feuilles$") or p.Name == "Herbe" or p.Name == "Allees"
			local t = if p.Name == "Herbe" then "herbe" elseif p.Name == "Allees" then "gravier" else "feuilles"
			if leaf then -- découpé dans l'image : il faut une SurfaceAppearance
				local s = Instance.new("SurfaceAppearance")
				s.AlphaMode, s.ColorMap, s.RoughnessMap, s.Parent = Enum.AlphaMode.Transparency, TEX[t], MATT, p -- tout mat : pas de reflet blanc
				p.TextureID = ""
			end
			p:SetAttribute("Offset", CFrame.new(p.Position))
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
			p.Color, p.Material = Color3.new(1, 1, 1), Enum.Material.Plastic
			p.CollisionFidelity = Enum.CollisionFidelity.Box
			p.RenderFidelity = if leaf then Enum.RenderFidelity.Precise else Enum.RenderFidelity.Automatic
			p.DoubleSided = leaf ~= nil and leaf ~= false
			p.CastShadow = p.Name ~= "Herbe" and p.Name ~= "Allees" and not p.Name:match("^Touche")
			if mat then paint(p, mat) end
			if p.Name:match("Vitre$") then
				p.TextureID, p.Material, p.Transparency, p.Color, p.Reflectance, p.CastShadow = "", Enum.Material.Glass, 0.8, Color3.fromRGB(196, 206, 196), 0.06, false
				p.DoubleSided = true
			end
			p.Parent = dir
		end
		m:Destroy()
	end
end

local function put(name, cf, parent, s, sx)
	s = s or 1
	local all, main = {}, nil
	for _, src in kit.Parc:GetChildren() do
		local mat = src.Name:match("^" .. name .. "__(.+)$")
		if src.Name ~= name and not mat then continue end
		local p = src:Clone()
		local o = src:GetAttribute("Offset").Position
		p.Size = Vector3.new(src.Size.X * s * (sx or 1), src.Size.Y * s, src.Size.Z * s)
		p.CFrame = cf * CFrame.new(o.X * s * (sx or 1), o.Y * s, o.Z * s)
		p:SetAttribute("Offset", nil)
		if not main or mat == MAIN[name] then main = p end
		table.insert(all, p)
	end
	main.Name = name
	main.Parent = parent
	for _, p in all do
		if p ~= main then p.Parent = parent end
	end
	return main, all
end
local function solid(parent, cf, size, mat, shape)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch = "Bloc", true, 1, false, false
	p.Material, p.Size = mat, size
	if shape then p.Shape = shape end
	p.CFrame = cf
	p.Parent = parent
end
local IRON, WOOD, STONE = Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Slate
local function box(parent, cf, x, y, z, a, b, c, mat) solid(parent, cf * CFrame.new(x, y, z), Vector3.new(a, b, c), mat) end

local BUILD = {
	Banc = function(m, cf)
		put("Banc", cf, m)
		m:SetAttribute("Origine", cf)
		CS:AddTag(m, "Banc")
		box(m, cf, 0, 0.9, -0.2, 6.3, 1.8, 1.9, WOOD)
		box(m, cf, 0, 2.6, 0.85, 6.3, 1.8, 0.4, WOOD)
	end,
	PoubelleParc = function(m, cf) put("PoubelleParc", cf, m) box(m, cf, 0, 1.7, 0, 1.7, 3.4, 1.7, IRON) end,
	Fontaine = function(m, cf) put("Fontaine", cf, m) box(m, cf, 0, 1.5, 0, 1.7, 3, 1.7, STONE) end,
	Pilier = function(m, cf) put("Pilier", cf, m) box(m, cf, 0, 2.7, 0, 1.4, 5.4, 1.4, STONE) end,
	Battant = function(m, cf) put("Battant", cf, m) box(m, cf, 1.85, 2.4, 0, 3.7, 4.8, 0.2, IRON) end,
	Grille = function(m, cf, _, w)
		put("Grille", cf, m, 1, w)
		put("GrillePoteau", cf * CFrame.new(2.5 * w, 0, 0), m)
		box(m, cf, 0, 2, 0, 5 * w, 4, 0.25, IRON)
	end,
	Kiosque = function(m, cf)
		put("Kiosque", cf, m)
		put("KiosqueToit", cf, m)
		for i = 0, 3 do box(m, cf * CFrame.Angles(0, rad(45 * i), 0), 0, 0.75, 0, 6.42, 1.5, 15.5, STONE) end
		for i = 1, 3 do box(m, cf, 0, 0.1875 * i, -7.576 - 1.6 + 0.5 * (i - 1) + 0.25, 4.6, 0.375 * i, 1.5 - 0 * i, STONE) end
		for i = 0, 7 do
			local a = rad(45 * i + 22.5)
			local b = rad(45 * i + 45)
			box(m, cf, 7.3 * math.sin(a), 5.5, -7.3 * math.cos(a), 0.5, 8, 0.5, IRON)
			if i ~= 7 then box(m, cf * CFrame.Angles(0, -b, 0), 0, 2.8, -7.3 * math.cos(rad(22.5)), 5.2, 2.6, 0.2, IRON) end
			solid(m, cf * CFrame.Angles(0, -b, 0) * CFrame.new(0, 11.9, -4.2) * CFrame.Angles(math.atan(4 / 7.95), 0, 0), Vector3.new(6.6, 0.4, 8.6), STONE)
		end
	end,
	Cabine = function(m, cf)
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		put("Cabine", cf, m)
		put("CabineVitre", cf, m)
		local d, panes = put("CabinePorte", cf * CFrame.new(0, 4.21, -2.2), m)
		d:SetAttribute("Angle", 96)
		d:SetAttribute("Dehors", true) -- toujours vers la rue
		local function follow(main, list) -- ces pièces-là bougent avec la principale
			for _, x in list do
				if x ~= main then
					x:SetAttribute("Suit", main.CFrame:ToObjectSpace(x.CFrame))
					x.Parent = main
				end
			end
		end
		follow(d, panes)
		follow(d, { (put("CabinePorteVitre", cf * CFrame.new(0, 4.21, -2.2), d)) })
		CS:AddTag(d, "Porte")
		for _, k in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "S", "D" } do put("Touche" .. k, cf, m) end
		local rest = cf * CFrame.new(0.46, 5.46, 0.90)
		local h, shells = put("Combine", rest, m)
		follow(h, shells)
		h:SetAttribute("Milieu", rest:ToObjectSpace(h.CFrame))
		h:SetAttribute("Repos", h.CFrame)
		local function att(p, n, w) local a = Instance.new("Attachment") a.Name, a.Parent = n, p a.WorldCFrame = w return a end
		local body = m.Cabine
		local a0 = att(body, "Fil", cf * CFrame.new(0.60, 3.98, 1.30) * CFrame.Angles(0, 0, rad(-90)))
		local a1 = att(h, "Fil", rest * CFrame.new(0, -0.84, 0.05) * CFrame.Angles(0, 0, rad(90)))
		local b = Instance.new("Beam")
		b.Name, b.Attachment0, b.Attachment1, b.Width0, b.Width1, b.FaceCamera, b.Segments = "Cordon", a0, a1, 0.11, 0.11, true, 24
		b.CurveSize0, b.CurveSize1, b.Color, b.LightInfluence, b.Transparency = 1.3, -1.3, ColorSequence.new(Color3.new(1, 1, 1)), 1, NumberSequence.new(0)
		b.Texture, b.TextureMode, b.TextureLength = CORD, Enum.TextureMode.Wrap, 0.11
		b.Parent = m
		local l = att(body, "Lampe", cf * CFrame.new(0, 7.4, 0))
		local pl = Instance.new("PointLight")
		pl.Range, pl.Brightness, pl.Color, pl.Parent = 9, 0.9, Color3.fromRGB(255, 224, 176), l
		local s = att(body, "Prise", cf * CFrame.new(0.1, 5.2, 1.0))
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText, pr.KeyboardKeyCode, pr.GamepadKeyCode = "Pick up", "Telephone", Enum.KeyCode.F, Enum.KeyCode.ButtonX
		pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.HoldDuration, pr.Parent = 3.4, false, 0, s
		CS:AddTag(m, "Cabine")
		m.PrimaryPart = body
		m:SetAttribute("Origine", cf)
		box(m, cf, 0, 0.25, 0, 5.5, 0.5, 5.5, STONE)
		box(m, cf, 0, 0.12, -3.05, 4.2, 0.24, 0.7, STONE)
		for _, sx in { -1, 1 } do
			box(m, cf, sx * 2.25, 4.7, 0, 0.35, 8.4, 4.8, IRON)
		end
		box(m, cf, 0, 4.7, 2.25, 4.8, 8.4, 0.35, IRON)
		box(m, cf, 0, 9.0, 0, 5.2, 2.2, 5.2, IRON)
		box(m, cf, 0, 3.9, 1.75, 1.7, 5, 0.9, IRON)
	end,
}

function C.poser()
	local Q = workspace.Quartier
	for _, n in { "Parc" } do if Q:FindFirstChild(n) then Q[n]:Destroy() end end
	local F = Instance.new("Folder")
	F.Name = "Parc"
	local ground = put("Allees", AT * CFrame.new(0, 0.015, 0), F)
	ground.Material = Enum.Material.Pebble
	for _, b in require(kit.PlanParc:Clone()) do
		local name, s = b[1], b[5]
		local cf = AT * CFrame.new(b[2], 0, b[3]) * CFrame.Angles(0, rad(b[4]), 0)
		if name == "Herbe" then put(name, cf, F, s) continue end
		if name == "Lampadaire" then
			local p
			for _, x in kit.Lampadaire:GetChildren() do
				p = x:Clone()
				p.CFrame = cf * x:GetAttribute("Offset")
				p:SetAttribute("Offset", nil)
				p.Name, p.Parent = name, F
			end
			local a = Instance.new("Attachment")
			a.Parent = p
			a.WorldCFrame = cf * CFrame.new(0, 12.1, 0)
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Enabled, l.Parent = 26, 1.3, Color3.fromRGB(255, 214, 150), false, a
			CS:AddTag(l, "Reverbere")
			solid(F, cf * CFrame.new(0, 6, 0), Vector3.new(0.6, 12, 0.6), IRON)
			continue
		end
		local m = Instance.new("Model")
		m.Name = name
		if TREES[name] then
			put(name .. "_Tronc", cf, m, s)
			if kit.Parc:FindFirstChild(name .. "_Feuilles") then put(name .. "_Feuilles", cf, m, s) end
			solid(m, cf * CFrame.new(0, 3.6 * s, 0) * CFrame.Angles(0, 0, rad(90)), Vector3.new(7.6 * s, TRUNK[name] * 2 * s, TRUNK[name] * 2 * s), WOOD, Enum.PartType.Cylinder)
		else
			BUILD[name](m, cf, s, b[6])
		end
		m.Parent = F
	end
	F.Parent = Q
	return #F:GetDescendants()
end
-- les poubelles des trottoirs : remplace les anciennes, dans la rue et dans le kit
function C.poubelles()
	local src, n = kit.Parc["PoubelleRue__zinc"], 0
	local function swap(old, at, offset)
		local p = src:Clone()
		p.Name, p.CFrame = old.Name, at
		p.CanCollide, p.CanQuery, p.CanTouch, p.CollisionFidelity = old.CanCollide, old.CanQuery, old.CanTouch, old.CollisionFidelity
		p:SetAttribute("Offset", offset)
		p.Parent = old.Parent
		old:Destroy()
		n += 1
	end
	local o = src:GetAttribute("Offset")
	for _, old in workspace.Quartier.Rue:GetChildren() do
		if old.Name == "Poubelle" and old:IsA("MeshPart") then swap(old, old.CFrame * CFrame.new(0, -old.Size.Y / 2, 0) * o, nil) end
	end
	swap(kit.Poubelle:GetChildren()[1], o, o)
	return n
end
return C
