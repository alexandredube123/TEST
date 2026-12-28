-- La caméra ne traverse pas les murs du quartier.
-- Celle de Roblox ignore les pièces invisibles, et nos collisions le sont : on refait donc le test ici, juste après elle.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local RADIUS = 0.45 -- marge autour de la caméra : le mur n'entre jamais dans l'image
local NEAR = 1.5 -- plus près que ça, on cache son propre personnage
local walls = workspace:WaitForChild("Quartier"):WaitForChild("Collisions")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { walls }

-- dans la boutique, la porte se referme derrière le joueur : la caméra reste donc à l'intérieur avec lui
local shop = workspace.Quartier:WaitForChild("Batiments"):WaitForChild("The Wanders"):GetAttribute("Origine")
local DOOR = -14.3 -- la façade, dans le repère de la boutique
local function inside(from, dir, want)
	local p, d = shop:PointToObjectSpace(from), shop:VectorToObjectSpace(dir)
	if p.Z > DOOR and p.Z < 14.3 and math.abs(p.X) < 9.6 and p.Y > 0 and p.Y < 24 and p.Z + d.Z * want < DOOR then
		return math.max((DOOR - p.Z) / d.Z - RADIUS, 0.3)
	end
	return want
end

-- en fumée : la caméra monte et recule, pour voir la traînée d'en haut au lieu de voler dedans
local LIFT, BACK, FAREST = 4.6, 8, 26
local rise = 0
local room -- distance permise en ce moment
local hidden
local function veil(char, on)
	if on == (hidden == char) or not char then return end
	if not on and char:GetAttribute("SmokeLocal") then return end -- la fumée s'en occupe
	hidden = if on then char else nil
	for _, x in char:GetDescendants() do
		if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier = if on then 1 else 0 end
	end
end

RunService:BindToRenderStep("CameraMurs", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam, char = workspace.CurrentCamera, player.Character
	if cam.CameraType ~= Enum.CameraType.Custom or not char then
		room = nil
		return
	end
	local from = cam.Focus.Position
	rise += ((if char:GetAttribute("SmokeLocal") then 1 else 0) - rise) * (1 - math.exp(-(if char:GetAttribute("SmokeLocal") then 5 else 3.2) * dt))
	if rise > 0.004 then
		local at = cam.CFrame
		local far = (at.Position - from).Magnitude
		local back = math.clamp(FAREST - far, 0, BACK)
		cam.CFrame = at + (at.UpVector * LIFT - at.LookVector * back) * rise
	end
	local gap = cam.CFrame.Position - from
	local want = gap.Magnitude
	if want < 1 then
		room = nil
		return
	end
	local dir = gap / want
	local hit = workspace:Spherecast(from, RADIUS, dir * want, params)
	local free = if hit then math.max(hit.Distance - 0.05, 0.3) else want
	-- une boule qui part déjà collée à un mur ne le voit pas : un rayon fin vérifie derrière
	local thin = workspace:Raycast(from, dir * (want + RADIUS), params)
	if thin then free = math.min(free, math.max(thin.Distance - RADIUS, 0.3)) end
	free = math.min(free, inside(from, dir, want))
	-- elle avance tout de suite, puis recule en douceur
	room = if not room or free < room then free else room + (free - room) * (1 - math.exp(-7 * dt))
	if room < want - 0.01 then cam.CFrame = cam.CFrame.Rotation + from + dir * room else room = nil end
	veil(char, room ~= nil and room < NEAR)
end)
