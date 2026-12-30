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
local PIERRE = { mur = { 71161367406973, 128683067675089 }, roche = { 108798147684978, 102734839290722 }, paves = { 109536814681552, 138294134591971 } }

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
					local y = h[b][a] + (if dh then dh[b][a] else 0)
					local m = SOL[Plan.m:sub((b - 1) * Plan.nx + a, (b - 1) * Plan.nx + a)][1]
					local ravin = b > 60 and a > 16 and a < 132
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
			if hi - lo > 5 then table.insert(steep, { j, i }) else flat, sum = flat + 1, sum + out[j][i] end
		end
	end
	for _, q in steep do out[q[1]][q[2]] = sum / flat end
	return out, e / n, mx
end

---------------------------------------------------------------- pièces
function C.kit(ids)
	local dir = kit:FindFirstChild("Pieces") or Instance.new("Folder")
	dir.Name, dir.Parent = "Pieces", kit
	for _, id in ids do
		local m = game:GetService("InsertService"):LoadAsset(id)
		for _, p in m:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			p:ClearAllChildren()
			local old = dir:FindFirstChild(p.Name)
			if old then old:Destroy() end
			local mat = p.Name:match("__(.+)$") or (if p.Name:match("^Allee") then "paves" else "roche")
			local s = Instance.new("SurfaceAppearance")
			s.ColorMap, s.NormalMap, s.RoughnessMap, s.Parent = url(PIERRE[mat][1]), url(PIERRE[mat][2]), MATT, p
			p.TextureID, p.Material, p.Color = "", M.Slate, Color3.new(1, 1, 1)
			p.Anchored, p.CanTouch = true, false
			p.CollisionFidelity = if p.Name:match("^Falaise") or p.Name:match("^Pilier") or p.Name:match("^Bloc") or p.Name == "Dalle" then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Box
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
	for i = 1, 3 do
		local p = dir["Allee" .. i]:Clone()
		p.CFrame = CFrame.new(p:GetAttribute("Offset"))
		p:SetAttribute("Offset", nil)
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		p.Parent = place.Chemin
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
