-- La boutique de baguettes : on parle au marchand (F), la baguette choisie flotte au-dessus du comptoir.
-- Tout est gratuit pour l'instant : l'argent viendra plus tard (une ligne « price » dans Config.Wands suffira).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local PromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local WZ = RS:WaitForChild("WZ")
local Cfg = require(WZ:WaitForChild("Config"))
local Son = require(WZ:WaitForChild("Son"))
local Pick = WZ:WaitForChild("WandPick")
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
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, parent)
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

local gui = new("ScreenGui", { Name = "WandMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
-- invite discrète, au-dessus des barres
local ask = new("Frame", { Name = "Ask", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -210), Size = UDim2.fromOffset(320, 48), BackgroundColor3 = INK, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false }, gui)
border(ask)
local askKey = text(ask, "F", 24, CREAM, { Size = UDim2.fromOffset(48, 48), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
text(ask, "Ask for a wand", 22, CREAM, { Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -60, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
new("Frame", { Position = UDim2.fromOffset(47, 10), Size = UDim2.new(0, 2, 1, -20), BackgroundColor3 = IRON, BorderSizePixel = 0 }, ask)

local W, H = 600, 760
local cover = new("TextButton", { Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, Selectable = false, Visible = false }, gui)
local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.95, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = INK, BorderSizePixel = 0, Active = true }, cover)
local scale, scale2 = new("UIScale", {}, panel), new("UIScale", {}, ask)
border(panel, true)
text(panel, "Wands", 40, CREAM, { Position = UDim2.fromOffset(36, 28), Size = UDim2.fromOffset(400, 44) })
new("Frame", { Position = UDim2.fromOffset(36, 86), Size = UDim2.new(1, -72, 0, 2), BackgroundColor3 = IRON, BorderSizePixel = 0 }, panel)
text(panel, "\"Take your time. Nobody is waiting.\"", 20, DIM, { Position = UDim2.fromOffset(36, 104), Size = UDim2.new(1, -72, 0, 28) })
local title = text(panel, "", 30, CREAM, { Position = UDim2.fromOffset(36, 528), Size = UDim2.new(1, -72, 0, 36) })
local about = text(panel, "", 21, DIM, { Position = UDim2.fromOffset(36, 570), Size = UDim2.new(1, -72, 0, 60) })

local chosen, open, busy = Cfg.DefaultWand, false, false
local cells = {}
local near = false -- l'invite est à portée
local float -- la baguette montrée au-dessus du comptoir
local spot -- repère de la boutique
local bTake
local function mine() return player:GetAttribute("Wand") or Cfg.DefaultWand end
local function refresh()
	for _, c in cells do
		local on = c.id == chosen
		c.line.Color, c.line.Thickness = if on then CREAM else IRON, if on then 3 else 2
		c.name.TextColor3 = if c.id == mine() then CREAM else DIM
		if on then title.Text, about.Text = c.w.name, c.w.text end
	end
	local owned = chosen == mine()
	bTake.Text = if owned then "In your hand" else "Take this wand"
	bTake.TextTransparency = if owned then 0.5 else 0
	if float then float:Destroy() end
	if not open then return end
	float = WZ.Wands[chosen]:Clone()
	float.Anchored, float.CanCollide, float.CanQuery, float.CanTouch = true, false, false, false
	float.Name = "ShownWand"
	new("PointLight", { Range = 6, Brightness = 1.1, Color = Color3.fromRGB(255, 226, 188), Shadows = false }, float)
	float.Parent = workspace
end
for i, w in Cfg.Wands do
	local b = new("TextButton", { Name = w.id, Position = UDim2.fromOffset(36 + (i - 1) % 2 * 268, 148 + (i - 1) // 2 * 184), Size = UDim2.fromOffset(258, 172), BackgroundColor3 = CELL, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, panel)
	local line = border(b)
	local view = new("ViewportFrame", { Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 164, 156), LightColor = Color3.fromRGB(255, 236, 208), LightDirection = Vector3.new(-0.6, -1, -0.8) }, b)
	local p = WZ.Wands:WaitForChild(w.id):Clone()
	p.Anchored, p.CFrame = true, CFrame.Angles(0, 0, math.rad(-62))
	p.Parent = view
	local cam = new("Camera", { FieldOfView = 20, CFrame = CFrame.lookAt(Vector3.new(0, 0, 4.7), Vector3.zero) }, view)
	view.CurrentCamera = cam
	local name = text(b, w.name, 20, DIM, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
	local cell = { id = w.id, w = w, line = line, name = name }
	table.insert(cells, cell)
	local function over() if chosen ~= w.id then line.Color = DIM end end
	local function out() if chosen ~= w.id then line.Color = IRON end end
	b.MouseEnter:Connect(over) b.MouseLeave:Connect(out) b.SelectionGained:Connect(over) b.SelectionLost:Connect(out)
	b.Activated:Connect(function()
		chosen = w.id
		refresh()
	end)
end
local function button(str, x, w, act)
	local b = new("TextButton", { Name = str, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -36), Size = UDim2.fromOffset(w, 58), BackgroundColor3 = CELL, BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = str, TextSize = 24, TextColor3 = CREAM }, panel)
	local s = border(b)
	b.MouseEnter:Connect(function() s.Color = CREAM end) b.MouseLeave:Connect(function() s.Color = IRON end)
	b.SelectionGained:Connect(function() s.Color = CREAM end) b.SelectionLost:Connect(function() s.Color = IRON end)
	b.Activated:Connect(act)
	return b
end

-- la caméra se place côté client du comptoir : le marchand à gauche, le panneau à droite
local before, oldFov
local function frame(dt)
	local cam = workspace.CurrentCamera
	local k = cam.ViewportSize.Y / 1080
	scale.Scale = math.clamp(k, 0.5, 1.6)
	local goal = CFrame.lookAt((spot * CFrame.new(2.7, 6.35, -4.5)).Position, (spot * CFrame.new(-4.75, 4.85, -6.15)).Position)
	-- le personnage ne cache pas le comptoir
	for _, p in player.Character and player.Character:GetDescendants() or {} do if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end
	before = before:Lerp(goal, 1 - math.exp(-7 * dt))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame, cam.FieldOfView = before, 58
	if float then
		local t = os.clock()
		float.CFrame = spot * CFrame.new(-1.75, 5.95 + 0.06 * math.sin(t * 1.6), -4.95) * CFrame.Angles(0, t * 0.7, 0) * CFrame.Angles(0, 0, math.rad(68))
	end
end
local function setOpen(on)
	if busy or open == on then return end
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if on and (not root or not hum or hum.Health <= 0 or player:GetAttribute("Choosing") or player:GetAttribute("Reading") or char:GetAttribute("Smoke")) then return end
	busy, open = true, on
	local cam = workspace.CurrentCamera
	if on then
		spot = workspace.Quartier.Batiments["The Wanders"]:GetAttribute("Origine")
		chosen = mine()
		before, oldFov = cam.CFrame, cam.FieldOfView
		player:SetAttribute("Reading", true) -- cache les barres et bloque les autres menus
		Inputs.CombatContext.Enabled = false
		root.Anchored = true
		char:PivotTo(CFrame.lookAt(root.Position, Vector3.new((spot * CFrame.new(-4.7, 0, -3.2)).X, root.Position.Y, (spot * CFrame.new(-4.7, 0, -3.2)).Z)))
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
		cover.Visible, ask.Visible = true, false
		RunService:BindToRenderStep("WandMenu", Enum.RenderPriority.Last.Value, frame)
		if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then GuiService.SelectedObject = panel:FindFirstChild(chosen) end
	else
		RunService:UnbindFromRenderStep("WandMenu")
		cover.Visible, ask.Visible = false, near
		for _, p in char and char:GetDescendants() or {} do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end
		GuiService.SelectedObject = nil
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, oldFov
		if hum then cam.CameraSubject = hum end
		if root then root.Anchored = false end
		Inputs.CombatContext.Enabled = true
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
		player:SetAttribute("Reading", nil)
	end
	refresh()
	busy = false
end
button("Leave", 36, 160, function() setOpen(false) end)
bTake = button("Take this wand", 304, 260, function()
	if not open or chosen == mine() then return end
	Pick:FireServer(chosen)
end)
player:GetAttributeChangedSignal("Wand"):Connect(function()
	if not open then return end
	refresh()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then Son.Cue("WandBond", root) end -- la baguette choisit son sorcier
end)
player.CharacterAdded:Connect(function() setOpen(false) end)
refresh()

PromptService.PromptShown:Connect(function(p, kind)
	if p.Name ~= "WandPrompt" then return end
	askKey.Text = if kind == Enum.ProximityPromptInputType.Gamepad then "L1" else "F"
	scale2.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.55, 1.6)
	near, ask.Visible = true, not open
	p.PromptHidden:Once(function() near, ask.Visible = false, false end)
end)
PromptService.PromptTriggered:Connect(function(p)
	if p.Name == "WandPrompt" then setOpen(true) end
end)
