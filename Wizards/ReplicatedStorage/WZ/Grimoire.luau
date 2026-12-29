-- L'interface du grimoire ouvert. Elle montre seulement ce qui existe déjà ; le reste des pages est vide.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Art = require(script.Parent:WaitForChild("Art"))
local Cfg = require(script.Parent:WaitForChild("Config"))
local Son = require(script.Parent:WaitForChild("Son"))
local Families = require(script.Parent:WaitForChild("Families"))
local player = Players.LocalPlayer
local PENCIL, FAINT, CREAM = Color3.fromRGB(48, 42, 40), Color3.fromRGB(116, 100, 84), Color3.fromRGB(222, 211, 186)
local HAND = Font.fromEnum(Enum.Font.IndieFlower)
HAND.Weight = Enum.FontWeight.Bold
local W, H, PAGES = 1178, 780, 6
local LEFT, RIGHT, TOP, WIDE = 132, 660, 92, 386 -- marges tracées sur les pages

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
Art.image("book_l", W / 2, {}, book)
Art.image("book_r", W / 2, { Position = UDim2.fromOffset(W / 2, 0) }, book)
local page = new("Frame", { Name = "Page", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, book)

local TABS = {}
-- une page qui tourne : entendu par les autres aussi près de lui, comme un vrai livre
local function turn()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then Son.Cue("Page", root) end
end
local chosen = 1 -- page de sort choisie
local current = 1
local function show(i)
	current = i
	page:ClearAllChildren()
	for n, t in TABS do t.mark(n == i) end
	TABS[i].draw()
end

local function spells()
	title(page, LEFT, "Spells")
	for i = 1, PAGES do
		local name = Cfg.Slots[i]
		local spell = name and Cfg.Spells[name]
		local y = TOP + 78 + (i - 1) * 74
		local b = new("TextButton", { Name = "Row" .. i, Position = UDim2.fromOffset(LEFT, y), Size = UDim2.fromOffset(WIDE, 64), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = spell ~= nil }, page)
		write(b, i .. ".", 4, 9, 38, { TextColor3 = if spell then PENCIL else FAINT })
		local t = write(b, if spell then spell.name else "blank page", 48, 9, 38, { TextColor3 = if spell then PENCIL else FAINT })
		if i < PAGES then line(b, 0, 66, WIDE, Color3.fromRGB(214, 200, 174)) end
		if spell then
			local mark = line(b, 48, 52, t.TextBounds.X / scale.Scale, PENCIL)
			mark.Visible = chosen == i
			b.MouseEnter:Connect(function() mark.Visible = true end)
			b.MouseLeave:Connect(function() mark.Visible = chosen == i end)
			b.Activated:Connect(function()
				if chosen ~= i then turn() end
				chosen = i
				show(1)
			end)
		end
	end
	local spell = Cfg.Spells[Cfg.Slots[chosen] or ""]
	if not spell then return end
	title(page, RIGHT, spell.name)
	write(page, spell.text or "", RIGHT, TOP + 78, 33, { Size = UDim2.fromOffset(WIDE, 160), TextWrapped = true })
	local rows = { { "Key", tostring(chosen) }, { "Mana", tostring(spell.mana) }, { "Cooldown", spell.cooldown .. " s" }, { "Damage", tostring(spell.dmg) } }
	if spell.disarm then table.insert(rows, { "Disarm", spell.disarm .. " s" }) end
	for i, r in rows do
		local y = TOP + 262 + (i - 1) * 52
		write(page, r[1], RIGHT, y, 33, { TextColor3 = FAINT })
		write(page, r[2], RIGHT, y, 33, { TextXAlignment = Enum.TextXAlignment.Right })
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

for i, t in { { "Spells", spells, 1129, 119 }, { "Codex", codex, 1135, 187 }, { "Tarot", tarot, 1135, 254 }, { "Talents", talents, 1132, 322 } } do
	local a = Art.Images["tab_" .. i]
	local b = new("ImageButton", { Name = t[1], Image = Art.id("tab_" .. i), Position = UDim2.fromOffset(t[3], t[4]), Size = UDim2.fromOffset(a[2], a[3]), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 3 }, book)
	local label = new("TextLabel", { Position = UDim2.new(1, 14, 0, 0), Size = UDim2.new(0, 120, 1, 0), BackgroundTransparency = 1, FontFace = HAND, Text = t[1], TextSize = 33, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left }, b)
	local function pull(on)
		TweenService:Create(b, TweenInfo.new(0.12), { Size = UDim2.fromOffset(a[2] * (if on then 1.35 else 1), a[3]) }):Play()
		label.TextTransparency = if on then 0 else 0.45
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
	return math.min(vp.Y * 0.86 / H, vp.X * 0.9 / (W + 300))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() scale.Scale = fit() end)
local on = false
function Grimoire.open()
	if on then return end
	on = true
	player:SetAttribute("Reading", true)
	gui.Enabled = true
	scale.Scale = fit()
	show(current)
	scale.Scale = fit() * 0.9
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = fit() }):Play()
	TweenService:Create(dim, TweenInfo.new(0.18), { BackgroundTransparency = 0.45 }):Play()
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then GuiService.SelectedObject = TABS[current].b end
end
function Grimoire.close()
	if not on then return end
	on = false
	player:SetAttribute("Reading", nil)
	dim.BackgroundTransparency = 1
	gui.Enabled = false
	GuiService.SelectedObject = nil
end
return Grimoire
