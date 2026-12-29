-- Le groupe : menu (P), invitation reçue, et les coéquipiers sur le côté gauche.
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local WZ = script.Parent
local Art = require(WZ:WaitForChild("Art"))
local Cfg = require(WZ:WaitForChild("Config"))
local Families = require(WZ:WaitForChild("Families"))
local Remote = WZ:WaitForChild("Party")
local player = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local CREAM, DIM = Art.CREAM, Art.DIM
local ICONS = "rbxassetid://137386074415885"
local ICON = { hand = 0, trio = 50, letter = 100, crown = 150, leave = 200, kick = 250 } -- place dans la planche

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function icon(name, size, props, parent)
	local x = new("ImageLabel", { Name = name, BackgroundTransparency = 1, Image = ICONS, ImageRectOffset = Vector2.new(ICON[name], 181), ImageRectSize = Vector2.new(48, 48), Size = UDim2.fromOffset(size, size), ImageColor3 = CREAM, ZIndex = 4 }, parent)
	for k, v in props do x[k] = v end
	return x
end
local function text(parent, str, x, y, w, h, size, props)
	local t = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), FontFace = FONT, Text = str, TextSize = size, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, parent)
	for k, v in props or {} do t[k] = v end
	return t
end
local function button(parent, str, x, y, w, h, paper)
	local b = new("TextButton", { Name = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), FontFace = FONT, Text = str, TextSize = 19, AutoButtonColor = false, ZIndex = 3 }, parent)
	Art.button(b, paper)
	return b
end
local function name(p)
	local first, family = p:GetAttribute("FirstName"), p:GetAttribute("Family")
	return if first and family then first .. " " .. family else p.DisplayName
end
local function house(p)
	local f = p:GetAttribute("Family")
	return if f and Families.Families[f] then Families.Families[f].rarity .. " family" else ""
end
local function mates()
	local id, list = player:GetAttribute("Party"), {}
	if not id then return list end
	for _, p in Players:GetPlayers() do if p:GetAttribute("Party") == id then table.insert(list, p) end end
	table.sort(list, function(a, b)
		local x, y = a:GetAttribute("PartyLead") and 1 or 0, b:GetAttribute("PartyLead") and 1 or 0
		return if x ~= y then x > y else a.UserId < b.UserId
	end)
	return list
end

---------------------------------------------------------------- le menu
local W, H, ROW = 860, 500, 66
local gui = new("ScreenGui", { Name = "Groupe", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local dim = new("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BackgroundTransparency = 0.45, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Modal = true, Selectable = false }, gui)
local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), Active = true }, dim)
local scale = new("UIScale", {}, panel)
Art.skin(panel, "frame", 0.9)
local function column(title, sign, x)
	icon(sign, 44, { Position = UDim2.fromOffset(x, 26) }, panel)
	text(panel, title, x + 56, 32, 300, 34, 28)
	new("Frame", { Position = UDim2.fromOffset(x, 80), Size = UDim2.fromOffset(382, 2), BackgroundColor3 = Art.LINE, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 3 }, panel)
	return new("ScrollingFrame", { Name = title, Position = UDim2.fromOffset(x, 92), Size = UDim2.fromOffset(382, 4 * ROW + 6), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Art.LINE, CanvasSize = UDim2.new(), ZIndex = 3 }, panel)
end
local ours, others = column("Your party", "trio", 34), column("In town", "hand", 446)
local leave = button(panel, "Leave party", 34, H - 76, 184, 46)
local close = button(panel, "Close", W - 34 - 140, H - 76, 140, 46, true)
local sent = {} -- [joueur] = fin de l'invitation envoyée
local drawn
local function draw()
	if not gui.Enabled then return end
	for _, f in { ours, others } do for _, x in f:GetChildren() do x:Destroy() end end
	local list = mates()
	local lead = #list == 0 or player:GetAttribute("PartyLead") == true
	local function line(f, i, p, sub)
		local r = new("Frame", { Name = p.Name, Position = UDim2.fromOffset(0, (i - 1) * ROW), Size = UDim2.fromOffset(372, ROW - 6), BackgroundTransparency = 1, ZIndex = 3 }, f)
		Art.skin(r, "frame_dim", 0.36)
		text(r, name(p), 16, 8, 226, 24, 20)
		text(r, sub, 16, 32, 226, 18, 14, { TextColor3 = DIM })
		return r
	end
	for i = 1, Cfg.PartyMax do
		local p = list[i]
		if p then
			local r = line(ours, i, p, if p == player then "you" else house(p))
			if p:GetAttribute("PartyLead") then icon("crown", 38, { Position = UDim2.fromOffset(322, 10) }, r)
			elseif lead then
				local b = button(r, "Remove", 268, 11, 92, 38)
				b.TextSize = 15
				b.Activated:Connect(function() Remote:FireServer("Kick", p) end)
			end
		else
			local e = new("Frame", { Position = UDim2.fromOffset(2, (i - 1) * ROW + 2), Size = UDim2.fromOffset(368, ROW - 10), BackgroundTransparency = 1, ZIndex = 3 }, ours)
			local _, skin = Art.skin(e, "frame_dim", 0.36)
			skin.ImageTransparency = 0.6
			text(e, if i == 1 and #list == 0 then "Invite someone to start a party" else "empty", 0, 0, 368, ROW - 10, 15, { TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center })
		end
	end
	local n = 0
	for _, p in Players:GetPlayers() do
		if p == player or p:GetAttribute("Choosing") or (p:GetAttribute("Party") and p:GetAttribute("Party") == player:GetAttribute("Party")) then continue end
		n += 1
		local r = line(others, n, p, if p:GetAttribute("Party") then "already in a party" else house(p))
		if p:GetAttribute("Party") or not lead or #list >= Cfg.PartyMax then continue end
		local wait = (sent[p] or 0) > os.clock()
		local b = button(r, if wait then "Sent" else "Invite", 268, 11, 92, 38, not wait)
		b.TextSize = 15
		if wait then b:SetAttribute("Off", true) b.TextTransparency = 0.4 end
		b.Activated:Connect(function() if not wait then Remote:FireServer("Invite", p) end end)
	end
	others.CanvasSize = UDim2.fromOffset(0, n * ROW)
	if n == 0 then text(others, "Nobody else is here.", 0, 0, 372, 60, 17, { TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center }) end
	leave.Visible = #list > 0
end
local function redraw() -- plusieurs changements d'un coup : un seul dessin
	if drawn then return end
	drawn = true
	task.defer(function() drawn = nil draw() end)
end
local Groupe = {}
local function open(on)
	if on and (player:GetAttribute("Reading") or player:GetAttribute("Choosing") or player.PlayerGui:FindFirstChild("LookMenu") and player.PlayerGui.LookMenu.Enabled) then return end
	if on == gui.Enabled then return end
	gui.Enabled = on
	player:SetAttribute("Reading", if on then true else nil)
	if on then
		draw()
		panel.Position = UDim2.new(0.5, 0, 0.5, 18)
		TweenService:Create(panel, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end
	GuiService.SelectedObject = if on and UIS.GamepadEnabled and not UIS.MouseEnabled then close else nil
end
close.Activated:Connect(function() open(false) end)
leave.Activated:Connect(function() Remote:FireServer("Leave") end)

---------------------------------------------------------------- les coéquipiers, à gauche
local hud = new("ScreenGui", { Name = "Party", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
local stack = new("Frame", { Name = "Mates", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.42, 0), Size = UDim2.fromOffset(236, 3 * 64), BackgroundTransparency = 1 }, hud)
local stackScale = new("UIScale", {}, stack)
local strips = {}
local function strip(p)
	local f = new("Frame", { Name = p.Name, Size = UDim2.fromOffset(236, 58), BackgroundTransparency = 1 }, stack)
	Art.skin(f, "frame", 0.36)
	text(f, name(p), 14, 7, 176, 18, 15)
	local crown = icon("crown", 24, { Position = UDim2.fromOffset(200, 4) }, f)
	local function bar(y, h, c)
		local b = new("Frame", { Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(208, h), BackgroundColor3 = Color3.fromRGB(27, 37, 46), BorderSizePixel = 0, ZIndex = 2 }, f)
		return new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = 3 }, b)
	end
	local hp, mp = bar(29, 10, Color3.fromRGB(136, 45, 44)), bar(42, 6, Color3.fromRGB(72, 114, 125))
	local s = { f = f, crown = crown }
	local function see()
		TweenService:Create(hp, TweenInfo.new(0.2), { Size = UDim2.fromScale((p:GetAttribute("HP") or 100) / 100, 1) }):Play()
		TweenService:Create(mp, TweenInfo.new(0.2), { Size = UDim2.fromScale((p:GetAttribute("MP") or 100) / 100, 1) }):Play()
	end
	s.a, s.b = p:GetAttributeChangedSignal("HP"):Connect(see), p:GetAttributeChangedSignal("MP"):Connect(see)
	see()
	return s
end
local function refresh()
	local seen, i = {}, 0
	for _, p in mates() do
		if p == player then continue end
		seen[p] = true
		strips[p] = strips[p] or strip(p)
		strips[p].f.Position = UDim2.fromOffset(0, i * 64)
		strips[p].crown.Visible = p:GetAttribute("PartyLead") == true
		i += 1
	end
	for p, s in strips do
		if not seen[p] then
			s.a:Disconnect() s.b:Disconnect()
			s.f:Destroy()
			strips[p] = nil
		end
	end
	redraw()
end

---------------------------------------------------------------- une invitation, un message
local note = new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -130), Size = UDim2.fromOffset(430, 118), BackgroundTransparency = 1, Visible = false }, hud)
local noteScale = new("UIScale", {}, note)
Art.skin(note, "frame", 0.6)
icon("letter", 52, { Position = UDim2.fromOffset(18, 12) }, note)
local who = text(note, "", 84, 14, 330, 24, 20)
local what = text(note, "invites you to a party", 84, 38, 330, 20, 15, { TextColor3 = DIM })
local yes, no = button(note, "Accept  Y", 84, 68, 130, 36, true), button(note, "Decline  N", 226, 68, 130, 36)
yes.TextSize, no.TextSize = 16, 16
local clock = new("Frame", { Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 2), BackgroundColor3 = CREAM, BorderSizePixel = 0, ZIndex = 4 }, note)
local from, turn = nil, 0
local function slide(on)
	TweenService:Create(note, TweenInfo.new(0.25, Enum.EasingStyle.Quad, if on then Enum.EasingDirection.Out else Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, if on then 24 else -130) }):Play()
end
local function card(p, str, life, ask)
	turn += 1
	local mine = turn
	from = ask and p or nil
	who.Text, what.Text = name(p), str
	yes.Visible, no.Visible, clock.Visible = ask, ask, ask
	note.Size = UDim2.fromOffset(430, if ask then 118 else 76)
	note.Visible = true
	slide(true)
	if ask then
		clock.Size = UDim2.new(1, -16, 0, 2)
		TweenService:Create(clock, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
	end
	task.delay(life, function()
		if turn ~= mine then return end
		from = nil
		slide(false)
	end)
end
local function answer(ok)
	if not from then return end
	Remote:FireServer(if ok then "Accept" else "Decline", from)
	from = nil
	turn += 1
	slide(false)
end
yes.Activated:Connect(function() answer(true) end)
no.Activated:Connect(function() answer(false) end)
UIS.InputBegan:Connect(function(input)
	if not from or UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Y then answer(true) elseif input.KeyCode == Enum.KeyCode.N then answer(false) end
end)
local NOTES = { sent = "invitation sent", taken = "is already in a party", full = "the party is full", no = "declined", kicked = "removed you from the party" }
Remote.OnClientEvent:Connect(function(kind, p, x)
	if typeof(p) ~= "Instance" then return end
	if kind == "Invite" then
		card(p, "invites you to a party", x, true)
	elseif kind == "Note" and NOTES[x] then
		if x == "sent" then
			sent[p] = os.clock() + 20
			task.delay(20.1, redraw)
		elseif x == "no" then sent[p] = nil end
		if not from and not (x == "sent" and gui.Enabled) then card(p, NOTES[x], 2.6, false) end
		redraw()
	end
end)

local function watch(p)
	for _, k in { "Party", "PartyLead" } do p:GetAttributeChangedSignal(k):Connect(refresh) end
	for _, k in { "Choosing", "FirstName", "Family" } do p:GetAttributeChangedSignal(k):Connect(redraw) end
	redraw()
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end
Players.PlayerRemoving:Connect(function(p)
	sent[p] = nil
	task.defer(refresh)
end)
local function fit()
	local s = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.5, 1.6)
	scale.Scale = math.min(s * 1.15, workspace.CurrentCamera.ViewportSize.X * 0.94 / W)
	stackScale.Scale, noteScale.Scale = math.max(s, 0.7), math.max(s, 0.7)
	redraw()
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
for _, g in { gui, hud } do Art.guard(g) end
refresh()
player:GetAttributeChangedSignal("Reading"):Connect(function() stack.Visible = not player:GetAttribute("Reading") end)
function Groupe.start(ctx)
	ctx:WaitForChild("Party").Pressed:Connect(function()
		if not UIS:GetFocusedTextBox() then open(not gui.Enabled) end
	end)
end
return Groupe
