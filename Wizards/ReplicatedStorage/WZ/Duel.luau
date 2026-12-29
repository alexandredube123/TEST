-- L'écran du clash : on clique le plus vite possible. La barre montre quel sort recule.
local Players = game:GetService("Players")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Art = require(WZ:WaitForChild("Art"))
local UIS = game:GetService("UserInputService")
local C = Cfg.Clash
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local W = 520

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local gui = new("ScreenGui", { Name = "Duel", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(W, 120), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", {}, box)
local word = new("TextLabel", { Name = "Click", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(W, 60), BackgroundTransparency = 1, FontFace = FONT, Text = "Click!", TextSize = 44, TextColor3 = Art.CREAM, TextStrokeTransparency = 0.5 }, box)
local bar = new("Frame", { Name = "Bar", Position = UDim2.fromOffset(0, 74), Size = UDim2.fromOffset(W, 30), BackgroundTransparency = 1 }, box)
local hole = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Color3.fromRGB(27, 37, 46), BorderSizePixel = 0, ClipsDescendants = true }, bar)
local ours = new("Frame", { Size = UDim2.fromScale(0.5, 1), BorderSizePixel = 0, ZIndex = 2 }, hole)
local theirs = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.5, 1), BorderSizePixel = 0, ZIndex = 2 }, hole)
local front = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 248, 230), BorderSizePixel = 0, ZIndex = 3 }, hole)
local hint = new("TextLabel", { Name = "Hint", Position = UDim2.fromOffset(0, 110), Size = UDim2.fromOffset(W, 22), BackgroundTransparency = 1, FontFace = FONT, Text = "Flick the mouse to break away", TextSize = 18, TextColor3 = Art.CREAM, TextTransparency = 1, TextStrokeTransparency = 0.7 }, box)
Art.piece("bar", W, { Size = UDim2.fromScale(1, 1), SliceScale = 0.33, ZIndex = 4 }, bar)
Art.guard(gui)

local Duel = {}
local t0, mine, at, show, beat, last = 0, true, 0.5, 0.5, 0, 0
local function colour(idx, other) return (Cfg.M1[idx] and Cfg.M1[idx].color or other):Lerp(Color3.fromRGB(40, 40, 46), 0.25) end
function Duel.start(first, a, b) -- first : ce joueur est celui dont le terrain monte vers 1 ; a, b : les deux sorts
	t0, mine, at, show, beat, last = os.clock(), first, 0.5, 0.5, 0, 0
	local ca, cb = colour(a, Color3.fromRGB(40, 200, 182)), colour(b, Color3.fromRGB(255, 88, 18))
	ours.BackgroundColor3, theirs.BackgroundColor3 = if first then ca else cb, (if first then cb else ca):Lerp(Color3.new(), 0.55) -- le sien vif, celui de l'autre sombre : lisible même avec deux sorts pareils
	gui.Enabled = true
end
function Duel.stop() gui.Enabled = false end
-- un coup de souris sec, à gauche ou à droite, arrache les deux sorts du lien
local thrown, moves = nil, {}
function Duel.flick(f) thrown = f end
local before
UIS.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	local at = input.Position
	local dx = if UIS.MouseBehavior == Enum.MouseBehavior.Default then (if before then at.X - before.X else 0) else input.Delta.X
	before = at
	if not gui.Enabled or os.clock() - t0 < C.fling.after then
		table.clear(moves)
		return
	end
	local now = os.clock()
	table.insert(moves, { now, dx })
	while moves[1] and now - moves[1][1] > C.fling.window do table.remove(moves, 1) end
	local sum = 0
	for _, m in moves do sum += m[2] end
	local far = workspace.CurrentCamera.ViewportSize.X * C.fling.sweep
	if math.abs(sum) > far and thrown then
		table.clear(moves)
		thrown(if sum > 0 then 1 else -1)
	end
end)
function Duel.press()
	local now = os.clock()
	if now - last < 0.04 then return false end
	last, beat = now, 1
	at = math.min(at + C.step, 1) -- montré tout de suite ; le serveur corrige ensuite
	return true
end
function Duel.move(x) at = if mine then x else 1 - x end
function Duel.step()
	local now = os.clock()
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.55, 1.6)
	show += (at - show) * 0.25
	beat *= 0.84
	local x = math.clamp(show, 0.01, 0.99)
	ours.Size, theirs.Size, front.Position = UDim2.fromScale(x, 1), UDim2.fromScale(1 - x, 1), UDim2.fromScale(x, 0)
	hint.TextTransparency = if now - t0 < C.fling.after then 1 else 0.25
	word.TextSize = 40 + 3 * math.sin((now - t0) * 14) + 12 * beat
	word.Rotation = 3 * beat * (if math.floor(now * 9) % 2 == 0 then 1 else -1)
	word.TextTransparency = if now - last > 0.5 or now - t0 < 1 then 0 else 0.35
end
return Duel
