-- La santé mentale, vue par les joueurs : couleur de la magie, coins de l'écran. Le serveur tient le chiffre (attribut Sanity, de 100 à 0).
-- Les tics de tête sont dans Corps, pour que tout le monde les voie.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Cfg = require(script.Parent:WaitForChild("Config"))
local Folie = { BLACK = Color3.fromRGB(8, 6, 12) }
local WHITE, GREY, VIOLET = Color3.fromRGB(238, 245, 255), Color3.fromRGB(128, 126, 142), Color3.fromRGB(52, 42, 66)

-- 0 : l'esprit clair ; 1 : la folie. nil : personnage sans santé mentale (mannequin)
function Folie.of(char)
	local v = char and char:GetAttribute("Sanity")
	return v and math.clamp(1 - v / Cfg.Sanity.max, 0, 1)
end
-- couleur d'un sort, et à quel point il est noir. Sans couleur à lui (M1), le sort va du blanc au noir. keep : ce qu'il garde toujours de sa couleur
function Folie.shade(char, color, keep)
	local m = Folie.of(char)
	if not m then return color, 0 end
	if color then
		local k = m * m * (1 - (keep or 0.1))
		return color:Lerp(Folie.BLACK, k), k
	end
	local c = if m < 0.45 then WHITE:Lerp(GREY, m / 0.45) elseif m < 0.75 then GREY:Lerp(VIOLET, (m - 0.45) / 0.3) else VIOLET:Lerp(Folie.BLACK, (m - 0.75) / 0.25)
	return c, math.clamp((m - 0.2) / 0.7, 0, 1)
end

---------------------------------------------------------------- l'écran
local gui, edge, tone
local show, clock = 0, 0
local function build()
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Folie", true, false, 1
	edge = Instance.new("ImageLabel")
	edge.Name, edge.Image, edge.BackgroundTransparency, edge.ImageTransparency = "Edge", "rbxassetid://112613695335932", 1, 1
	edge.AnchorPoint, edge.Position, edge.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.6, 1.6)
	edge.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	tone = Lighting:FindFirstChild("Madness") or Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "Madness", Lighting
end
function Folie.step(dt)
	if not gui then build() end
	local m = Folie.of(Players.LocalPlayer.Character) or 0
	show += (m - show) * (1 - math.exp(-2.2 * dt))
	clock += dt
	local a = math.clamp((show - 0.12) / 0.88, 0, 1)
	-- l'ombre respire : lentement au début, comme un cœur affolé à la fin
	local beat = math.sin(clock * (1.1 + 3.4 * a)) * (0.02 + 0.05 * a)
	gui.Enabled = a > 0.005
	edge.ImageTransparency = 1 - math.clamp(a ^ 0.7 * 0.97 + beat, 0, 0.98)
	local wide = 1.62 - 0.56 * a - beat * 0.6
	edge.Size = UDim2.fromScale(wide, wide)
	tone.Enabled = a > 0.005
	tone.Saturation, tone.Contrast, tone.Brightness = -0.4 * a, 0.08 * a, -0.03 * a
end
return Folie
