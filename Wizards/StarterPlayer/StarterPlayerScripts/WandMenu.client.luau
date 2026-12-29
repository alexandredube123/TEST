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
local Art = require(WZ:WaitForChild("Art"))
local Pick = WZ:WaitForChild("WandPick")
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
	local t = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end

local gui = new("ScreenGui", { Name = "WandMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
-- invite discrète, au-dessus des barres : la touche, puis ce qu'elle fait
local ask = new("Frame", { Name = "Ask", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -236), Size = UDim2.fromOffset(296, 60), BackgroundTransparency = 1, Visible = false }, gui)
local strip = new("Frame", { Position = UDim2.fromOffset(44, 8), Size = UDim2.new(1, -44, 1, -16), BackgroundTransparency = 1 }, ask)
Art.skin(strip, "strip", 0.8)
text(strip, "Ask for a wand", 22, CREAM, { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -36, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
local keyBox = Art.piece("key", 60, { ZIndex = 2 }, ask)
local askKey = text(keyBox, "F", 26, CREAM, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })

local W, H = 600, 830
local cover = new("TextButton", { Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, Selectable = false, Visible = false }, gui)
local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.95, 0.5), Size = UDim2.fromOffset(W, H), BorderSizePixel = 0, Active = true }, cover)
local scale, scale2 = new("UIScale", {}, panel), new("UIScale", {}, ask)
Art.skin(panel, "frame")
Art.guard(gui)
text(panel, "Wands", 40, CREAM, { Position = UDim2.fromOffset(40, 30), Size = UDim2.fromOffset(400, 44) })
new("Frame", { Position = UDim2.fromOffset(40, 84), Size = UDim2.new(1, -80, 0, 2), BackgroundColor3 = IRON, BorderSizePixel = 0 }, panel)
-- ce que dit le marchand : une boîte de dialogue sous lui
local talk = new("Frame", { Name = "Talk", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0.05, 0.93), Size = UDim2.fromOffset(620, 128), BackgroundTransparency = 1 }, cover)
local scale3 = new("UIScale", {}, talk)
Art.skin(talk, "frame", 0.9)
text(talk, "Take your time. Nobody is waiting.", 24, CREAM, { Position = UDim2.fromOffset(38, 46), Size = UDim2.new(1, -76, 0, 60) })
local plate = new("TextLabel", { Position = UDim2.fromOffset(30, -20), Size = UDim2.fromOffset(170, 40), FontFace = FONT, Text = "Shopkeeper", TextSize = 21, TextColor3 = Art.INK, ZIndex = 3 }, talk)
Art.skin(plate, "paper", 0.8)
-- la fiche : la baguette dans sa boîte, sur papier clair
local sheet = new("Frame", { Name = "Sheet", Position = UDim2.fromOffset(36, 484), Size = UDim2.new(1, -72, 0, 238), BackgroundTransparency = 1 }, panel)
Art.skin(sheet, "paper")
local case = Art.piece("box_open", 480, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18) }, sheet)
local drawn = Art.piece("wand_StandardIssue", 400, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 2 }, case)
local title = text(sheet, "", 27, Art.INK, { Position = UDim2.fromOffset(26, 138), Size = UDim2.new(1, -52, 0, 32) })
local about = text(sheet, "", 19, Color3.fromRGB(104, 90, 76), { Position = UDim2.fromOffset(26, 172), Size = UDim2.new(1, -52, 0, 50) })

local chosen, open, busy = Cfg.DefaultWand, false, false
local cells = {}
local near = false -- l'invite est à portée
local float -- la baguette montrée au-dessus du comptoir
local spot -- repère de la boutique
local bTake, takeSkin
local function mine() return player:GetAttribute("Wand") or Cfg.DefaultWand end
local function refresh()
	for _, c in cells do
		local on, own = c.id == chosen, c.id == mine()
		c.set(if on then "frame_on" else "frame_dim")
		c.name.TextColor3 = if on or own then CREAM else DIM
		c.seal.Visible = own
		if on then
			title.Text, about.Text = c.w.name, c.w.text
			Art.put(drawn, "wand_" .. c.id)
			local p = Art.Pieces["wand_" .. c.id]
			drawn.Size = UDim2.fromOffset(400, 400 * p[5] / p[4])
		end
	end
	local owned = chosen == mine()
	bTake.Text = if owned then "In your hand" else "Take this wand"
	bTake:SetAttribute("Off", owned or nil)
	takeSkin(if owned then "paper_off" else "paper_plain")
	if float then float:Destroy() end
	if not open then return end
	float = WZ.Wands[chosen]:Clone()
	float.Anchored, float.CanCollide, float.CanQuery, float.CanTouch = true, false, false, false
	float.Name = "ShownWand"
	new("PointLight", { Range = 6, Brightness = 1.1, Color = Color3.fromRGB(255, 226, 188), Shadows = false }, float)
	float.Parent = workspace
end
for i, w in Cfg.Wands do
	local b = new("TextButton", { Name = w.id, Position = UDim2.fromOffset(36, 102 + (i - 1) * 94), Size = UDim2.new(1, -72, 0, 88), BorderSizePixel = 0, Text = "", AutoButtonColor = false }, panel)
	local set = Art.skin(b, "frame_dim", 0.7)
	Art.piece("wand_" .. w.id .. "_s", 232, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 26, 0.5, 0) }, b)
	new("Frame", { Position = UDim2.new(0, 276, 0, 20), Size = UDim2.new(0, 2, 1, -40), BackgroundColor3 = IRON, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, b)
	local name = text(b, w.name, 21, DIM, { Position = UDim2.fromOffset(294, 0), Size = UDim2.new(1, -350, 1, 0), TextYAlignment = Enum.TextYAlignment.Center })
	-- le cachet de cire : celle que tu portes
	local seal = Art.piece("seal", 33, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Visible = false }, b)
	table.insert(cells, { id = w.id, w = w, set = set, name = name, seal = seal })
	local function over() if chosen ~= w.id then set("frame_blue") end end
	local function out() if chosen ~= w.id then set("frame_dim") end end
	b.MouseEnter:Connect(over) b.MouseLeave:Connect(out) b.SelectionGained:Connect(over) b.SelectionLost:Connect(out)
	b.Activated:Connect(function()
		chosen = w.id
		refresh()
	end)
end
local function button(str, x, w, act, paper)
	local b = new("TextButton", { Name = str, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -36), Size = UDim2.fromOffset(w, 58), BorderSizePixel = 0, AutoButtonColor = false, FontFace = FONT, Text = str, TextSize = 24 }, panel)
	local set = Art.button(b, paper)
	b.Activated:Connect(act)
	return b, set
end

-- la caméra se place côté client du comptoir : le marchand à gauche, le panneau à droite
local before, oldFov
local function frame(dt)
	local cam = workspace.CurrentCamera
	local k = cam.ViewportSize.Y / 1080
	scale.Scale, scale3.Scale = math.clamp(k, 0.5, 1.6), math.clamp(k, 0.5, 1.6)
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
bTake, takeSkin = button("Take this wand", 290, 274, function()
	if not open or chosen == mine() then return end
	Pick:FireServer(chosen)
end, true)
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
