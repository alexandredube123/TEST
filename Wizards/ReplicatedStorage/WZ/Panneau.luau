-- Panneau d'essai (U), seulement pour ceux que le serveur a reconnus : santé mentale, cape, masque, tenue et délais des sorts.
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local WZ = script.Parent
local Art = require(WZ:WaitForChild("Art"))
local Remote = WZ:WaitForChild("Admin")
local player = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local W, H = 384, 630
local Panneau = {}

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function build(ctx)
	local gui = new("ScreenGui", { Name = "Panneau", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 0.5, 0), Size = UDim2.fromOffset(W, H), Active = true }, gui)
	local scale = new("UIScale", {}, panel)
	Art.skin(panel, "frame", 0.8)
	new("TextButton", { Name = "Free", Size = UDim2.new(), BackgroundTransparency = 1, Text = "", Modal = true }, panel) -- libère la souris verrouillée
	local function text(str, x, y, w, h, size, props)
		local t = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), FontFace = FONT, Text = str, TextSize = size, TextColor3 = Art.CREAM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, panel)
		for k, v in props or {} do t[k] = v end
		return t
	end
	local function button(str, x, y, w, h)
		local b = new("TextButton", { Name = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), FontFace = FONT, Text = str, TextSize = 18, AutoButtonColor = false, ZIndex = 3 }, panel)
		return b, Art.button(b)
	end
	text("Sanity", 32, 30, 160, 28, 24)
	local number = text("100", W - 32 - 80, 30, 80, 28, 24, { TextXAlignment = Enum.TextXAlignment.Right })
	-- la règle : du noir au blanc, comme la magie
	local bar = new("TextButton", { Name = "Bar", Position = UDim2.fromOffset(32, 72), Size = UDim2.fromOffset(W - 64, 26), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, panel)
	local line = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, bar)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(16, 14, 20), Color3.fromRGB(236, 240, 246)) }, line)
	local knob = new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(10, 26), BorderSizePixel = 0, BackgroundColor3 = Art.CREAM, ZIndex = 4 }, bar)
	local drag, sent = false, 0
	local function show(v)
		number.Text = tostring(math.round(v))
		knob.Position = UDim2.fromScale(v / 100, 0.5)
	end
	local function send(v)
		show(v)
		sent = os.clock()
		Remote:FireServer("Sanity", math.round(v))
	end
	local function at(x) return math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1) * 100 end
	local want
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = true
			send(at(i.Position.X))
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if not drag or (i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch) then return end
		want = at(i.Position.X)
		show(want)
		if os.clock() - sent > 0.08 then send(want) end
	end)
	UIS.InputEnded:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			drag = false
			if want then send(want) end
			want = nil
		end
	end)
	for i, v in { 0, 30, 60, 100 } do
		local b = button(tostring(v), 32 + (i - 1) * 82, 112, 74, 38)
		b.Activated:Connect(function() send(v) end)
	end
	text("Cape", 32, 176, 160, 28, 24)
	text("Outfit", 32, 280, 160, 28, 24)
	local suits = {}
	for i, n in { "Own", "Hexer" } do
		local b, skin = button(n, 32 + (i - 1) * 163, 320, 156, 46)
		suits[n] = { b, skin }
		b.Activated:Connect(function() Remote:FireServer("Uniform", if n == "Own" then nil else n) end)
	end
	text("Cooldowns", 32, 384, 200, 28, 24)
	local waits = {}
	for i, n in { "On", "Off" } do
		local b, skin = button(n, 32 + (i - 1) * 163, 424, 156, 46)
		waits[n] = { b, skin }
		b.Activated:Connect(function() Remote:FireServer("NoCooldown", n == "Off") end)
	end
	text("Mask", 32, 488, 200, 28, 24)
	local masks = {}
	for i, n in { "Saint", "Sorrow" } do
		local b, skin = button(n, 32 + (i - 1) * 163, 528, 156, 46)
		masks[n] = { b, skin }
		b.Activated:Connect(function() Remote:FireServer("Mask", n) end)
	end
	local set = {}
	for i, n in { "None", "Open", "Closed" } do
		local b, skin = button(n, 32 + (i - 1) * 109, 216, 102, 46)
		set[n] = { b, skin }
		b.Activated:Connect(function() Remote:FireServer("Cape", if n == "None" then nil else n) end)
	end
	local function sync()
		if not drag and os.clock() - sent > 0.4 then show(player:GetAttribute("Sanity") or 100) end
		for n, x in set do
			local on = n == (player:GetAttribute("Cape") or "None")
			x[1]:SetAttribute("Off", on or nil)
			x[2](if on then "frame_on" else "frame")
		end
		for n, x in waits do
			local on = n == (if player:GetAttribute("NoCooldown") then "Off" else "On")
			x[1]:SetAttribute("Off", on or nil)
			x[2](if on then "frame_on" else "frame")
		end
		for n, x in masks do
			local on = n == (player:GetAttribute("Mask") or "Saint")
			x[1]:SetAttribute("Off", on or nil)
			x[2](if on then "frame_on" else "frame")
		end
		for n, x in suits do
			local on = n == (player:GetAttribute("Uniform") or "Own")
			x[1]:SetAttribute("Off", on or nil)
			x[2](if on then "frame_on" else "frame")
		end
	end
	player:GetAttributeChangedSignal("NoCooldown"):Connect(sync)
	player:GetAttributeChangedSignal("Uniform"):Connect(sync)
	player:GetAttributeChangedSignal("Mask"):Connect(sync)
	player:GetAttributeChangedSignal("Sanity"):Connect(sync)
	player:GetAttributeChangedSignal("Cape"):Connect(sync)
	local function fit() scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.6, 1.5) end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit() sync()
	ctx:WaitForChild("Admin").Pressed:Connect(function()
		if UIS:GetFocusedTextBox() or player:GetAttribute("Choosing") then return end
		gui.Enabled = not gui.Enabled
		sync()
	end)
end
function Panneau.start(ctx)
	if player:GetAttribute("Admin") then return build(ctx) end
	local link
	link = player:GetAttributeChangedSignal("Admin"):Connect(function()
		link:Disconnect()
		build(ctx)
	end)
end
return Panneau
