-- Menu d'apparence (touche M). Le personnage montré est un mannequin local, dans une petite pièce loin de la map.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local RS = game:GetService("ReplicatedStorage")
local WZ = RS:WaitForChild("WZ")
local Looks = require(WZ:WaitForChild("Looks"))
local Cfg = require(WZ:WaitForChild("Config"))
local Remote = WZ:WaitForChild("Look")
local Inputs = RS:WaitForChild("Inputs")
local player = Players.LocalPlayer

-- couleurs et police ---------------------------------------------------
local INK = Color3.fromRGB(20, 20, 22)
local CELL = Color3.fromRGB(28, 28, 31)
local IRON = Color3.fromRGB(92, 92, 94)
local CREAM = Color3.fromRGB(222, 211, 186)
local DIM = Color3.fromRGB(140, 134, 122)
local FONT = Font.fromEnum(Enum.Font.SpecialElite)

local TABS = {
	{ key = "Body" },
	{ key = "Eyes", colour = "EyeColor", near = true },
	{ key = "Brows", colour = "HairColor", near = true },
	{ key = "Nose", near = true },
	{ key = "Mouth", near = true },
	{ key = "Hair", colour = "HairColor", near = true },
	{ key = "Glasses", near = true },
	{ key = "Skin", near = true, swatches = true },
	{ key = "Outfit" },
	{ key = "Coat" },
}

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function text(parent, str, size, colour, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end
-- une seule ligne fine, avec un tout petit carré dans chaque coin
local function border(f, colour, notch)
	local s = new("UIStroke", { Color = colour, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter }, f)
	if notch then
		for _, p in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = 3 }, f)
		end
	end
	return s
end

-- écran ------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "LookMenu", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local drag = new("TextButton", { Name = "Drag", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, Selectable = false }, gui)
local black = new("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 10, BackgroundTransparency = 1 }, gui)

local W, H = 560, 860
local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.05, 0, 0.5, 0), Size = UDim2.fromOffset(W, H), BackgroundColor3 = INK, BorderSizePixel = 0, Active = true, ZIndex = 2 }, gui)
local scale = new("UIScale", {}, panel)
border(panel, IRON, true)
text(panel, "Appearance", 40, CREAM, { Position = UDim2.fromOffset(36, 30), Size = UDim2.fromOffset(400, 44) })
new("Frame", { Position = UDim2.fromOffset(36, 88), Size = UDim2.new(1, -72, 0, 2), BackgroundColor3 = IRON, BorderSizePixel = 0 }, panel)

local list = new("Frame", { Name = "Tabs", Position = UDim2.fromOffset(36, 112), Size = UDim2.fromOffset(124, 520), BackgroundTransparency = 1 }, panel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(176, 112), Size = UDim2.new(1, -212, 1, -240), BackgroundTransparency = 1 }, panel)
local grid = new("ScrollingFrame", { Name = "Grid", Size = UDim2.new(1, 0, 1, -110), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = IRON, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, body)
new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 3) }, grid)
local layout = new("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), CellSize = UDim2.fromOffset(105, 105), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
local empty = text(body, "No styles yet.", 22, DIM, { Size = UDim2.new(1, 0, 0, 40), Visible = false })
local colours = new("Frame", { Name = "Colours", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, 0), Size = UDim2.new(1, -6, 0, 92), BackgroundTransparency = 1 }, body)
new("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), CellSize = UDim2.fromOffset(40, 40), SortOrder = Enum.SortOrder.LayoutOrder }, colours)

local function button(str, x, w)
	local b = new("TextButton", { Name = str, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -36), Size = UDim2.fromOffset(w, 56), BackgroundColor3 = CELL, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = str, TextSize = 24, TextColor3 = CREAM }, panel)
	local s = border(b, IRON)
	local function on() s.Color = CREAM end
	local function off() s.Color = IRON end
	b.MouseEnter:Connect(on) b.MouseLeave:Connect(off)
	b.SelectionGained:Connect(on) b.SelectionLost:Connect(off)
	return b
end
local bRandom = button("Random", 36, 148)
local bCancel = button("Cancel", 206, 148)
local bSave = button("Save", 376, 148)

-- petite pièce -------------------------------------------------------------
local ORIGIN = CFrame.new(0, 3000, 0)
local room, doll, look
local function build()
	room = Instance.new("Model")
	room.Name = "LookRoom"
	local function wall(size, cf, colour, mat)
		new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Size = size, CFrame = ORIGIN * cf, Color = colour, Material = mat or Enum.Material.Plaster, TopSurface = Enum.SurfaceType.Smooth }, room)
	end
	local tone = Color3.fromRGB(74, 78, 74)
	wall(Vector3.new(60, 1, 60), CFrame.new(0, -3.5, 0), Color3.fromRGB(58, 48, 40), Enum.Material.WoodPlanks)
	wall(Vector3.new(60, 1, 60), CFrame.new(0, 24, 0), tone)
	wall(Vector3.new(60, 30, 1), CFrame.new(0, 10, 9), tone)
	wall(Vector3.new(60, 30, 1), CFrame.new(0, 10, -30), tone)
	wall(Vector3.new(1, 30, 60), CFrame.new(-30, 10, 0), tone)
	wall(Vector3.new(1, 30, 60), CFrame.new(30, 10, 0), tone)
	local function lamp(pos, bright, range, colour, shadows)
		local p = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one, CFrame = ORIGIN * CFrame.new(pos) }, room)
		new("PointLight", { Brightness = bright, Range = range, Color = colour, Shadows = shadows }, p)
	end
	lamp(Vector3.new(7, 7, -9), 1.3, 32, Color3.fromRGB(255, 226, 188), true)
	lamp(Vector3.new(-9, 3, -8), 0.75, 28, Color3.fromRGB(176, 196, 220), false)
	doll = WZ.Mannequin:Clone()
	doll:PivotTo(ORIGIN)
	doll.Parent = room
	room.Parent = workspace
	local anim = new("Animation", { AnimationId = Cfg.Anims.IdleFree }, doll)
	doll.Humanoid.Animator:LoadAnimation(anim):Play(0)
end

-- choix ----------------------------------------------------------------------
local tab = TABS[1]
local tabRows, cells = {}, {}
local function refresh()
	Looks.apply(doll, look)
	for _, c in cells do c.mark(look[c.key] == c.i) end
end
local function pick(key, i)
	look[key] = i
	refresh()
end
local function hover(b, s, selected)
	local function on() if not selected() then s.Color = DIM end end
	local function off() if not selected() then s.Color = IRON end end
	b.MouseEnter:Connect(on) b.MouseLeave:Connect(off)
	b.SelectionGained:Connect(on) b.SelectionLost:Connect(off)
end
local function cell(parent, key, i, colour)
	local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = colour or CELL, BorderSizePixel = 0, LayoutOrder = i }, parent)
	local s = border(b, IRON)
	local function sel() return look[key] == i end
	hover(b, s, sel)
	b.Activated:Connect(function() pick(key, i) end)
	table.insert(cells, { key = key, i = i, mark = function(on)
		s.Color = if on then CREAM else IRON
		s.Thickness = if on then 3 else 2
	end })
	return b
end
-- vignette : le mannequin habillé avec ce choix, cadré sur la bonne partie
local function thumb(b, key, i, near)
	local view = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 146, 140), LightColor = Color3.fromRGB(255, 236, 208), LightDirection = Vector3.new(-1, -1, 1.4) }, b)
	local world = new("WorldModel", {}, view)
	local d = WZ.Mannequin:Clone()
	d:PivotTo(CFrame.new())
	d.Parent = world
	local t = table.clone(look)
	t[key] = i
	Looks.apply(d, t)
	local cam = new("Camera", { FieldOfView = 20 }, view)
	cam.CFrame = if near then CFrame.lookAt(Vector3.new(0, 1.6, -6), Vector3.new(0, 1.55, 0)) else CFrame.lookAt(Vector3.new(-3, 0.4, -18.5), Vector3.new(0, -0.55, 0))
	view.CurrentCamera = cam
end

local function show(t)
	tab = t
	for _, r in tabRows do r.mark(r.t == t) end
	for _, x in grid:GetChildren() do if x:IsA("GuiButton") then x:Destroy() end end
	for _, x in colours:GetChildren() do if x:IsA("GuiButton") then x:Destroy() end end
	table.clear(cells)
	grid.CanvasPosition = Vector2.zero
	local items = Looks.Lists[t.key]
	empty.Visible = #items == 0
	local cols = if t.key == "Outfit" or t.key == "Coat" or t.key == "Body" then 2 else 3
	layout.CellSize = if t.swatches then UDim2.fromOffset(72, 72) elseif cols == 2 then UDim2.fromOffset(162, 230) else UDim2.fromOffset(105, 105)
	for i, item in items do
		if t.swatches then
			cell(grid, t.key, i, item)
		else
			thumb(cell(grid, t.key, i), t.key, i, t.near)
		end
	end
	grid.Size = UDim2.new(1, 0, 1, if t.colour then -110 else 0) -- sans couleurs à choisir, la liste prend toute la hauteur
	if t.colour and #items > 0 then
		for i, c in Looks.Lists[t.colour] do cell(colours, t.colour, i, c) end
	end
	refresh()
end
for i, t in TABS do
	local b = new("TextButton", { Name = t.key, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, AutoButtonColor = false, FontFace = FONT, Text = t.key, TextSize = 25, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left }, list)
	local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.fromOffset(28, 2), BackgroundColor3 = CREAM, BorderSizePixel = 0, Visible = false }, b)
	local function on() if tab ~= t then b.TextColor3 = CREAM end end
	local function off() if tab ~= t then b.TextColor3 = DIM end end
	b.MouseEnter:Connect(on) b.MouseLeave:Connect(off)
	b.SelectionGained:Connect(on) b.SelectionLost:Connect(off)
	b.Activated:Connect(function() show(t) end)
	table.insert(tabRows, { t = t, b = b, mark = function(sel)
		b.TextColor3 = if sel then CREAM else DIM
		line.Visible = sel
	end })
end

-- caméra : le personnage reste au centre de la place libre à droite du panneau
local yaw, spin, zoom, focus = 0.25, 0.25, 0, 0
local held
local function frame(dt)
	local cam = workspace.CurrentCamera
	local k = 1 - math.exp(-9 * dt)
	yaw += (spin - yaw) * (1 - math.exp(-16 * dt))
	focus += ((if tab.near then 1 else 0) - focus) * k
	local vp = cam.ViewportSize
	scale.Scale = math.clamp(math.min(vp.Y / 1000, vp.X * 0.5 / W), 0.4, 1.5)
	doll:PivotTo(ORIGIN * CFrame.Angles(0, yaw, 0))
	local fov = 30
	local dist = (13.6 + (7.6 - 13.6) * focus) * (1 - zoom * 0.3)
	local y = -0.3 + (1.45 + 0.3) * focus
	local half = math.tan(math.rad(fov / 2)) * dist * vp.X / vp.Y
	local left = (panel.AbsolutePosition.X + panel.AbsoluteSize.X) / vp.X
	local off = left * half -- décalage pour viser le milieu de la place libre
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = ORIGIN * CFrame.lookAt(Vector3.new(off, y + 0.25, -dist), Vector3.new(off, y, 0))
	cam.Focus = ORIGIN
end
drag.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then held = i.Position end
end)
UserInputService.InputChanged:Connect(function(i)
	if not gui.Enabled then return end
	if held and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		spin += (i.Position.X - held.X) * 0.008
		held = i.Position
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(i.Position.X) > 0.2 then
		spin += i.Position.X * 0.05
	end
end)
drag.InputChanged:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseWheel then zoom = math.clamp(zoom + i.Position.Z * 0.25, 0, 1) end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then held = nil end
end)

-- ouvrir et fermer --------------------------------------------------------------
local open, busy, first = false, false, false
-- le vrai personnage ne bouge plus et les barres de combat sont cachées pendant le menu
local function freeze(char, on)
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if root then root.Anchored = on end
	local hud = player.PlayerGui:FindFirstChild("CombatHUD")
	if hud then hud.Enabled = not on end
end
player.CharacterAdded:Connect(function(char)
	if open then freeze(char, true) end
end)
local oldFov = 70
local function fade(to)
	local t = TweenService:Create(black, TweenInfo.new(0.22), { BackgroundTransparency = to })
	t:Play()
	t.Completed:Wait()
end
local function setOpen(on)
	if busy or open == on then return end
	busy = true
	if on then
		look = Looks.read(player)
		panel.Visible = false
		gui.Enabled = true
		fade(0)
		oldFov = workspace.CurrentCamera.FieldOfView
		build()
		Inputs.CombatContext.Enabled = false
		freeze(player.Character, true)
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
		bCancel.Visible = not first
		zoom, spin, yaw, focus = 0, 0.25, 0.25, 1
		panel.Visible = true
		show(TABS[if first then 1 else #TABS - 1])
		focus = 0
		RunService:BindToRenderStep("LookMenu", Enum.RenderPriority.Last.Value, frame)
		if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then GuiService.SelectedObject = tabRows[1].b end
		open = true
		task.wait(0.15)
		fade(1)
	else
		fade(0)
		open = false
		RunService:UnbindFromRenderStep("LookMenu")
		room:Destroy()
		GuiService.SelectedObject = nil
		held = nil
		local cam = workspace.CurrentCamera
		cam.FieldOfView = oldFov
		cam.CameraType = Enum.CameraType.Custom
		if player.Character then cam.CameraSubject = player.Character:FindFirstChildOfClass("Humanoid") end
		Inputs.CombatContext.Enabled = true
		freeze(player.Character, false)
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
		panel.Visible = false
		fade(1)
		gui.Enabled = false
	end
	busy = false
end
bRandom.Activated:Connect(function()
	if not open then return end
	local body = look.Body -- le hasard ne change pas homme ou femme
	look = Looks.random()
	look.Body = body
	show(tab)
end)
bCancel.Activated:Connect(function() setOpen(false) end)
bSave.Activated:Connect(function()
	if not open or busy then return end
	first = false
	Remote:FireServer(look)
	setOpen(false)
end)
Inputs:WaitForChild("MenuContext"):WaitForChild("Look").Pressed:Connect(function()
	if UserInputService:GetFocusedTextBox() or player:GetAttribute("Reading") or player:GetAttribute("Choosing") then return end
	if open then
		if not first then setOpen(false) end
	else
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or char:GetAttribute("Blocking") then return end
		setOpen(true)
	end
end)

-- première visite : le menu s'ouvre tout seul
local function check()
	if player:GetAttribute("LookNew") and not open then
		first = true
		if not player.Character then player.CharacterAdded:Wait() end
		task.wait(0.5)
		setOpen(true)
	end
end
player:GetAttributeChangedSignal("LookNew"):Connect(check)
task.spawn(check)
task.spawn(function()
	local t = {}
	for _, x in WZ:WaitForChild("Outfits"):GetDescendants() do table.insert(t, x) end
	for _, x in WZ:WaitForChild("Coats"):GetDescendants() do table.insert(t, x) end
	for _, k in { "Eyes", "Brows", "Nose", "Mouth" } do
		for _, e in Looks.Lists[k] do
			if e.img then table.insert(t, e.img) end
			if e.tint then table.insert(t, e.tint) end
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, t)
end)
