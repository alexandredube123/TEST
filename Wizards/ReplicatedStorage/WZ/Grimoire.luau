-- L'interface du grimoire ouvert. Elle montre seulement ce qui existe déjà ; le reste des pages est vide.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Art = require(script.Parent:WaitForChild("Art"))
local Cfg = require(script.Parent:WaitForChild("Config"))
local Son = require(script.Parent:WaitForChild("Son"))
local Families = require(script.Parent:WaitForChild("Families"))
local Barre = require(script.Parent:WaitForChild("Barre"))
local player = Players.LocalPlayer
local PENCIL, FAINT, CREAM = Color3.fromRGB(48, 42, 40), Color3.fromRGB(116, 100, 84), Color3.fromRGB(222, 211, 186)
local HAND = Font.fromEnum(Enum.Font.IndieFlower)
HAND.Weight = Enum.FontWeight.Bold
local SHEET = "rbxassetid://70901476977622" -- les cinq livres ouverts (un par section) et la feuille qui tourne
local BW, BH, U = 354, 222, 3.6 -- le livre en pixels de dessin, et ce que vaut un pixel dans la mise en page
local W, H, PAGES = 1274, 799, 8
local LEFT, RIGHT, TOP, WIDE = 126, 682, 78, 400 -- marges tracées sur les pages

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function write(parent, str, x, y, size, props)
	local t = new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(WIDE, size + 6), BackgroundTransparency = 1, FontFace = HAND, Text = str, TextSize = size, TextColor3 = PENCIL, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end
local function line(parent, x, y, w, colour)
	return new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 2), BackgroundColor3 = colour or FAINT, BorderSizePixel = 0 }, parent)
end
local function title(page, x, str)
	write(page, str, x, TOP - 2, 54)
	line(page, x, TOP + 62, WIDE)
end

local gui = new("ScreenGui", { Name = "Grimoire", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local dim = new("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false }, gui)
local book = new("Frame", { Name = "Book", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Active = true }, dim)
local scale = new("UIScale", {}, book)
local cover = new("ImageLabel", { Name = "Cover", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = SHEET, ImageRectSize = Vector2.new(BW, BH), ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = 0 }, dim)
local page -- ce qui est écrit ; refait à chaque section, puis séparé en page gauche et page droite
local halves -- { gauche, droite }
local leafBox = new("Frame", { Name = "Leaf", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, book)

local TABS = {}
-- une page qui tourne : entendu par les autres aussi près de lui, comme un vrai livre
local function turn()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then Son.Cue("Page", root) end
end
local chosen = 1 -- page de sort choisie
local current = 1
-- la feuille qui tourne : des bandes de la vraie page, posées le long d'une feuille courbée vue de face
local STRIPS, PAGE_W, PAGE_Y, PAGE_H, TURN = 37, 533, 48, 702, 0.5
local strips = {}
for i = 1, STRIPS do
	strips[i] = new("ImageLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = i, Image = SHEET, ImageRectSize = Vector2.new(4, 195), ResampleMode = Enum.ResamplerMode.Pixelated }, leafBox)
end
local shade = new("Frame", { BackgroundColor3 = Color3.fromRGB(30, 20, 14), BorderSizePixel = 0, Visible = false, ZIndex = 0 }, leafBox)
local function pose(u) -- u : 0 à plat à droite, 1 à plat à gauche
	local angle = math.pi * u
	local x, z = 0, 0
	local w = PAGE_W / STRIPS
	for i, s in strips do
		-- la feuille plie : le bord traîne derrière le reste
		local a = math.clamp(angle - math.sin(angle) * 1.15 * ((i - 0.5) / STRIPS - 0.25), 0, math.pi)
		local nx, nz = x + math.cos(a) * w, z + math.sin(a) * w
		local front = nx >= x
		local near = 1 + (z + nz) / 2 / 2600 -- plus près de l'oeil : un peu plus grand
		local xa, xb = x * (1 + z / 2600), nx * (1 + nz / 2600)
		local x0, x1 = math.min(xa, xb), math.max(xa, xb)
		s.Position = UDim2.fromOffset(W / 2 + x0 - 1.5, PAGE_Y + PAGE_H / 2 * (1 - near))
		s.Size = UDim2.fromOffset(x1 - x0 + 3, PAGE_H * near)
		s.ImageRectOffset = Vector2.new(if front then 356 + (i - 1) * 4 else 508 + 148 - i * 4, 448)
		local light = if front then 0.7 + 0.3 * math.cos(a) else 0.74 - 0.26 * math.cos(a)
		s.ImageColor3 = Color3.new(light, light, light)
		s.ZIndex = if front then i else 2 * STRIPS + i
		x, z = nx, nz
	end
	local reach = x * 1.12
	shade.Position = UDim2.fromOffset(W / 2 + math.min(reach, 0), PAGE_Y)
	shade.Size = UDim2.fromOffset(math.abs(reach), PAGE_H)
	shade.BackgroundTransparency = 1 - 0.28 * math.sin(angle)
end
local function visible(on)
	for _, s in strips do s.Visible = on end
	shade.Visible = on
end
local flip -- la page en train de tourner
local function land()
	if not flip then return end
	flip.loop:Disconnect()
	for _, x in flip.old do x:Destroy() end
	flip = nil
	visible(false)
	for _, x in halves do x.Visible = true end
end
local function show(i, still)
	land()
	local dir = if i > current then 1 else -1
	still = still or i == current or not halves
	current = i
	for n, t in TABS do t.mark(n == i) end
	cover.ImageRectOffset = Vector2.new((i - 1) % 2 * 356, (i - 1) // 2 * 224)
	local old = halves
	page = new("Frame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, book)
	TABS[i].draw()
	local right = new("Frame", { Name = "PageRight", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, book)
	for _, x in page:GetChildren() do
		if x:IsA("GuiObject") and x.Position.X.Offset >= W / 2 then x.Parent = right end
	end
	halves = { page, right }
	if still then
		for _, x in old or {} do x:Destroy() end
		return
	end
	-- sous la feuille : la nouvelle page du côté qu'elle quitte, l'ancienne du côté où elle va se poser
	local leave, arrive = if dir == 1 then 2 else 1, if dir == 1 then 1 else 2
	old[leave].Visible = false
	halves[arrive].Visible = false
	pose(if dir == 1 then 0 else 1)
	visible(true)
	local t = 0
	flip = { old = old }
	flip.loop = game:GetService("RunService").RenderStepped:Connect(function(dt)
		t += dt / TURN
		if t >= 1 then return land() end
		local u = t * t * (3 - 2 * t)
		pose(if dir == 1 then u else 1 - u)
	end)
end

local placeBar -- plus bas
local function spells()
	title(page, LEFT, "Spells")
	for i = 1, PAGES do
		local name = Cfg.Slots[i]
		local spell = name and Cfg.Spells[name]
		local y = TOP + 72 + (i - 1) * 64
		local b = new("TextButton", { Name = "Row" .. i, Position = UDim2.fromOffset(LEFT, y), Size = UDim2.fromOffset(WIDE, 60), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = spell ~= nil }, page)
		local t = write(b, if spell then spell.name else "blank page", 6, 8, 37, { TextColor3 = if spell then PENCIL else FAINT })
		local place = name and table.find(Barre.list, name)
		if place then write(b, Barre.key(place), 0, 14, 28, { TextColor3 = FAINT, TextXAlignment = Enum.TextXAlignment.Right }) end -- sa touche
		if i < PAGES then line(b, 0, 59, WIDE, Color3.fromRGB(214, 200, 174)) end
		if spell then
			local mark = line(b, 6, 48, t.TextBounds.X / scale.Scale, PENCIL)
			mark.Visible = chosen == i
			b.MouseEnter:Connect(function() mark.Visible = true end)
			b.MouseLeave:Connect(function() mark.Visible = chosen == i end)
			b.Activated:Connect(function()
				if chosen ~= i then turn() end
				chosen = i
				show(1, true)
			end)
		end
	end
	local spell = Cfg.Spells[Cfg.Slots[chosen] or ""]
	if not spell then return end
	title(page, RIGHT, spell.name)
	write(page, spell.text or "", RIGHT, TOP + 78, 33, { Size = UDim2.fromOffset(WIDE, 170), TextWrapped = true })
	local rows = { { "Mana", tostring(spell.mana) }, { "Cooldown", spell.cooldown .. " s" }, }
	if spell.kill then table.insert(rows, { "Damage", "Death" }) end
	if spell.dmg then table.insert(rows, { "Damage", tostring(spell.dmg) }) end
	if spell.disarm then table.insert(rows, { "Disarm", spell.disarm .. " s" }) end
	for i, r in rows do
		local y = TOP + 250 + (i - 1) * 42
		write(page, r[1], RIGHT, y, 33, { TextColor3 = FAINT })
		write(page, r[2], RIGHT, y, 33, { TextXAlignment = Enum.TextXAlignment.Right })
	end
	placeBar(Cfg.Slots[chosen])
end
-- la barre de sorts, en bas de la page de droite : on clique une case pour y mettre le sort choisi. Les deux échangent si elle était prise
local CELL, GAP, BAR = 78, 7, TOP + 432
function placeBar(name)
	line(page, RIGHT, BAR - 12, WIDE)
	for i = 1, Barre.SIZE do
		local row, col = (i - 1) // Barre.ROW, (i - 1) % Barre.ROW
		local x, y = RIGHT + 60 + col * (CELL + GAP), BAR + row * (CELL + GAP)
		if col == 0 and row == 1 then write(page, "Ctrl", RIGHT, y + 24, 30, { Size = UDim2.fromOffset(56, 34), TextColor3 = FAINT }) end
		local held = Barre.list[i]
		local on = held == name
		local b = new("TextButton", { Name = "Place" .. i, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CELL, CELL), BackgroundColor3 = PENCIL, BackgroundTransparency = if on then 0.84 else 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, page)
		local sides = {}
		for k, s in { { 0, 0, CELL, 2 }, { 0, CELL - 2, CELL, 2 }, { 0, 0, 2, CELL }, { CELL - 2, 0, 2, CELL } } do
			sides[k] = new("Frame", { Position = UDim2.fromOffset(s[1], s[2]), Size = UDim2.fromOffset(s[3], s[4]), BackgroundColor3 = if on then PENCIL else FAINT, BorderSizePixel = 0 }, b)
		end
		write(b, tostring(col + 1), 7, 3, 22, { Size = UDim2.fromOffset(20, 24), TextColor3 = FAINT })
		if held then
			local word = Cfg.Spells[held].name
			word = if word:find(" ") then word:gsub(" ", "\n") elseif #word > 9 then word:sub(1, #word // 2) .. "-\n" .. word:sub(#word // 2 + 1) else word
			write(b, word, 3, 24, 20, { Size = UDim2.fromOffset(CELL - 6, CELL - 28), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		end
		local function hot(h)
			for _, s in sides do s.BackgroundColor3 = if h or on then PENCIL else FAINT end
			b.BackgroundTransparency = if on then 0.84 elseif h then 0.93 else 1
		end
		b.MouseEnter:Connect(function() hot(true) end)
		b.MouseLeave:Connect(function() hot(false) end)
		b.SelectionGained:Connect(function() hot(true) end)
		b.SelectionLost:Connect(function() hot(false) end)
		b.Activated:Connect(function()
			Barre.put(name, i)
			show(1, true)
		end)
	end
end
local function codex()
	title(page, LEFT, "Codex")
	write(page, "What you learn about people, creatures and places is kept here.", LEFT, TOP + 78, 33, { Size = UDim2.fromOffset(WIDE, 120), TextWrapped = true })
	write(page, "Nothing written yet.", LEFT, TOP + 210, 33, { TextColor3 = FAINT })
	-- page de droite : qui il est
	local family = player:GetAttribute("Family")
	if not family then return end
	title(page, RIGHT, (player:GetAttribute("FirstName") or "") .. " " .. family)
	write(page, Families.Families[family].rarity .. " family", RIGHT, TOP + 78, 33, { TextColor3 = FAINT })
	local bonus = Families.describe(family)
	if #bonus == 0 then bonus = { "An ordinary name. Make it known." } end
	for i, str in bonus do write(page, str, RIGHT, TOP + 84 + i * 50, 33) end
end
local function tarot()
	title(page, LEFT, "Tarot")
	Art.image("tarot_back", 230, { Position = UDim2.fromOffset(LEFT + (WIDE - 230) / 2, TOP + 84) }, page)
	write(page, "No card found yet.", LEFT, TOP + 486, 33, { TextColor3 = FAINT, TextXAlignment = Enum.TextXAlignment.Center })
	title(page, RIGHT, "Equipped")
	for i = 1, 3 do
		Art.image(if i == 1 then "tarot_slot" else "tarot_locked", 122, { Position = UDim2.fromOffset(RIGHT + (i - 1) * 132, TOP + 170) }, page)
	end
end
local function talents()
	title(page, LEFT, "Talents")
	write(page, "Every five levels, four cards are dealt. You keep one.", LEFT, TOP + 78, 33, { Size = UDim2.fromOffset(WIDE, 120), TextWrapped = true })
	write(page, "No talent yet.", LEFT, TOP + 210, 33, { TextColor3 = FAINT })
	for i = 0, 3 do
		Art.image("card_back", 172, { Position = UDim2.fromOffset(RIGHT + 14 + (i % 2) * 188, TOP + (i // 2) * 294) }, page)
	end
end

-- les gens : vide tant qu'aucun personnage n'existe
local function people()
	title(page, LEFT, "People")
	write(page, "Who you meet, and what they think of you.", LEFT, TOP + 78, 33, { Size = UDim2.fromOffset(WIDE, 120), TextWrapped = true })
	write(page, "Nobody yet.", LEFT, TOP + 210, 33, { TextColor3 = FAINT })
end

-- les onglets sont dessinés sur le livre : ici, seulement la zone à cliquer et le nom
for i, t in { { "Spells", spells }, { "Codex", codex }, { "Tarot", tarot }, { "Talents", talents }, { "People", people } } do
	local b = new("TextButton", { Name = t[1], Text = "", Position = UDim2.fromOffset(316 * U, (10 + 23 * i) * U), Size = UDim2.fromOffset(38 * U, 19 * U), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 5 }, book)
	local label = new("TextLabel", { Position = UDim2.new(1, 10, 0, 0), Size = UDim2.new(0, 120, 1, 0), BackgroundTransparency = 1, FontFace = HAND, Text = t[1], TextSize = 33, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left }, b)
	local function pull(on)
		TweenService:Create(label, TweenInfo.new(0.12), { TextTransparency = if on then 0 else 0.45, Position = UDim2.new(1, if on then 18 else 10, 0, 0) }):Play()
	end
	b.MouseEnter:Connect(function() pull(true) end)
	b.MouseLeave:Connect(function() pull(current == i) end)
	b.SelectionGained:Connect(function() pull(true) end)
	b.SelectionLost:Connect(function() pull(current == i) end)
	b.Activated:Connect(function()
		if i ~= current then turn() end
		show(i)
	end)
	TABS[i] = { b = b, draw = t[2], mark = pull }
end

Art.guard(gui)
local Grimoire = {}
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	local k = math.min(vp.Y * 0.94 / BH, vp.X * 0.96 / (BW + 76))
	if k > 2 then k = math.floor(k) end -- un pixel de dessin = un nombre entier de pixels d'écran
	cover.Size = UDim2.fromOffset(BW * k, BH * k)
	return k / U
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() scale.Scale = fit() end)
local on = false
function Grimoire.open()
	if on then return end
	on = true
	player:SetAttribute("Reading", true)
	gui.Enabled = true
	scale.Scale = fit()
	show(current, true)
	for _, x in { cover, book } do
		x.Position = UDim2.new(0.5, 0, 0.5, 26)
		TweenService:Create(x, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end
	TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 0.45 }):Play()
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then GuiService.SelectedObject = TABS[current].b end
end
function Grimoire.close()
	if not on then return end
	on = false
	land()
	player:SetAttribute("Reading", nil)
	dim.BackgroundTransparency = 1
	gui.Enabled = false
	GuiService.SelectedObject = nil
end
return Grimoire
