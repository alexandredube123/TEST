-- Les images de l'interface, découpées dans tes planches. { numéro, largeur, hauteur }
local A = {
	hud_hp = { 114392398460737, 1160, 128 }, hud_mana = { 131319165462096, 1160, 78 },
	fill_hp = { 90809909444912, 1076, 46 }, fill_mana = { 130068455234540, 1074, 47 }, fill_lost = { 107552075099432, 1074, 46 },
	slot = { 84351590974943, 245, 257 }, slot_on = { 119417488888699, 246, 257 }, slot_locked = { 71745553623641, 247, 257 },
	book_l = { 117337306662173, 589, 780 }, book_r = { 96714569484040, 589, 780 },
	tab_1 = { 97184667028176, 67, 37 }, tab_2 = { 138355123866103, 61, 35 }, tab_3 = { 71234281483390, 61, 36 }, tab_4 = { 74894088513042, 64, 35 },
	tarot_front = { 87715746346967, 268, 426 }, tarot_back = { 107747281577423, 257, 424 }, tarot_slot = { 138807558767946, 270, 441 }, tarot_locked = { 76559894183353, 269, 441 },
	card = { 127111777014382, 230, 372 }, card_common = { 129598336908551, 232, 374 }, card_rare = { 116673768885973, 230, 373 }, card_forbidden = { 117118301974391, 231, 374 }, card_back = { 123420695186000, 229, 372 },
}
-- planches du 28 décembre : tout est rangé dans trois grandes images. { image, x, y, largeur, hauteur, coin }
-- « coin » : la pièce est un cadre qui s'étire, ses coins gardent leur taille
local SHEETS = { "rbxassetid://112241917799958", "rbxassetid://82135410083622", "rbxassetid://77139198683998" }
local P = {
	bar = { 3, 4, 4, 88, 88, 30 },
	box_closed = { 1, 421, 604, 568, 136 },
	box_open = { 1, 301, 745, 560, 129 },
	brackets = { 3, 100, 4, 88, 88, 40 },
	cat_Body = { 2, 765, 202, 72, 72 },
	cat_Brows = { 2, 78, 288, 72, 72 },
	cat_Coat = { 2, 154, 288, 72, 72 },
	cat_Eyes = { 2, 917, 202, 72, 72 },
	cat_Glasses = { 2, 458, 288, 72, 72 },
	cat_Hair = { 2, 230, 288, 72, 72 },
	cat_Mouth = { 2, 2, 288, 72, 72 },
	cat_Nose = { 2, 841, 202, 72, 72 },
	cat_Outfit = { 2, 382, 288, 72, 72 },
	cat_Skin = { 2, 306, 288, 72, 72 },
	cross = { 2, 681, 432, 61, 61 },
	empty_card = { 1, 281, 2, 206, 338 },
	fam_common = { 2, 686, 364, 222, 61 },
	fam_legendary = { 2, 455, 432, 222, 61 },
	fam_rare = { 2, 228, 432, 223, 61 },
	fam_uncommon = { 2, 2, 432, 222, 61 },
	frame = { 2, 650, 2, 88, 88, 30 },
	frame_blue = { 2, 926, 2, 88, 88, 30 },
	frame_cool = { 2, 94, 110, 88, 88, 30 },
	frame_dim = { 2, 742, 2, 88, 88, 30 },
	frame_off = { 2, 2, 110, 88, 88, 30 },
	frame_on = { 2, 834, 2, 88, 88, 30 },
	hurt_dark = { 1, 491, 2, 512, 254 },
	hurt_light = { 1, 2, 346, 512, 254 },
	key = { 2, 686, 202, 75, 75 },
	key_hold = { 1, 865, 745, 118, 119 },
	load = { 2, 2, 497, 406, 56 },
	locked = { 1, 550, 346, 177, 178 },
	more = { 1, 727, 999, 28, 18 },
	note_closed = { 1, 170, 883, 175, 106 },
	note_open = { 1, 2, 883, 164, 112 },
	paper = { 2, 686, 557, 50, 50, 20 },
	paper_off = { 2, 827, 617, 42, 42, 16 },
	paper_on = { 2, 781, 617, 42, 42, 16 },
	paper_plain = { 2, 735, 617, 42, 42, 16 },
	picture_card = { 1, 2, 2, 275, 340 },
	plus = { 2, 811, 432, 58, 58 },
	reel = { 1, 2, 604, 415, 137 },
	reroll = { 2, 746, 432, 61, 60 },
	round = { 1, 731, 346, 156, 156 },
	scroll = { 1, 518, 346, 28, 219 },
	seal = { 2, 686, 617, 45, 45 },
	st_agony = { 1, 673, 883, 104, 104 },
	st_bleed = { 1, 349, 883, 104, 104 },
	st_book = { 2, 218, 2, 104, 104 },
	st_daze = { 1, 457, 883, 104, 104 },
	st_disarmed = { 1, 565, 883, 104, 104 },
	st_keyicon = { 2, 542, 2, 104, 104 },
	st_parry = { 1, 781, 883, 104, 104 },
	st_roll = { 1, 889, 883, 104, 104 },
	st_shop = { 2, 434, 2, 104, 104 },
	st_slide = { 2, 110, 2, 104, 104 },
	st_smoke = { 2, 2, 2, 104, 104 },
	st_wand = { 2, 326, 2, 104, 104 },
	status = { 1, 2, 745, 146, 134 },
	status_part = { 1, 152, 745, 145, 134 },
	strip = { 2, 990, 617, 30, 30, 10 },
	swatch = { 2, 952, 617, 34, 34, 12 },
	swatch_on = { 2, 534, 288, 70, 70, 30 },
	switch = { 2, 608, 288, 150, 66 },
	tab = { 2, 740, 557, 50, 50, 20 },
	tag = { 2, 186, 110, 180, 87 },
	title_l = { 1, 2, 999, 357, 22 },
	title_r = { 1, 363, 999, 360, 22 },
	turn_l = { 2, 913, 617, 35, 35 },
	turn_r = { 2, 873, 617, 36, 36 },
	wand_CrookedThorn = { 2, 2, 202, 680, 82 },
	wand_IronboundDuelist = { 2, 2, 364, 680, 64 },
	wand_ScholarAshwood = { 2, 2, 617, 680, 49 },
	wand_StandardIssue = { 2, 2, 557, 680, 56 },
}
local Art = { Images = A, Pieces = P, INK = Color3.fromRGB(58, 48, 40), CREAM = Color3.fromRGB(224, 212, 190), DIM = Color3.fromRGB(142, 142, 138), LINE = Color3.fromRGB(150, 146, 134) }
function Art.id(name) return "rbxassetid://" .. string.format("%d", A[name][1]) end
-- une image de la planche, à la largeur voulue, sans la déformer
function Art.image(name, width, props, parent)
	local a = A[name]
	local x = Instance.new("ImageLabel")
	x.Name, x.Image, x.BackgroundTransparency = name, Art.id(name), 1
	x.Size = UDim2.fromOffset(width, width * a[3] / a[2])
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
-- pose une pièce dans une image déjà créée
function Art.put(x, name)
	local p = P[name]
	x.Image, x.ImageRectOffset, x.ImageRectSize = SHEETS[p[1]], Vector2.new(p[2], p[3]), Vector2.new(p[4], p[5])
	if p[6] then
		x.ScaleType, x.SliceCenter = Enum.ScaleType.Slice, Rect.new(p[6], p[6], p[4] - p[6], p[5] - p[6])
	end
	return x
end
-- une pièce à la largeur voulue, sans la déformer (props.Size pour l'étirer)
function Art.piece(name, width, props, parent, class)
	local p = P[name]
	local x = Instance.new(class or "ImageLabel")
	x.Name, x.BackgroundTransparency = name, 1
	x.Size = UDim2.fromOffset(width, width * p[5] / p[4])
	Art.put(x, name)
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
-- habille un cadre ou un bouton : la pièce s'étire derrière son contenu. Rend une fonction pour changer d'état
function Art.skin(f, name, size)
	f.BackgroundTransparency = 1
	local x = Instance.new("ImageLabel")
	x.Name, x.BackgroundTransparency, x.Size, x.ZIndex, x.SliceScale = "Skin", 1, UDim2.fromScale(1, 1), -1, size or 1
	Art.put(x, name)
	x.Parent = f
	-- le texte d'un bouton passerait derrière l'image : une copie est écrite par-dessus et suit l'original
	if f:IsA("TextButton") or f:IsA("TextLabel") then
		local w = Instance.new("TextLabel")
		w.Name, w.BackgroundTransparency, w.Size, w.ZIndex = "Word", 1, UDim2.fromScale(1, 1), 3
		for _, k in { "Text", "TextSize", "TextColor3", "TextTransparency", "FontFace", "TextXAlignment" } do
			w[k] = f[k]
			f:GetPropertyChangedSignal(k):Connect(function() w[k] = f[k] end)
		end
		w.Parent = f
	end
	local now = name
	return function(to)
		if to ~= now then
			now = to
			Art.put(x, to)
		end
	end, x
end
-- bouton du jeu : ardoise, ou papier clair pour l'action principale
function Art.button(b, paper)
	local set = Art.skin(b, if paper then "paper_plain" else "frame", if paper then 1 else 0.62)
	b.TextColor3 = if paper then Art.INK else Art.CREAM
	local function on() if not b:GetAttribute("Off") then set(if paper then "paper_on" else "frame_blue") end end
	local function off() if not b:GetAttribute("Off") then set(if paper then "paper_plain" else "frame") end end
	b.MouseEnter:Connect(on) b.MouseLeave:Connect(off)
	b.SelectionGained:Connect(on) b.SelectionLost:Connect(off)
	return set
end
function Art.all()
	local l = {}
	for name in A do table.insert(l, Art.id(name)) end
	for _, id in SHEETS do table.insert(l, id) end
	return l
end
return Art
