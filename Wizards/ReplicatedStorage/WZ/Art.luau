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
local Art = { Images = A }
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
function Art.all()
	local l = {}
	for name in A do table.insert(l, Art.id(name)) end
	return l
end
return Art
