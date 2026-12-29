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
-- planche 4 : 1 pixel de dessin = 1 pixel d'image. Coin 0 : dessin lisse (icône, baguette)
local SHEETS = { "rbxassetid://112241917799958", "rbxassetid://82135410083622", "rbxassetid://77139198683998", "rbxassetid://98845538994659" }
local P = {
	wand_ScholarAshwood_s = { 4, 2, 426, 300, 22, 0 },
	x = { 4, 389, 397, 23, 23 },
	wand_StandardIssue_s = { 4, 2, 397, 300, 25, 0 },
	wand_IronboundDuelist_s = { 4, 194, 365, 300, 28, 0 },
	wand_CrookedThorn_s = { 4, 144, 316, 300, 36, 0 },
	bar = { 4, 130, 365, 28, 28, 11 },
	box_closed = { 1, 421, 604, 568, 136 },
	box_open = { 1, 301, 745, 560, 129 },
	brackets = { 4, 162, 365, 28, 28, 11 },
	cat_Body = { 4, 2, 266, 46, 46, 0 },
	cat_Brows = { 4, 202, 266, 46, 46, 0 },
	cat_Coat = { 4, 252, 266, 46, 46, 0 },
	cat_Eyes = { 4, 102, 266, 46, 46, 0 },
	cat_Glasses = { 4, 452, 266, 46, 46, 0 },
	cat_Hair = { 4, 302, 266, 46, 46, 0 },
	cat_Mouth = { 4, 152, 266, 46, 46, 0 },
	cat_Nose = { 4, 52, 266, 46, 46, 0 },
	cat_Outfit = { 4, 402, 266, 46, 46, 0 },
	cat_Skin = { 4, 352, 266, 46, 46, 0 },
	cross = { 4, 463, 426, 20, 20 },
	empty_card = { 4, 2, 2, 118, 196 },
	fam_common = { 4, 306, 426, 74, 21 },
	fam_legendary = { 4, 384, 426, 75, 21 },
	fam_rare = { 4, 105, 452, 75, 20 },
	fam_uncommon = { 4, 26, 452, 75, 20 },
	frame = { 4, 448, 316, 28, 28, 11 },
	frame_blue = { 4, 34, 365, 28, 28, 11 },
	frame_cool = { 4, 98, 365, 28, 28, 11 },
	frame_dim = { 4, 2, 365, 28, 28, 11 },
	frame_off = { 4, 66, 365, 28, 28, 11 },
	frame_on = { 4, 480, 316, 28, 28, 11 },
	hurt_dark = { 1, 491, 2, 512, 254 },
	hurt_light = { 1, 2, 346, 512, 254 },
	key = { 4, 2, 452, 20, 20 },
	key_hold = { 1, 865, 745, 118, 119 },
	load = { 2, 2, 497, 406, 56 },
	locked = { 1, 550, 346, 177, 178 },
	more = { 4, 381, 452, 9, 6 },
	note_closed = { 1, 170, 883, 175, 106 },
	note_open = { 1, 2, 883, 164, 112 },
	paper = { 4, 207, 452, 16, 16, 6 },
	paper_off = { 4, 283, 452, 14, 15, 5 },
	paper_on = { 4, 265, 452, 14, 15, 5 },
	paper_plain = { 4, 247, 452, 14, 15, 5 },
	picture_card = { 1, 2, 2, 275, 340 },
	plus = { 4, 184, 452, 19, 19 },
	reel = { 4, 2, 316, 138, 45 },
	reroll = { 4, 487, 426, 20, 20 },
	round = { 4, 124, 2, 70, 70 },
	scroll = { 1, 518, 346, 28, 219 },
	seal = { 4, 301, 452, 15, 15 },
	st_agony = { 4, 390, 2, 60, 60, 0 },
	st_bleed = { 4, 198, 2, 60, 60, 0 },
	st_book = { 4, 258, 202, 60, 60, 0 },
	st_daze = { 4, 262, 2, 60, 60, 0 },
	st_disarmed = { 4, 326, 2, 60, 60, 0 },
	st_keyicon = { 4, 450, 202, 60, 60, 0 },
	st_parry = { 4, 2, 202, 60, 60, 0 },
	st_roll = { 4, 66, 202, 60, 60, 0 },
	st_shop = { 4, 386, 202, 60, 60, 0 },
	st_slide = { 4, 194, 202, 60, 60, 0 },
	st_smoke = { 4, 130, 202, 60, 60, 0 },
	st_wand = { 4, 322, 202, 60, 60, 0 },
	status = { 1, 2, 745, 146, 134 },
	status_part = { 1, 152, 745, 145, 134 },
	strip = { 4, 367, 452, 10, 10, 4 },
	swatch = { 4, 320, 452, 11, 11, 4 },
	swatch_on = { 4, 306, 397, 24, 24, 10 },
	switch = { 4, 334, 397, 51, 23 },
	tab = { 4, 227, 452, 16, 16, 6 },
	tag = { 2, 186, 110, 180, 87 },
	title_l = { 1, 2, 999, 357, 22 },
	title_r = { 1, 363, 999, 360, 22 },
	turn_l = { 4, 335, 452, 12, 11 },
	turn_r = { 4, 351, 452, 12, 11 },
	wand_CrookedThorn = { 2, 2, 202, 680, 82 },
	wand_IronboundDuelist = { 2, 2, 364, 680, 64 },
	wand_ScholarAshwood = { 2, 2, 617, 680, 49 },
	wand_StandardIssue = { 2, 2, 557, 680, 56 },
}
local Art = { Images = A, Pieces = P, INK = Color3.fromRGB(58, 48, 40), CREAM = Color3.fromRGB(224, 212, 190), DIM = Color3.fromRGB(142, 142, 138), LINE = Color3.fromRGB(150, 146, 134) }
function Art.id(name) return "rbxassetid://" .. string.format("%d", A[name][1]) end
-- netteté : un pixel de dessin couvre toujours un nombre entier de pixels d'écran, jamais 1,5
local want = setmetatable({}, { __mode = "k" }) -- { nom, taille voulue d'un pixel, taille libre }
local function zoom(x)
	local s = 1
	while x and not x:IsA("LayerCollector") do
		local u = x:FindFirstChildOfClass("UIScale")
		if u then s *= u.Scale end
		x = x.Parent
	end
	return s
end
local function snap(x)
	local w = want[x]
	local p = w and P[w[1]]
	if not p or p[1] ~= 4 or p[6] == 0 or not x.Parent then return end
	local s = zoom(x)
	local k = math.max(1, math.round(w[2] * s))
	if p[6] then
		local small = math.min(x.AbsoluteSize.X, x.AbsoluteSize.Y)
		if small > 0 then k = math.clamp(k, 1, math.max(1, small // (2 * p[6]))) end
		x.SliceScale = k / s
	elseif w[3] then
		x.Size = UDim2.fromOffset(p[4] * k / s, p[5] * k / s)
	end
end
local function crisp(x, name, size, free)
	want[x] = { name, size, free }
	x:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() snap(x) end)
	task.defer(snap, x)
end
function Art.grain(x, size) -- change la taille voulue d'un pixel de dessin
	if want[x] then want[x][2] = size snap(x) end
end
-- le joueur peut demander un texte plus gros dans Roblox : on l'accepte, mais jamais au point de sortir des cases
function Art.guard(gui)
	local function add(t)
		if not (t:IsA("TextLabel") or t:IsA("TextButton")) or t:FindFirstChildOfClass("UITextSizeConstraint") then return end
		local c = Instance.new("UITextSizeConstraint")
		local function fit() c.MaxTextSize = math.ceil(t.TextSize * (if t.TextScaled then 1 else 1.12)) end
		if t:GetAttribute("Max") then c.MaxTextSize = t:GetAttribute("Max") else fit() t:GetPropertyChangedSignal("TextSize"):Connect(fit) end
		c.Parent = t
	end
	for _, t in gui:GetDescendants() do add(t) end
	gui.DescendantAdded:Connect(add)
end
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
	if p[1] == 4 then
		x.ResampleMode = if p[6] == 0 then Enum.ResamplerMode.Default else Enum.ResamplerMode.Pixelated
		if want[x] then want[x][1] = name end
	end
	if p[6] and p[6] > 0 then
		x.ScaleType, x.SliceCenter = Enum.ScaleType.Slice, Rect.new(p[6], p[6], p[4] - p[6], p[5] - p[6])
	end
	if want[x] then snap(x) end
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
	if p[1] == 4 and p[6] ~= 0 then crisp(x, name, if p[6] then x.SliceScale * 3 else width / p[4], not (props and props.Size)) end
	return x
end
-- habille un cadre ou un bouton : la pièce s'étire derrière son contenu. Rend une fonction pour changer d'état
function Art.skin(f, name, size)
	f.BackgroundTransparency = 1
	local x = Instance.new("ImageLabel")
	x.Name, x.BackgroundTransparency, x.Size, x.ZIndex, x.SliceScale = "Skin", 1, UDim2.fromScale(1, 1), -1, size or 1
	Art.put(x, name)
	x.Parent = f
	if P[name][1] == 4 then crisp(x, name, (size or 1) * 3) end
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
-- carte vide : quatre coins gravés et des tirets, à la bonne taille quel que soit l'écran. Rend une fonction pour la teinter
function Art.dashed(f, w, h, s)
	local p, u = P.empty_card, math.max(1, math.round(3 * s)) / s
	local all = {}
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		local c = Instance.new("ImageLabel")
		c.BackgroundTransparency, c.ResampleMode, c.Image = 1, Enum.ResamplerMode.Pixelated, SHEETS[4]
		c.ImageRectOffset, c.ImageRectSize = Vector2.new(p[2] + x * (p[4] - 12), p[3] + y * (p[5] - 12)), Vector2.new(12, 12)
		c.AnchorPoint, c.Position, c.Size = Vector2.new(x, y), UDim2.fromScale(x, y), UDim2.fromOffset(12 * u, 12 * u)
		c.Parent = f
		table.insert(all, { c, "ImageColor3" })
	end
	local function row(len, across)
		local n = (len / u - 24 + 3) // 8
		local from = (len / u - (n * 8 - 3)) / 2
		for k = 0, n - 1 do
			for side = 0, 1 do
				local d = Instance.new("Frame")
				local at, off = (from + k * 8) * u, if side == 0 then u else -2 * u
				d.BorderSizePixel = 0
				d.Size = if across then UDim2.fromOffset(5 * u, u) else UDim2.fromOffset(u, 5 * u)
				d.Position = if across then UDim2.new(0, at, side, off) else UDim2.new(side, off, 0, at)
				d.Parent = f
				table.insert(all, { d, "BackgroundColor3" })
			end
		end
	end
	row(w, true) row(h, false)
	return function(c)
		for _, x in all do x[1][x[2]] = c end
	end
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
