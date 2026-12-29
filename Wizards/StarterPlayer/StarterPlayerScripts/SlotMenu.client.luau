-- Écran de départ : choisir son personnage, ou en créer un (famille tirée au hasard, prénom au choix).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local WZ = RS:WaitForChild("WZ")
local Families = require(WZ:WaitForChild("Families"))
local Looks = require(WZ:WaitForChild("Looks"))
local Art = require(WZ:WaitForChild("Art"))
local Slots = WZ:WaitForChild("Slots")
local Inputs = RS:WaitForChild("Inputs")
local player = Players.LocalPlayer

local IRON = Art.LINE
local CREAM, DIM = Color3.fromRGB(222, 211, 186), Color3.fromRGB(140, 134, 122)
local FONT = Font.fromEnum(Enum.Font.SpecialElite)

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function text(parent, str, size, colour, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, Size = UDim2.new(1, 0, 0, size + 8) }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end
local function button(parent, str, props, act, paper)
	local b = new("TextButton", { Name = str, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = str, TextSize = 24 }, parent)
	for k, v in props do b[k] = v end
	Art.button(b, paper)
	b.Activated:Connect(act)
	return b
end

player:SetAttribute("Choosing", true)
local gui = new("ScreenGui", { Name = "SlotMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local shade = new("TextButton", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 11, 14), BackgroundTransparency = 0.42, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false }, gui)
local stage = new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1320, 860), BackgroundTransparency = 1 }, shade)
local scale = new("UIScale", {}, stage)
local black = new("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 10 }, gui)
local function fade(to, t)
	local w = TweenService:Create(black, TweenInfo.new(t or 0.3), { BackgroundTransparency = to })
	w:Play()
	w.Completed:Wait()
end
local open, busy = true, false
local function ask(...)
	if busy then return end
	busy = true
	local ok, r = pcall(Slots.InvokeServer, Slots, ...)
	busy = false
	return ok and r or nil
end
local function focus(b)
	if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then GuiService.SelectedObject = b end
end

---------------------------------------------------------------- derrière le menu : la rue, vue d'en haut, très lentement
local view
local function camera()
	local cam = workspace.CurrentCamera
	scale.Scale = math.clamp(math.min(cam.ViewportSize.Y / 1000, cam.ViewportSize.X / 1440), 0.35, 1.6)
	if not view then
		local q = workspace:FindFirstChild("Quartier")
		local shop = q and q:FindFirstChild("Batiments") and q.Batiments:FindFirstChild("The Wanders")
		local at = shop and shop:GetAttribute("Origine")
		view = (at or CFrame.new(0, 4, 480)) * CFrame.new(0, 0, -34)
	end
	local a = math.sin(os.clock() * 0.045) * 0.32
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 46
	local target = view * Vector3.new(0, 11, 26)
	cam.CFrame = CFrame.lookAt((view * CFrame.Angles(0, a, 0)) * Vector3.new(7, 13, -22), target)
	cam.Focus = CFrame.new(target)
end

local function freeze(char, on)
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if root then root.Anchored = on end
end
local respawn = player.CharacterAdded:Connect(function(char) if open then freeze(char, true) end end)
local function hud(on)
	local h = player.PlayerGui:FindFirstChild("CombatHUD")
	if h then h.Enabled = on end
end
player.PlayerGui.ChildAdded:Connect(function(x) if open and x.Name == "CombatHUD" then x.Enabled = false end end)

---------------------------------------------------------------- entrer en jeu
local function enter(fresh)
	fade(0)
	open = false
	stage:ClearAllChildren()
	shade.Visible = false
	RunService:UnbindFromRenderStep("SlotMenu")
	respawn:Disconnect()
	GuiService.SelectedObject = nil
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	cam.CameraType = Enum.CameraType.Custom
	if player.Character then cam.CameraSubject = player.Character:FindFirstChildOfClass("Humanoid") end
	Inputs.CombatContext.Enabled = true
	freeze(player.Character, false)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
	hud(true)
	player:SetAttribute("Choosing", nil)
	if fresh then -- le menu d'apparence prend la suite ; on reste noir jusqu'à ce qu'il soit là
		local look, t = player.PlayerGui:WaitForChild("LookMenu", 5), os.clock()
		while look and not look.Panel.Visible and os.clock() - t < 4 do task.wait() end
		task.wait(0.2)
	end
	fade(1, 0.4)
	gui:Destroy()
end

---------------------------------------------------------------- écran 1 : les emplacements
local showSlots, showNew
local PLATE = { Common = "fam_common", Uncommon = "fam_uncommon", Rare = "fam_rare", Legendary = "fam_legendary" }
-- fenêtre de confirmation : effacer un personnage est définitif
local function confirm(str, yes)
	local veil = new("TextButton", { Name = "Confirm", Size = UDim2.fromScale(2, 2), Position = UDim2.fromScale(-0.5, -0.5), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false, ZIndex = 20 }, stage)
	local win = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 250), BackgroundTransparency = 1 }, veil)
	Art.skin(win, "frame")
	text(win, str, 27, CREAM, { Position = UDim2.fromOffset(40, 44), Size = UDim2.new(1, -80, 0, 70), TextWrapped = true })
	text(win, "This cannot be undone.", 20, DIM, { Position = UDim2.fromOffset(0, 118) })
	local keep = button(win, "Keep", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 36, 1, -32), Size = UDim2.fromOffset(232, 54) }, function() veil:Destroy() end, true)
	button(win, "Delete", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 1, -32), Size = UDim2.fromOffset(232, 54) }, function()
		veil:Destroy()
		yes()
	end)
	focus(keep)
end
local function portrait(parent, look)
	local v = new("ViewportFrame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 366), BackgroundTransparency = 1, Ambient = Color3.fromRGB(120, 118, 116), LightColor = Color3.fromRGB(255, 232, 200), LightDirection = Vector3.new(-1, -0.8, 1.2) }, parent)
	local world = new("WorldModel", {}, v)
	local d = WZ:WaitForChild("Mannequin"):Clone()
	d:PivotTo(CFrame.new())
	d.Parent = world
	Looks.apply(d, look)
	local cam = new("Camera", { FieldOfView = 20 }, v)
	cam.CFrame = CFrame.lookAt(Vector3.new(-3.2, 1.1, -14.5), Vector3.new(0, 0.35, 0))
	v.CurrentCamera = cam
end
function showSlots(list)
	stage:ClearAllChildren()
	scale = new("UIScale", { Scale = scale.Scale }, stage)
	text(stage, "Choose your wizard", 44, CREAM, { Position = UDim2.fromOffset(0, 40) })
	local W, GAP = 356, 34
	for i = 1, Families.Slots do
		local s = list.slots[i]
		local card = new("Frame", { Name = "Slot" .. i, Position = UDim2.new(0.5, (i - 2) * (W + GAP) - W / 2, 0, 130), Size = UDim2.fromOffset(W, 590), BackgroundTransparency = 1 }, stage)
		if s then
			local skin = Art.skin(card, "frame")
			card.MouseEnter:Connect(function() skin("frame_on") end) card.MouseLeave:Connect(function() skin("frame") end)
			new("Frame", { Position = UDim2.fromOffset(12, 382), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = IRON, BorderSizePixel = 0 }, card)
			portrait(card, s.look)
			local f = Families.Families[s.family]
			text(card, s.first .. " " .. s.family, 29, CREAM, { Position = UDim2.fromOffset(0, 398) })
			text(card, f.rarity .. " family", 20, Families.Rarity[f.rarity].color, { Position = UDim2.fromOffset(0, 434) })
			local play = button(card, "Play", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, -34, 1, -34), Size = UDim2.fromOffset(216, 56) }, function()
				if ask("Play", i) then enter(false) end
			end, true)
			if i == 1 then focus(play) end
			local del = Art.piece("cross", 52, { Name = "Delete", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 118, 1, -36), ImageColor3 = Color3.fromRGB(190, 186, 176) }, card, "ImageButton")
			del.MouseEnter:Connect(function() del.ImageColor3 = Color3.fromRGB(232, 120, 104) end)
			del.MouseLeave:Connect(function() del.ImageColor3 = Color3.fromRGB(190, 186, 176) end)
			del.Activated:Connect(function()
				confirm("Delete " .. s.first .. " " .. s.family .. " forever?", function()
					local r = ask("Delete", i)
					if r then showSlots(r) end
				end)
			end)
		else
			local b = new("TextButton", { Name = "New", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 27, 34), BackgroundTransparency = 0.2, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, card)
			local dash = Art.piece("empty_card", 1, { Size = UDim2.new(1, 0, 1, 0), ImageColor3 = DIM, ResampleMode = Enum.ResamplerMode.Pixelated }, b)
			local plus = Art.piece("plus", 72, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), ImageColor3 = DIM, ZIndex = 2 }, b)
			local l = text(b, "New wizard", 24, DIM, { Position = UDim2.new(0, 0, 0.5, 26), ZIndex = 2 })
			local function lit(on)
				local c = if on then Color3.new(1, 1, 1) else DIM
				l.TextColor3, dash.ImageColor3, plus.ImageColor3 = if on then CREAM else DIM, c, c
			end
			b.MouseEnter:Connect(function() lit(true) end) b.MouseLeave:Connect(function() lit(false) end)
			b.SelectionGained:Connect(function() lit(true) end) b.SelectionLost:Connect(function() lit(false) end)
			b.Activated:Connect(function()
				local r = ask("New", i)
				if r then showNew(i, r, list) end
			end)
			if i == 1 then focus(b) end
		end
	end
	if not list.saved then text(stage, "Saving is unavailable right now. Progress from this session will be lost.", 20, Color3.fromRGB(196, 84, 70), { Position = UDim2.fromOffset(0, 760) }) end
end

---------------------------------------------------------------- écran 2 : la famille et le prénom
function showNew(slot, r, list)
	stage:ClearAllChildren()
	scale = new("UIScale", { Scale = scale.Scale }, stage)
	local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1120, 700), BorderSizePixel = 0 }, stage)
	Art.skin(panel, "frame")
	new("Frame", { Position = UDim2.fromOffset(470, 40), Size = UDim2.new(0, 2, 1, -160), BackgroundColor3 = IRON, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, panel)
	-- famille
	local left = new("Frame", { Name = "Family", Position = UDim2.fromOffset(30, 36), Size = UDim2.fromOffset(410, 520), BackgroundTransparency = 1 }, panel)
	text(left, "Family", 24, DIM)
	local window = new("Frame", { Name = "Reel", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1, ClipsDescendants = true }, left)
	Art.piece("reel", 410, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(205, 160), ZIndex = 0 }, left)
	local crest = Art.piece("fam_common", 330, { Name = "Crest", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(205, 160), ZIndex = 0, Visible = false }, left) -- la plaque de la famille, plus riche si elle est rare
	local reel = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }, window)
	local rarity = text(left, "", 22, DIM, { Position = UDim2.fromOffset(0, 270) })
	local lines = new("Frame", { Position = UDim2.fromOffset(0, 312), Size = UDim2.new(1, 0, 0, 90), BackgroundTransparency = 1 }, left)
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, lines)
	-- prénom
	local right = new("Frame", { Name = "Name", Position = UDim2.fromOffset(500, 36), Size = UDim2.fromOffset(590, 520), BackgroundTransparency = 1 }, panel)
	local grid = new("ScrollingFrame", { Name = "Names", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 352), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = IRON, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, right)
	new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, grid)
	new("UIGridLayout", { CellPadding = UDim2.fromOffset(9, 9), CellSize = UDim2.fromOffset(134, 48), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local full = text(right, "", 38, CREAM, { Position = UDim2.fromOffset(0, 436) })
	local first, family, spinning = nil, r.family, false
	local begin
	local function refresh()
		full.Text = (first or "...") .. " " .. (if spinning then "..." else family)
		begin.TextTransparency = if first and not spinning then 0 else 0.6
	end
	local tabs, cells = {}, {}
	local function names(sex)
		first = nil
		table.clear(cells)
		for _, x in grid:GetChildren() do if x:IsA("GuiButton") then x:Destroy() end end
		grid.CanvasPosition = Vector2.zero
		for k, t in tabs do
			t.b.TextColor3 = if k == sex then CREAM else DIM
			t.line.Visible = k == sex
		end
		for i, n in Families.Names[sex] do
			local b = new("TextButton", { Name = n, LayoutOrder = i, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = n, TextSize = if #n > 10 then 16 elseif #n > 8 then 18 else 20, TextColor3 = DIM }, grid)
			local set = Art.skin(b, "frame_dim", 0.42)
			local function mark(over)
				local on = first == n
				set(if on then "frame_on" elseif over then "frame_blue" else "frame_dim")
				b.TextColor3 = if on or over then CREAM else DIM
			end
			b.MouseEnter:Connect(function() mark(true) end) b.MouseLeave:Connect(function() mark(false) end)
			b.SelectionGained:Connect(function() mark(true) end) b.SelectionLost:Connect(function() mark(false) end)
			b.Activated:Connect(function()
				first = n
				for _, c in cells do c(false) end
				refresh()
			end)
			table.insert(cells, mark)
		end
		if begin then refresh() end
	end
	for i, sex in { "Male", "Female" } do
		local b = new("TextButton", { Name = sex, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - 1.5) * 170, 0, 0), Size = UDim2.fromOffset(150, 40), BackgroundTransparency = 1, AutoButtonColor = false, FontFace = FONT, Text = sex, TextSize = 26, TextColor3 = DIM }, right)
		tabs[sex] = { b = b, line = Art.piece("brackets", 1, { Size = UDim2.fromScale(1, 1), SliceScale = 0.4, Visible = false }, b) }
		b.Activated:Connect(function() names(sex) end)
	end
	names("Male")

	local again
	-- les noms défilent, ralentissent et s'arrêtent sur la famille tirée par le serveur
	local function spin(result, rolls)
		spinning = true
		rarity.Text = ""
		crest.Visible = false
		for _, x in lines:GetChildren() do if x:IsA("TextLabel") then x:Destroy() end end
		refresh()
		reel:ClearAllChildren()
		local names = {}
		for n in Families.Families do table.insert(names, n) end
		local COUNT, H = 22, 74
		local function row(n, i)
			return text(reel, n, 46, Families.Rarity[Families.Families[n].rarity].color, { Position = UDim2.fromOffset(0, i * H), Size = UDim2.new(1, 0, 0, H) })
		end
		local prev
		for i = 0, COUNT do
			local n = names[math.random(#names)]
			while n == prev do n = names[math.random(#names)] end
			prev = n
			row(if i == COUNT - 1 then result else n, i)
		end
		reel.Position = UDim2.fromOffset(0, 63)
		local t = TweenService:Create(reel, TweenInfo.new(2.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 63 - (COUNT - 1) * H) })
		t:Play()
		t.Completed:Wait()
		if not reel.Parent then return end
		for _, x in reel:GetChildren() do
			if x.Position.Y.Offset ~= (COUNT - 1) * H then TweenService:Create(x, TweenInfo.new(0.25), { TextTransparency = 1 }):Play() end
		end
		family, spinning = result, false
		local f = Families.Families[result]
		Art.put(crest, PLATE[f.rarity] or "fam_common")
		crest.Visible = true
		for _, x in reel:GetChildren() do if x.Position.Y.Offset == (COUNT - 1) * H then x.TextColor3 = Art.INK end end
		rarity.Text, rarity.TextColor3 = f.rarity, Families.Rarity[f.rarity].color
		local bonus = Families.describe(result)
		if #bonus == 0 then bonus = { "No bonus" } end
		for i, str in bonus do text(lines, str, 21, if f.bonus then CREAM else DIM, { LayoutOrder = i }) end
		again.Text = rolls .. (if rolls == 1 then " reroll left" else " rerolls left")
		again.TextTransparency = if rolls > 0 then 0 else 0.6
		refresh()
	end
	local rolls = r.rolls
	again = button(left, "Reroll", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 424), Size = UDim2.fromOffset(280, 56) }, function()
		if spinning or rolls < 1 then return end
		local x = ask("Roll", slot)
		if not x then return end
		rolls = x.rolls
		spin(x.family, rolls)
	end)
	Art.piece("reroll", 34, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) }, again)
	button(panel, "Back", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 36, 1, -34), Size = UDim2.fromOffset(200, 56) }, function()
		if not spinning and not busy then showSlots(list) end
	end)
	begin = button(panel, "Begin", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 1, -34), Size = UDim2.fromOffset(280, 56) }, function()
		if not first or spinning then return end
		if ask("Create", slot, first) then enter(true) end
	end, true)
	focus(again)
	spin(r.family, rolls)
end

---------------------------------------------------------------- au départ
Inputs:WaitForChild("CombatContext").Enabled = false
pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
hud(false)
RunService:BindToRenderStep("SlotMenu", Enum.RenderPriority.Last.Value, camera)
task.spawn(freeze, player.Character, true)
local list
repeat
	list = ask("List")
	if not list then task.wait(1) end
until list
showSlots(list)
fade(1, 0.6)
