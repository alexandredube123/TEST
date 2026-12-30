-- Tout ce qu'on peut choisir dans le menu d'apparence.
-- Pour ajouter une pièce, il suffit d'ajouter une ligne dans la bonne liste.
-- L'ordre compte : la sauvegarde garde le numéro, donc toujours ajouter à la fin.
local HttpService = game:GetService("HttpService")

local function id(n) return "rbxassetid://" .. n end
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local L = {}

L.Lists = {
	-- visage : { name = "Calm", img = id(...), tint = id(...) }  (tint = partie grise à recolorer, facultatif)
	Eyes = {
		{ name = "Calm", img = id(110601688294072), tint = id(78516097672867) },
		{ name = "Round", img = id(122318425729101), tint = id(72870433397432) },
		{ name = "Sleepy", img = id(115470874049526), tint = id(78553102598601) },
		{ name = "Sharp", img = id(75548071061128), tint = id(101109290421330) },
		{ name = "Gentle", img = id(85771265845691), tint = id(94741394824161) },
		{ name = "Tired", img = id(114024586437436), tint = id(77574807659337) },
		{ name = "Startled", img = id(118802547836729), tint = id(110544686939416) },
		{ name = "Cat", img = id(126015151883414), tint = id(101149076412632) },
		{ name = "Sleepless", img = id(139136376493488), tint = id(131703293801789) },
		{ name = "Old", img = id(98549974928011), tint = id(89642043820959) },
		{ name = "Scarred", img = id(95275824388511), tint = id(77084056733793) },
		{ name = "Pale", img = id(88320334618238) },
	},
	-- sourcils : gris clair, la couleur des cheveux les teinte
	Brows = {
		{ name = "Natural", tint = id(123240279691508) },
		{ name = "Thick", tint = id(94366406247586) },
		{ name = "Thin", tint = id(104986117408330) },
		{ name = "Angry", tint = id(137553545677727) },
		{ name = "Worried", tint = id(89522873159929) },
	},
	Nose = {
		{ name = "Straight", img = id(83559562095358) },
		{ name = "Short", img = id(82063684204171) },
		{ name = "Long", img = id(135326687295998) },
		{ name = "Broad", img = id(74216919647070) },
		{ name = "Hooked", img = id(103348674576152) },
		{ name = "Broken", img = id(115903010302647) },
	},
	Mouth = {
		{ name = "Neutral", img = id(92910064617567) },
		{ name = "Smile", img = id(96808645484589) },
		{ name = "Smirk", img = id(106220282495557) },
		{ name = "Stern", img = id(109886588882171) },
		{ name = "Parted", img = id(84431904152209) },
	},
	-- cheveux : { name = "Mullet", mesh = "nom du modèle dans WZ.Hair" }
	Hair = {
		{ name = "Curtains", mesh = "Curtains" },
		{ name = "Messy", mesh = "Messy" },
		{ name = "Side part", mesh = "Sidepart" },
		{ name = "Curly", mesh = "Curly" },
		{ name = "Layered", mesh = "Layered" },
		{ name = "Feathered", mesh = "Feathered" },
		{ name = "Long straight", mesh = "Straight" },
		{ name = "Half up", mesh = "Halfup" },
	},
	-- tenues : un dossier de WZ.Outfits. Dessins 2D posés à plat sur chaque face du membre, sans volume.
	-- Roblox réduit les chemises classiques à 64 pixels par stud ; ici il y en a 256
	Outfit = {
		{ name = "Knit jumper", model = "Jumper" },
		{ name = "Grey hoodie", model = "Hoodie" },
		{ name = "Argyle", model = "Argyle" },
		{ name = "Punk tartan", model = "Punk" },
		{ name = "Mohair cardigan", model = "Cardigan" },
		{ name = "Fair Isle", model = "Fairisle" },
	},
	-- manteaux : un dossier de WZ.Coats, en volume, portés par-dessus la tenue
	Coat = {
		{ name = "None" },
		{ name = "Brown corduroy", model = "Corduroy" },
		{ name = "Denim jacket", model = "Jean" },
	},
	-- lunettes : un dossier de WZ.Glasses (monture et verres)
	Glasses = {
		{ name = "None" },
		{ name = "Round metal", model = "Round" },
		{ name = "Tortoiseshell", model = "Square" },
		{ name = "Taped", model = "Taped" },
	},
	Skin = {
		rgb(244, 212, 184), rgb(232, 190, 156), rgb(216, 165, 131), rgb(190, 135, 100),
		rgb(160, 108, 78), rgb(128, 84, 60), rgb(96, 62, 46), rgb(68, 45, 36),
	},
	HairColor = {
		rgb(34, 28, 28), rgb(62, 42, 32), rgb(98, 64, 42), rgb(142, 98, 58), rgb(196, 156, 98), rgb(224, 200, 152),
		rgb(150, 66, 36), rgb(108, 40, 34), rgb(142, 138, 134), rgb(218, 214, 206),
	},
	EyeColor = {
		rgb(84, 56, 38), rgb(132, 92, 48), rgb(104, 116, 62), rgb(72, 108, 84),
		rgb(82, 118, 148), rgb(120, 136, 146), rgb(56, 58, 66), rgb(122, 78, 108),
	},
}
L.Lists.Body = { { name = "Male" }, { name = "Female", female = true } }
L.Default = { Body = 1, Eyes = 1, Brows = 1, Nose = 1, Mouth = 1, Hair = 1, Glasses = 1, Outfit = 1, Coat = 1, Skin = 2, HairColor = 2, EyeColor = 1 }

-- rend toujours un look valide, peu importe ce qu'on reçoit
function L.clean(t)
	local out = {}
	for k, def in L.Default do
		local v = type(t) == "table" and t[k] or nil
		if type(v) ~= "number" or v ~= v or v % 1 ~= 0 or v < 1 or v > math.max(#L.Lists[k], 1) then v = def end
		out[k] = v
	end
	return out
end
function L.random()
	local out = {}
	for k, list in L.Lists do out[k] = math.random(math.max(#list, 1)) end
	return out
end
function L.read(player)
	local ok, t = pcall(function() return HttpService:JSONDecode(player:GetAttribute("Look")) end)
	return L.clean(ok and t or nil)
end

local FACE = { { "Nose", 1 }, { "Mouth", 2 }, { "Eyes", 3, "EyeColor" }, { "Brows", 4, "HairColor" } }
local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function one(char, class)
	local x = char:FindFirstChildOfClass(class)
	if not x then
		x = Instance.new(class)
		x.Parent = char
	end
	return x
end

function L.apply(char, look)
	look = L.clean(look)
	local head = char:FindFirstChild("Head")
	if not head then return end

	-- corps : une femme a le torse « Woman » classique ; les bras et les jambes sont les mêmes
	local female = L.Lists.Body[look.Body].female
	char:SetAttribute("Female", female) -- la fumée et le grimoire s'en servent
	local shapes = script.Parent.Woman

	-- peau
	local skin = L.Lists.Skin[look.Skin]
	local bc = one(char, "BodyColors")
	bc.HeadColor3, bc.TorsoColor3 = skin, skin
	bc.LeftArmColor3, bc.RightArmColor3 = skin, skin
	bc.LeftLegColor3, bc.RightLegColor3 = skin, skin
	for _, n in LIMBS do
		if char:FindFirstChild(n) then char[n].Color = skin end
	end

	-- les vêtements Roblox du joueur (chemise, pantalon, t-shirt) laissent la place à la tenue
	for _, x in char:GetChildren() do
		if x:IsA("Clothing") or x:IsA("ShirtGraphic") then x:Destroy() end
	end
	for _, x in char.Torso:GetChildren() do
		if x:IsA("Decal") then x:Destroy() end
	end

	-- visage : une image par morceau, posée sur la tête
	-- sur la tête d'origine, Roblox réduit les images. On la remplace donc par une tête de même forme,
	-- couleur peau, et le visage est dessiné directement dessus : rien ne flotte, même de profil
	for _, x in char:GetChildren() do
		if x:GetAttribute("LookPart") then x:Destroy() end
	end
	local function wear(src, limb)
		local p = src:Clone()
		p.Anchored = false
		p:SetAttribute("LookPart", true)
		p.CFrame = limb.CFrame * (src:GetAttribute("Offset") or CFrame.identity)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = limb, p
		w.Parent = p
		return p
	end
	local plate = wear(script.Parent.FacePlate, head)
	-- chaque œil a sa plaque : l'image tient les deux yeux, un par moitié, donc ils sont 2,5 fois plus nets
	local eyes = { wear(script.Parent.EyeA, head), wear(script.Parent.EyeB, head) }
	local any = false
	for _, f in FACE do
		local item = L.Lists[f[1]][look[f[1]]]
		if item then
			any = true
			for i, img in { item.img or false, item.tint or false } do
				if img then
					local d = Instance.new("Decal")
					d.Name = f[1]
					d.Face = Enum.NormalId.Front
					d.Texture = img
					d.ZIndex = f[2] * 2 + i
					if i == 2 and f[3] then d.Color3 = L.Lists[f[3]][look[f[3]]] end
					if f[1] == "Eyes" then
						d.UVScale = Vector2.new(1, 0.5)
						local e = d:Clone()
						e.UVOffset = Vector2.new(0, 0.5)
						d.Parent, e.Parent = eyes[1], eyes[2]
					else
						d.Parent = plate
					end
				end
			end
		end
	end
	-- le visage Roblox reste tant qu'il n'y a pas de pièces
	local old = head:FindFirstChild("face")
	if old then old.Transparency = if any then 1 else 0 end
	plate.Color = skin
	plate.Name = "Face"
	head.Transparency = 1
	plate.Parent = char
	eyes[1].Parent, eyes[2].Parent = char, char

	-- tenue, puis cheveux
	-- un uniforme donné par le jeu (attribut Uniform) passe avant la tenue choisie, et se porte sans manteau
	local uniform = char:GetAttribute("Uniform")
	if not (uniform and script.Parent.Outfits:FindFirstChild(uniform)) then uniform = nil end
	local outfit = if uniform then { model = uniform } else L.Lists.Outfit[look.Outfit]
	char:SetAttribute("Outfit", outfit and outfit.model) -- la fumée s'en sert pour la couleur des morceaux
	local wardrobe = outfit and script.Parent.Outfits:FindFirstChild(outfit.model)
	for _, src in wardrobe and wardrobe:GetChildren() or {} do
		local limb = char:FindFirstChild(src.Name)
		if limb then
			local curvy = female and src.Name == "Torso"
			local p = wear(if curvy then shapes.Torso else src, limb)
			if curvy then src.SurfaceAppearance:Clone().Parent = p end -- même forme que l'original, avec l'image de cette tenue
			p.Name = "Wear" .. src.Name:gsub(" ", "")
			p.Color = skin -- visible au col et aux mains, là où le dessin est transparent
			limb.Transparency = 1
			p.Parent = char
		end
	end
	local coat = if uniform then nil else L.Lists.Coat[look.Coat]
	char:SetAttribute("Coat", coat and coat.model)
	local rack = coat and coat.model and script.Parent.Coats:FindFirstChild(coat.model)
	for _, src in rack and rack:GetChildren() or {} do
		local limb = char:FindFirstChild(src:GetAttribute("Limb") or src.Name)
		if limb then
			local p = wear(if female and src.Name == "Torso" and shapes:FindFirstChild(coat.model) then shapes[coat.model] else src, limb)
			p.Name = "Coat" .. src.Name:gsub(" ", "")
			p.Parent = char
		end
	end
	local specs = L.Lists.Glasses[look.Glasses]
	local pair = specs and specs.model and script.Parent.Glasses:FindFirstChild(specs.model)
	for _, src in pair and pair:GetChildren() or {} do
		local p = wear(src, head)
		p.Name = "Glasses" .. src.Name
		p.Parent = char
	end
	local hair = L.Lists.Hair[look.Hair]
	local src = hair and script.Parent.Hair:FindFirstChild(hair.mesh or "")
	if src then
		local h = src:Clone()
		h.Name = "Hair"
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.Massless = false, false, false, false, true
		-- la texture des mèches est grise : la couleur choisie la teinte, un peu éclaircie pour rester fidèle à la pastille
		local c = L.Lists.HairColor[look.HairColor]
		local k = math.min(1.25, 0.84 / math.max(c.R, c.G, c.B)) -- les blonds et les blancs gardent leurs détails en plein soleil
		h.SurfaceAppearance.Color = Color3.new(c.R * k, c.G * k, c.B * k)
		h:SetAttribute("LookPart", true)
		h:SetAttribute("Style", hair.mesh) -- la fumée a une version découpée de chaque coupe
		h.CFrame = head.CFrame * (src:GetAttribute("Offset") or CFrame.identity)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, h
		w.Parent = h
		h.Parent = char
	end
	L.cape(char, char:GetAttribute("Cape"))
end

-- la cape, par-dessus tout le reste : nil, "Open" (capuche baissée, masque à la hanche) ou "Closed" (capuche relevée, masque sur le visage).
-- Le manteau est enlevé dessous. Ici, seulement l'état de départ ; Cape fait bouger la capuche, le masque et les cheveux
L.MaskHip = CFrame.new(-0.1, 0.02, 0.04) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(7))
-- sous le masque, le visage et les lunettes s'effacent mais la tête reste, toute noire : la capuche n'a jamais l'air vide
local NIGHT = Color3.fromRGB(5, 5, 6)
function L.masked(char, on)
	for _, x in char:GetChildren() do
		if not (x.Name == "Face" or x.Name:find("^Eye") or x.Name:find("^Glasses")) or not x:GetAttribute("LookPart") then continue end
		for _, p in { x, table.unpack(x:GetChildren()) } do
			if not (p:IsA("BasePart") or p:IsA("Decal")) then continue end
			if p.Name == "Face" then
				if on then
					p:SetAttribute("Bare", p:GetAttribute("Bare") or p.Color)
					p.Color = NIGHT
				elseif p:GetAttribute("Bare") then
					p.Color = p:GetAttribute("Bare")
					p:SetAttribute("Bare", nil)
				end
			elseif on then
				p:SetAttribute("Clear", p:GetAttribute("Clear") or p.Transparency)
				p.Transparency = 1
			elseif p:GetAttribute("Clear") then
				p.Transparency = p:GetAttribute("Clear")
				p:SetAttribute("Clear", nil)
			end
		end
	end
end
-- les masques : le nom choisi et sa pièce dans WZ.Masks (ses couches de fumée portent le même nom)
L.Masks = { Saint = "Mask", Sorrow = "Mask2" }
function L.cape(char, kind)
	local kit = script.Parent.Capes
	local torso, head, leg = char:FindFirstChild("Torso"), char:FindFirstChild("Head"), char:FindFirstChild("Left Leg")
	if not kind or not torso or not head or not leg then return end
	local up = kind == "Closed"
	for _, x in char:GetChildren() do
		if x:GetAttribute("LookPart") and x.Name:find("^Coat") then x:Destroy() end
	end
	char:SetAttribute("Coat", nil)
	-- le masque d'abord : le tissu le cherche quand la cape arrive
	local style = L.Masks[char:GetAttribute("Mask") or ""] or L.Masks.Saint
	local mask = script.Parent.Masks[style]:Clone()
	mask.Name = "Mask"
	mask:SetAttribute("Layer", style)
	mask:SetAttribute("LookPart", true)
	local at = if up then head else leg
	local hold = Instance.new("Weld")
	hold.Part0, hold.Part1, hold.C0 = at, mask, if up then mask:GetAttribute("Offset") else L.MaskHip * mask:GetAttribute("Offset")
	mask.CFrame = at.CFrame * hold.C0
	hold.Parent = mask
	mask.Anchored, mask.Parent = false, char
	for _, src in kit:GetChildren() do
		local p = src:Clone()
		p:SetAttribute("LookPart", true)
		p.CFrame = torso.CFrame * src:GetAttribute("Offset")
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = torso, p
		w.Parent = p
		p.Anchored, p.Parent = false, char
	end
	if up then
		L.masked(char, true)
		if char:FindFirstChild("Hair") then char.Hair.Transparency = 1 end
	end
end

return L
