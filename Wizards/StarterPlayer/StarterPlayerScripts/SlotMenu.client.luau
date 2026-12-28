-- Écran de départ : choisir son personnage, ou en créer un (famille tirée au hasard, prénom au choix).
-- Les images viendront avec le pack ; pour l'instant tout est dessiné avec des cadres.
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
local Slots = WZ:WaitForChild("Slots")
local Inputs = RS:WaitForChild("Inputs")
local player = Players.LocalPlayer

local INK, CELL, IRON = Color3.fromRGB(20, 20, 22), Color3.fromRGB(28, 28, 31), Color3.fromRGB(92, 92, 94)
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
local function border(f, notch)
	local s = new("UIStroke", { Color = IRON, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter }, f)
	if notch then
		for _, p in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = IRON, BorderSizePixel = 0, ZIndex = 3 }, f)
		end
	end
	return s
end
local function button(parent, str, props, act)
	local b = new("TextButton", { Name = str, BackgroundColor3 = CELL, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = str, TextSize = 24, TextColor3 = CREAM }, parent)
	for k, v in props do b[k] = v end
	local s = border(b)
	local function on() s.Color = CREAM end
	local function off() s.Color = IRON end
	b.MouseEnter:Connect(on) b.MouseLeave:Connect(off)
	b.SelectionGained:Connect(on) b.SelectionLost:Connect(off)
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
local function portrait(parent, look)
	local v = new("ViewportFrame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 0, 380), BackgroundTransparency = 1, Ambient = Color3.fromRGB(120, 118, 116), LightColor = Color3.fromRGB(255, 232, 200), LightDirection = Vector3.new(-1, -0.8, 1.2) }, parent)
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
		local card = new("Frame", { Name = "Slot" .. i, Position = UDim2.new(0.5, (i - 2) * (W + GAP) - W / 2, 0, 130), Size = UDim2.fromOffset(W, 590), BackgroundColor3 = INK, BackgroundTransparency = 0.08, BorderSizePixel = 0 }, stage)
		border(card, true)
		if s then
			portrait(card, s.look)
			local f = Families.Families[s.family]
			text(card, s.first .. " " .. s.family, 29, CREAM, { Position = UDim2.fromOffset(0, 392) })
			text(card, f.rarity .. " family", 20, Families.Rarity[f.rarity].color, { Position = UDim2.fromOffset(0, 430) })
			local play = button(card, "Play", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -62), Size = UDim2.fromOffset(280, 54) }, function()
				if ask("Play", i) then enter(false) end
			end)
			if i == 1 then focus(play) end
			-- effacer demande deux appuis
			local sure = false
			local del = new("TextButton", { Name = "Delete", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(280, 30), BackgroundTransparency = 1, FontFace = FONT, Text = "Delete", TextSize = 18, TextColor3 = DIM, AutoButtonColor = false }, card)
			del.Activated:Connect(function()
				if not sure then
					sure = true
					del.Text, del.TextColor3 = "Press again to delete forever", Color3.fromRGB(196, 84, 70)
					task.delay(3, function()
						if del.Parent then sure, del.Text, del.TextColor3 = false, "Delete", DIM end
					end)
					return
				end
				local r = ask("Delete", i)
				if r then showSlots(r) end
			end)
		else
			local b = new("TextButton", { Name = "New", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, card)
			local parts = {
				new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), Size = UDim2.fromOffset(46, 2), BackgroundColor3 = DIM, BorderSizePixel = 0 }, b),
				new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), Size = UDim2.fromOffset(2, 46), BackgroundColor3 = DIM, BorderSizePixel = 0 }, b),
			}
			local l = text(b, "New wizard", 24, DIM, { Position = UDim2.new(0, 0, 0.5, 14) })
			local function lit(on)
				l.TextColor3 = if on then CREAM else DIM
				for _, p in parts do p.BackgroundColor3 = l.TextColor3 end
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
	local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1120, 700), BackgroundColor3 = INK, BackgroundTransparency = 0.04, BorderSizePixel = 0 }, stage)
	border(panel, true)
	new("Frame", { Position = UDim2.fromOffset(470, 40), Size = UDim2.new(0, 2, 1, -160), BackgroundColor3 = IRON, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, panel)
	-- famille
	local left = new("Frame", { Name = "Family", Position = UDim2.fromOffset(30, 36), Size = UDim2.fromOffset(410, 520), BackgroundTransparency = 1 }, panel)
	text(left, "Family", 24, DIM)
	local window = new("Frame", { Name = "Reel", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1, ClipsDescendants = true }, left)
	local reel = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }, window)
	local rarity = text(left, "", 22, DIM, { Position = UDim2.fromOffset(0, 270) })
	local lines = new("Frame", { Position = UDim2.fromOffset(0, 312), Size = UDim2.new(1, 0, 0, 90), BackgroundTransparency = 1 }, left)
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, lines)
	-- prénom
	local right = new("Frame", { Name = "Name", Position = UDim2.fromOffset(500, 36), Size = UDim2.fromOffset(590, 520), BackgroundTransparency = 1 }, panel)
	local grid = new("ScrollingFrame", { Name = "Names", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 352), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = IRON, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, right)
	new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, grid)
	new("UIGridLayout", { CellPadding = UDim2.fromOffset(9, 9), CellSize = UDim2.fromOffset(134, 44), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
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
			local b = new("TextButton", { Name = n, LayoutOrder = i, BackgroundColor3 = CELL, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = n, TextSize = if #n > 10 then 17 else 20, TextColor3 = DIM }, grid)
			local s = border(b)
			local function mark(over)
				local on = first == n
				s.Color = if on then CREAM elseif over then DIM else IRON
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
		tabs[sex] = { b = b, line = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(34, 2), BackgroundColor3 = CREAM, BorderSizePixel = 0, Visible = false }, b) }
		b.Activated:Connect(function() names(sex) end)
	end
	names("Male")

	local again
	-- les noms défilent, ralentissent et s'arrêtent sur la famille tirée par le serveur
	local function spin(result, rolls)
		spinning = true
		rarity.Text = ""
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
		rarity.Text, rarity.TextColor3 = f.rarity, Families.Rarity[f.rarity].color
		local bonus = Families.describe(result)
		if #bonus == 0 then bonus = { "No bonus" } end
		for i, str in bonus do text(lines, str, 21, if f.bonus then CREAM else DIM, { LayoutOrder = i }) end
		again.Text = "Reroll (" .. rolls .. ")"
		again.TextTransparency = if rolls > 0 then 0 else 0.6
		refresh()
	end
	local rolls = r.rolls
	again = button(left, "Reroll (" .. rolls .. ")", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 424), Size = UDim2.fromOffset(240, 50) }, function()
		if spinning or rolls < 1 then return end
		local x = ask("Roll", slot)
		if not x then return end
		rolls = x.rolls
		spin(x.family, rolls)
	end)
	button(panel, "Back", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 36, 1, -34), Size = UDim2.fromOffset(200, 56) }, function()
		if not spinning and not busy then showSlots(list) end
	end)
	begin = button(panel, "Begin", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 1, -34), Size = UDim2.fromOffset(280, 56) }, function()
		if not first or spinning then return end
		if ask("Create", slot, first) then enter(true) end
	end)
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
