-- L'écran du clash : un anneau se ferme sur un cercle, on clique quand ils se touchent. En dessous, le terrain gagné ou perdu.
local Players = game:GetService("Players")
local Cfg = require(script.Parent:WaitForChild("Config"))
local C = Cfg.Clash
local CREAM, DIM, IRON = Color3.fromRGB(222, 211, 186), Color3.fromRGB(140, 134, 122), Color3.fromRGB(92, 92, 94)
local GOOD, BAD = Color3.fromRGB(255, 244, 214), Color3.fromRGB(150, 52, 48)
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local R, FAR = 74, 260 -- taille du cercle, taille de départ de l'anneau

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local gui = new("ScreenGui", { Name = "Duel", ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false, DisplayOrder = 6 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.63), Size = UDim2.fromOffset(300, 260), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", {}, box)
local function circle(size, thick, colour)
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 }, box)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	return f, new("UIStroke", { Color = colour, Thickness = thick }, f)
end
local goal, goalLine = circle(R, 3, CREAM)
local ring, ringLine = circle(FAR, 2, CREAM)
local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.93), Size = UDim2.fromOffset(280, 2), BackgroundColor3 = IRON, BorderSizePixel = 0 }, box)
local mark = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, Size = UDim2.fromOffset(11, 11), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, line)
local hint = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.fromOffset(500, 28), BackgroundTransparency = 1, FontFace = FONT, Text = "Click when the ring meets the circle", TextSize = 22, TextColor3 = CREAM, TextStrokeTransparency = 0.6 }, box)

local Duel = {}
local t0, used, mine, at, show, flash, colour = 0, {}, true, 0.5, 0.5, 0, CREAM
function Duel.start(first) -- first : ce joueur est celui dont le terrain monte vers 1
	t0, used, mine, at, show, flash, colour = os.clock(), {}, first, 0.5, 0.5, 0, CREAM
	gui.Enabled = true
end
function Duel.stop() gui.Enabled = false end
-- le temps le plus proche, s'il n'a pas déjà été joué
function Duel.press()
	local t, best, gap = os.clock() - t0, nil, 0.34
	for i, b in C.beats do
		if not used[i] and math.abs(t - b) < math.abs(gap) then best, gap = i, t - b end
	end
	if best then used[best] = true end
	return best, gap
end
function Duel.move(x) at = if mine then x else 1 - x end
function Duel.judge(quality)
	flash, colour = os.clock(), if quality == "miss" then BAD else GOOD
end
function Duel.step()
	local now = os.clock()
	local t = now - t0
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.55, 1.6)
	local left
	for i, b in C.beats do
		if not used[i] and t < b + 0.12 then
			left = b - t
			break
		end
	end
	ring.Visible = left ~= nil and left < C.ring
	if ring.Visible then
		local x = math.max(left, -0.12) / C.ring
		ring.Size = UDim2.fromOffset(R + (FAR - R) * x, R + (FAR - R) * x)
		ringLine.Transparency = if left < 0 then 0.5 else math.clamp(x * 1.1 - 0.25, 0, 0.8)
		ringLine.Thickness = if math.abs(left) < C.perfect then 5 else 2
	end
	local f = math.clamp(1 - (now - flash) / 0.25, 0, 1)
	goalLine.Color, goalLine.Thickness = CREAM:Lerp(colour, f), 3 + 5 * f
	goal.Size = UDim2.fromOffset(R + 10 * f, R + 10 * f)
	show += (at - show) * 0.2
	mark.Position = UDim2.fromScale(math.clamp(show, 0, 1), 0.5)
	hint.TextTransparency = math.clamp((t - 1.6) / 0.5, 0, 1)
	hint.TextStrokeTransparency = 0.6 + 0.4 * hint.TextTransparency
end
return Duel
