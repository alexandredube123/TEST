-- Pose le terrain de l'église et du cimetière à partir de PlanEglise. À lancer dans Studio, jamais en jeu : require(...).tout()
local kit = script.Parent
local C = {}
local Plan = require(script.Parent.PlanEglise)
local MS = game:GetService("MaterialService")
local T = workspace.Terrain
local M = Enum.Material
local function url(n) return "rbxassetid://" .. string.format("%d", n) end
-- matière du sol : 0 herbe, 1 terre, 2 gravier, 3 roche, 4 sous-bois, 5 vase. { matière Roblox, image, relief, studs par image }
local SOL = {
	["0"] = { M.Grass, 125982328301207, 94452817248374, 17 }, ["1"] = { M.Ground, 125167304827606, 138507989000071, 19 }, ["2"] = { M.Limestone, 113266015169657, 87417158247812, 13 },
	["3"] = { M.Rock, 108798147684978, 102734839290722, 14 }, ["4"] = { M.LeafyGrass, 81368623112447, 100201587175532, 15 }, ["5"] = { M.Mud, 125167304827606, 138507989000071, 19 },
}
local MATT = "rbxassetid://140105206199378"
local PIERRE = { mur = { 71161367406973, 128683067675089 }, roche = { 108798147684978, 102734839290722 }, paves = { 109536814681552, 138294134591971 },
	mur2 = { 129860923067623, 95542858675946 }, dalle = { 107402821756825, 98865107904530 }, terre = { 125167304827606, 138507989000071 }, trottoir = { 117553725759736, 130994430844975 },
	eglise = { 120311908796716, 73524760038076 }, dallage = { 117729101635214, 123588861759643 }, enduit = { 94989128606732, 115948598594430 }, vitrail = { 83037178336195, 113159984584617 },
	toit = { 70675672586646, 99693593028232 }, chene = { 109584816097986, 103915478565589 }, fer = { 121850841295088, 137895900207967 } }

function C.matieres()
	for _, s in SOL do
		local v = MS:FindFirstChild("WZ_" .. s[1].Name) or Instance.new("MaterialVariant")
		v.Name, v.BaseMaterial, v.ColorMap, v.NormalMap, v.RoughnessMap, v.StudsPerTile = "WZ_" .. s[1].Name, s[1], url(s[2]), url(s[3]), MATT, s[4]
		v.MaterialPattern = Enum.MaterialPattern.Regular
		v.Parent = MS
		MS:SetBaseMaterialOverride(s[1], v.Name)
		T:SetMaterialColor(s[1], Color3.new(1, 1, 1)) -- la couleur du terrain multiplie l'image : blanc = l'image telle quelle
	end
end

local code = {}
for i = 0, 63 do code[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i + 1)] = i end
function C.hauteurs()
	local h = table.create(Plan.nz)
	for j = 0, Plan.nz - 1 do
		local r = table.create(Plan.nx)
		for i = 0, Plan.nx - 1 do
			local k = (j * Plan.nx + i) * 2 + 1
			r[i + 1] = (code[Plan.h:byte(k)] * 64 + code[Plan.h:byte(k + 1)]) / 40 - 4
		end
		h[j + 1] = r
	end
	return h
end
-- le relief en voxels. dh : correction mesurée, voir C.mesure
function C.sol(dh)
	local h, top = C.hauteurs(), 96
	local ny = top / 4 + 1
	for x0 = 0, Plan.nx - 1, Plan.nx do -- d'un seul coup : par morceaux, une fente reste entre eux
		for z0 = 0, Plan.nz - 1, Plan.nz do
			local wx, wz = Plan.nx, Plan.nz
			local so, li, ma = {}, {}, {}
			for i = 1, wx do
				so[i], li[i], ma[i] = {}, {}, {}
				for k = 1, ny do
					so[i][k], li[i][k], ma[i][k] = table.create(wz, 0), table.create(wz, 0), table.create(wz, M.Air)
				end
				for j = 1, wz do
					local a, b = x0 + i, z0 + j
					local y = h[b][a] - 2 + (if dh then dh[b][a] else 0) -- mesuré : Roblox dessine la surface 2 studs au-dessus du remplissage de la case
					local m = SOL[Plan.m:sub((b - 1) * Plan.nx + a, (b - 1) * Plan.nx + a)][1]
					local ravin = b > 65 and a > 16 and a < 132
					for k = 1, ny do
						local bas = (k - 2) * 4 -- première case : -4 à 0
						local o = math.clamp((y - bas) / 4, 0, 1)
						so[i][k][j] = o
						if o > 0 then ma[i][k][j] = m end
						if ravin and h[b][a] < 7 then li[i][k][j] = math.max(0, math.clamp((Plan.eau - bas) / 4, 0, 1) - (if o > 0 and o < 1 then 0 else o)) end
					end
				end
			end
			local p = Vector3.new(Plan.x0 + x0 * 4, -4, Plan.z0 + z0 * 4)
			T:WriteVoxelChannels(Region3.new(p, p + Vector3.new(wx * 4, ny * 4, wz * 4)), 4, { SolidMaterial = ma, SolidOccupancy = so, LiquidOccupancy = li })
			task.wait()
		end
	end
	T.WaterColor, T.WaterTransparency, T.WaterReflectance, T.WaterWaveSize, T.WaterWaveSpeed = Color3.fromRGB(58, 66, 56), 0.45, 0.35, 0.03, 4
	T.Decoration = false
end
local RP = RaycastParams.new()
RP.FilterType, RP.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { T }
RP.IgnoreWater = true
function C.y(x, z)
	local r = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -260, 0), RP)
	return r and r.Position.Y
end
-- compare le sol posé et le plan, rend la correction
function C.mesure(dh)
	local h, e, n, mx = C.hauteurs(), 0, 0, 0
	local out = {}
	for j = 1, Plan.nz do
		out[j] = {}
		for i = 1, Plan.nx do
			local y = C.y(Plan.x0 + i * 4 - 2, Plan.z0 + j * 4 - 2)
			local d = if y then h[j][i] - y else 0
			e, n, mx = e + math.abs(d), n + 1, math.max(mx, math.abs(d))
			out[j][i] = (if dh then dh[j][i] else 0) + math.clamp(d, -1.5, 1.5) * 0.8
		end
	end
	-- au bord d'une marche ou d'une falaise, la mesure ne veut rien dire : on y met la correction moyenne des cases plates
	local flat, sum, steep = 0, 0, {}
	for j = 1, Plan.nz do
		for i = 1, Plan.nx do
			local lo, hi = h[j][i], h[j][i]
			for b = math.max(j - 1, 1), math.min(j + 1, Plan.nz) do
				for a = math.max(i - 1, 1), math.min(i + 1, Plan.nx) do lo, hi = math.min(lo, h[b][a]), math.max(hi, h[b][a]) end
			end
			if hi - lo > 3.5 then table.insert(steep, { j, i }) else flat, sum = flat + 1, sum + out[j][i] end
		end
	end
	for _, q in steep do out[q[1]][q[2]] = sum / flat end
	return out, e / n, mx
end

---------------------------------------------------------------- pièces
function C.kit(ids)
	local dir = kit:FindFirstChild("Pieces") or Instance.new("Folder")
	dir.Name, dir.Parent = "Pieces", kit
	for _, p in dir:GetChildren() do
		if not p.Name:match("^E_") then p:Destroy() end -- l'église se recharge à part, voir C.eglise
	end
	for _, id in ids do
		local m = game:GetService("InsertService"):LoadAsset(id)
		for _, p in m:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			p:ClearAllChildren()
			local old = dir:FindFirstChild(p.Name)
			if old then old:Destroy() end
			local mat = p.Name:match("__(%a+%d?)")
			local s = Instance.new("SurfaceAppearance")
			s.ColorMap, s.NormalMap, s.RoughnessMap, s.Parent = url(PIERRE[mat][1]), if PIERRE[mat][2] > 0 then url(PIERRE[mat][2]) else "", MATT, p
			p.TextureID, p.Material, p.Color = "", M.Slate, Color3.new(1, 1, 1)
			p.Anchored, p.CanTouch = true, false
			p.CollisionFidelity = if p.Name:match("__roche") and not p.Name:match("^W_") then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Box
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			p:SetAttribute("Offset", p.Position)
			p.Parent = dir
		end
		m:Destroy()
	end
end
local function bloc(dossier, cf, taille, nom)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch, p.Material = nom or "Bloc", true, 1, false, false, M.Slate
	p.Size, p.CFrame, p.Parent = taille, cf, dossier
	return p
end
local TOUR = CFrame.Angles(0, math.pi, 0) -- l'import tourne les modèles d'un demi-tour
function C.pieces()
	local place = workspace:FindFirstChild("Eglise") or Instance.new("Model")
	place.Name, place.Parent = "Eglise", workspace
	for _, n in { "Rochers", "Murs", "Collisions", "Chemin" } do
		local d = place:FindFirstChild(n)
		if d then d:Destroy() end
		d = Instance.new("Folder")
		d.Name, d.Parent = n, place
	end
	local dir = kit.Pieces
	for _, q in Plan.pieces do
		local nom, e = q[1], Vector3.new(q[7], q[8], q[9])
		if nom:match("^Bloc") then -- posé sur le point le plus bas sous lui, sinon il flotte dans la pente
			local w, y = (if nom == "Bloc1" then 3 else 2) * e.X, math.huge
			for _, d in { { 0, 0 }, { w, 0 }, { -w, 0 }, { 0, w }, { 0, -w } } do y = math.min(y, C.y(q[2] + d[1], q[4] + d[2]) or q[3]) end
			q[3] = y - 0.5 * e.Y
		end
		local cf = CFrame.new(q[2], q[3], q[4]) * CFrame.Angles(0, math.rad(q[5]), 0) * CFrame.Angles(0, 0, math.rad(q[6]))
		local mur = nom:match("^Mur") or nom == "Borne" or nom == "Marches"
		for _, src in dir:GetChildren() do
			if src.Name ~= nom and src.Name:match("^(.-)__") ~= nom then continue end
			local p = src:Clone()
			p.Name = nom
			p.Size = src.Size * e
			p.CFrame = cf * TOUR * CFrame.new(src:GetAttribute("Offset") * e)
			p:SetAttribute("Offset", nil)
			if mur then p.CanCollide, p.CanQuery = false, false end
			p.Parent = if mur then place.Murs else place.Rochers
		end
		local d = place.Collisions
		if nom:match("^MurBas") then bloc(d, cf * CFrame.new(0, 0.7, 0), Vector3.new(8 * e.X, 5.7, 1.5), "Muret")
		elseif nom:match("^MurHaut") then
			bloc(d, cf * CFrame.new(0, 1.95, 0), Vector3.new(8 * e.X + 0.1, 9.1, 2.5), "Mur")
		elseif nom == "Borne" then bloc(d, cf * CFrame.new(0, 1.1 * e.Y, 0), Vector3.new(2.3 * e.X, 7 * e.Y, 2.3), "Borne")
		elseif nom == "Marches" then
			for i = 1, 8 do bloc(d, cf * CFrame.new(0, i * 0.75 * e.Y - 1.5, -(i - 0.5) * 1.45 - 0.2), Vector3.new(7.4 * e.X, 3, 2), "Marche") end
		end
	end
	-- d'un seul tenant : le chemin, ses bords, les trottoirs, la paroi. Leur collision est faite de plaques simples
	for _, src in dir:GetChildren() do
		if not src.Name:match("^W_") then continue end
		local p = src:Clone()
		p.CFrame = CFrame.new(src:GetAttribute("Offset"))
		p:SetAttribute("Offset", nil)
		p.CanCollide, p.CanQuery = false, false
		p.CastShadow = p.Name:match("Paroi") ~= nil
		p.Parent = if p.CastShadow then place.Rochers else place.Chemin
	end
	for _, q in Plan.paroi do bloc(place.Collisions, CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0), Vector3.new(q[5], q[6], q[7]), "Paroi").Material = M.Rock end
	for _, q in Plan.allee do
		bloc(place.Collisions, CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4]), 0) * CFrame.Angles(0, 0, math.rad(q[5])) * CFrame.new(0, -0.5, 0), Vector3.new(q[6], 1, q[7]), "Rue").Material = M.Cobblestone
	end
end
-- L'ÉGLISE. Repère : a d'ouest en est, y en haut, s vers le sud ; posée sur l'esplanade
local LIEU = CFrame.new(58, 34, 830)
function C.eglise(id)
	local dir, B = kit.Pieces, require(script.Parent.PlanEgliseBat)
	if id then
		for _, p in dir:GetChildren() do if p.Name:match("^E_") then p:Destroy() end end
		local m = game:GetService("InsertService"):LoadAsset(id)
		for _, p in m:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			p:ClearAllChildren()
			local mat = p.Name:match("__(%a+%d?)")
			local cire = p.Name:match("Cierges")
			p.TextureID, p.Material, p.Color = "", (if mat == "chene" then M.Wood elseif mat == "fer" then M.Metal else M.Slate), Color3.new(1, 1, 1)
			if cire then
				p.Material, p.Color = M.SmoothPlastic, Color3.fromRGB(226, 214, 180)
			else
				local s = Instance.new("SurfaceAppearance")
				s.ColorMap, s.NormalMap, s.RoughnessMap, s.Parent = url(PIERRE[mat][1]), url(PIERRE[mat][2]), if mat == "fer" then url(81197166622902) else MATT, p
			end
			p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, false, false
			p.CollisionFidelity, p.RenderFidelity = Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise
			p:SetAttribute("Offset", p.Position)
			p.Parent = dir
		end
		m:Destroy()
	end
	local place = workspace.Eglise
	for _, n in { "Batiment", "BatimentCollisions" } do
		local d = place:FindFirstChild(n)
		if d then d:Destroy() end
		d = Instance.new("Folder")
		d.Name, d.Parent = n, place
	end
	local bat, murs = place.Batiment, place.BatimentCollisions
	for _, src in dir:GetChildren() do
		if not src.Name:match("^E_") or src.Name:match("Battant") then continue end
		local p = src:Clone()
		p.Name = src.Name:gsub("__.*", ""):gsub("E_", "")
		p.CFrame = LIEU * CFrame.new(src:GetAttribute("Offset"))
		p:SetAttribute("Offset", nil)
		p.CastShadow = not src.Name:match("vitrail") and not src.Name:match("Cierges") and not src.Name:match("Sols")
		p.Parent = bat
	end
	local MAT = { marche = M.Slate, banc = M.Wood, sol = M.Slate, toit = M.Slate, mur = M.Slate, objet = M.Slate }
	for _, q in B.col do
		local p = bloc(murs, LIEU * TOUR * CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(math.rad(q[4]), math.rad(q[5]), math.rad(q[6])), Vector3.new(q[7], q[8], q[9]), "Eglise_" .. q[10])
		p.Material = MAT[q[10]] or M.Slate
	end
	-- les deux battants du porche : même étiquette que les portes du Quartier
	local a, s, w, y0 = table.unpack(B.porte)
	local bois, fer = dir["E_Battant__chene"], dir["E_Battant__fer"]
	for i = 1, 2 do
		-- repère du battant : x va du milieu de la porte vers sa charnière
		local rep = LIEU * TOUR * CFrame.new(a, 0, s - 1.1) * CFrame.Angles(0, if i == 1 then 0 else math.pi, 0) * CFrame.new(0.005, 0, if i == 1 then 0 else -0.35)
		local p = bois:Clone()
		p.Name, p.CFrame = "Battant", rep * CFrame.new(bois:GetAttribute("Offset"))
		p:SetAttribute("Offset", nil)
		local f = fer:Clone()
		f.Name, f.CFrame = "Ferrures", rep * CFrame.new(fer:GetAttribute("Offset"))
		f:SetAttribute("Offset", nil)
		p.Parent = bat
		f:SetAttribute("Suit", p.CFrame:ToObjectSpace(f.CFrame))
		f.Parent = p
		p:SetAttribute("Angle", 95)
		p:AddTag("Porte")
	end
	for _, q in B.lum do
		-- la lumière traverse les murs : on la rapproche du milieu et on la coupe avant la façade
		local choeur = q[1] > 72
		local s2 = if choeur then q[3] * 0.55 elseif math.abs(q[3]) > 12 then math.sign(q[3]) * 15.5 else q[3]
		local p = bloc(bat, LIEU * TOUR * CFrame.new(q[1], q[2], s2), Vector3.one * 0.2, "Lueur")
		p.CanCollide, p.CanQuery = false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(255, 186, 116), if choeur then 7.5 else 10, 0.95, p
		l.Shadows = true
	end
	for _, q in { { 34, 13, 0 }, { 47, 13, 0 }, { 60, 13, 0 }, { 82, 13, 0 }, { 12.5, 7, 0 }, { 12.5, 18, 0 }, { 12.5, 29, 0 }, { 12.5, 40, 0 } } do -- le jour gris qui passe par les vitraux
		local p = bloc(bat, LIEU * TOUR * CFrame.new(q[1], q[2], q[3]), Vector3.one * 0.2, "Jour")
		p.CanCollide, p.CanQuery = false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(186, 200, 214), if q[1] > 80 or q[1] < 20 then 10 else 20, if q[1] < 20 then 0.5 else 0.3, p
		l.Shadows = true
	end
end
local TRONC = { Platane = 1.1, Tilleul = 0.9, Automne = 1.05, Mort = 1.1 }
function C.plantes()
	local place, parc = workspace.Eglise, game.ServerStorage.QuartierKit.Parc
	for _, n in { "Arbres", "Herbes" } do
		if place:FindFirstChild(n) then place[n]:Destroy() end
		local d = Instance.new("Folder")
		d.Name, d.Parent = n, place
	end
	local function put(nom, cf, s, ou)
		for _, src in parc:GetChildren() do
			if src.Name ~= nom and not src.Name:match("^" .. nom .. "_") then continue end
			local p = src:Clone()
			p.Size = src.Size * s
			p.CFrame = cf * CFrame.new(src:GetAttribute("Offset").Position * s)
			p:SetAttribute("Offset", nil)
			p.Parent = ou
		end
	end
	for _, a in Plan.arbres do
		local y = C.y(a[2], a[4]) or a[3]
		local cf = CFrame.new(a[2], y - 0.5, a[4]) * CFrame.Angles(0, math.rad(a[5]), 0)
		put(a[1], cf, a[6], place.Arbres)
		local t = bloc(place.Collisions, cf * CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(10, TRONC[a[1]] * 2 * a[6], TRONC[a[1]] * 2 * a[6]), "Tronc")
		t.Shape = Enum.PartType.Cylinder
		t.Material = M.Wood
	end
	for _, h in Plan.herbes do put("Herbe", CFrame.new(h[1], (C.y(h[1], h[3]) or h[2]) - 0.12, h[3]) * CFrame.Angles(0, math.rad(h[4]), 0), h[5], place.Herbes) end
end
return C
