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
local hint = new("TextLabel", { Name = "Hint", Position = UDim2.fromOffset(0, 110), Size = UDim2.fromOffset(W, 22), BackgroundTransparency = 1, FontFace = FONT, Text = "Pull the mouse aside to snap the threads", TextSize = 18, TextColor3 = Art.CREAM, TextTransparency = 1, TextStrokeTransparency = 0.7 }, box)
Art.piece("bar", W, { Size = UDim2.fromScale(1, 1), SliceScale = 0.33, ZIndex = 4 }, bar)
Art.guard(gui)

local Duel = {}
local t0, mine, at, show, beat, last = 0, true, 0.5, 0.5, 0, 0
local pull, sent, saidAt, before = 0, 0, 0, nil -- tension des fils ; la dernière dite au serveur, et quand ; où était la souris
local function colour(idx, other) return (Cfg.M1[idx] and Cfg.M1[idx].color or other):Lerp(Color3.fromRGB(40, 40, 46), 0.25) end
function Duel.start(first, a, b) -- first : ce joueur est celui dont le terrain monte vers 1 ; a, b : les deux sorts
	t0, mine, at, show, beat, last = os.clock(), first, 0.5, 0.5, 0, 0
	local ca, cb = colour(a, Color3.fromRGB(40, 200, 182)), colour(b, Color3.fromRGB(255, 88, 18))
	ours.BackgroundColor3, theirs.BackgroundColor3 = if first then ca else cb, (if first then cb else ca):Lerp(Color3.new(), 0.55) -- le sien vif, celui de l'autre sombre : lisible même avec deux sorts pareils
	pull, sent, saidAt, before = 0, 0, 0, nil
	gui.Enabled = true
end
function Duel.stop()
	if gui.Enabled then UIS.MouseDeltaSensitivity = 1 end
	gui.Enabled = false
end
-- la souris tire sur les fils, à gauche ou à droite. Ils résistent, se détendent si on s'arrête, et cassent au bout.
-- Souris verrouillée : la position ne change pas, on lit donc son mouvement ; la caméra, elle, bouge à peine pendant ce temps
local thrown, tugged
function Duel.flick(f, g) thrown, tugged = f, g end
local function tug(now, dt, root)
	local F = C.fling
	local locked = UIS.MouseBehavior ~= Enum.MouseBehavior.Default
	UIS.MouseDeltaSensitivity = if locked then F.grip else 1
	local spot = UIS:GetMouseLocation()
	local dx = if locked then UIS:GetMouseDelta().X / F.grip elseif before then spot.X - before.X else 0
	before = if locked then nil else spot
	if now - t0 < 0.15 then return end
	-- la droite de l'écran n'est pas toujours celle du personnage
	if workspace.CurrentCamera.CFrame.RightVector:Dot(root.CFrame.RightVector) < 0 then dx = -dx end
	local gain = dx / (workspace.CurrentCamera.ViewportSize.X * F.sweep)
	if gain * pull > 0 then gain *= 1 - 0.35 * math.min(math.abs(pull), 1) end
	pull = math.clamp(pull * math.exp(-F.slack * dt) + gain, -1, 1)
	if now - t0 < F.after then pull = math.clamp(pull, -0.8, 0.8) end
	if math.abs(pull) > 0.985 then
		if thrown then thrown(if pull > 0 then 1 else -1) end
		pull = if pull > 0 then 0.9 else -0.9 -- le serveur répond tout de suite après
	elseif tugged and now - saidAt > 0.08 and math.abs(pull - sent) > 0.04 then
		saidAt, sent = now, pull
		tugged(pull)
	end
	return pull
end
function Duel.press()
	local now = os.clock()
	if now - last < 0.04 then return false end
	last, beat = now, 1
	at = math.min(at + C.step, 1) -- montré tout de suite ; le serveur corrige ensuite
	return true
end
function Duel.move(x) at = if mine then x else 1 - x end
function Duel.step(dt, root) -- rend la tension des fils, de -1 à 1
	local now = os.clock()
	tug(now, dt, root)
	scale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.55, 1.6)
	show += (at - show) * 0.25
	beat *= 0.84
	local x = math.clamp(show, 0.01, 0.99)
	ours.Size, theirs.Size, front.Position = UDim2.fromScale(x, 1), UDim2.fromScale(1 - x, 1), UDim2.fromScale(x, 0)
	local tense = math.abs(pull)
	hint.TextTransparency = if now - t0 < C.fling.after and tense < 0.1 then 1 else 0.25 * (1 - tense)
	hint.Rotation = if tense > 0.6 then math.random(-10, 10) / 10 * tense else 0
	word.TextSize = 40 + 3 * math.sin((now - t0) * 14) + 12 * beat
	word.Rotation = 3 * beat * (if math.floor(now * 9) % 2 == 0 then 1 else -1)
	word.TextTransparency = if now - last > 0.5 or now - t0 < 1 then 0 else 0.35
	return pull
end
return Duel
