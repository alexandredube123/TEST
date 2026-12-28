-- Détection du décor pour le parkour : murs, rebords et obstacles. Ne bouge rien, renvoie seulement ce qu'il y a autour.
-- Marche avec n'importe quel objet solide. Mets l'attribut NoParkour = true sur un objet pour qu'il soit ignoré.
local CollectionService = game:GetService("CollectionService")

local Parkour = {} -- repris de Kagura (KatanaParkour)

local UP = Vector3.yAxis
local FLAT = Vector3.new(1, 0, 1)
local STEEP = 0.5 -- pente la plus raide où il peut se hisser (0.5 = 60 degrés)
local ROOM = 2.5 -- profondeur qu'il faut pour se tenir sur un rebord
local FOOT = 3 -- hauteur du centre du personnage au-dessus de ses pieds

local params = RaycastParams.new()
params.RespectCanCollide = true
local refreshedAt = 0

local function cast(from: Vector3, direction: Vector3): RaycastResult?
	if os.clock() - refreshedAt > 0.3 then
		refreshedAt = os.clock()
		local ignored: { Instance } = CollectionService:GetTagged("Fighter")
		local effects = workspace:FindFirstChild("SpellFX")
		if effects then
			table.insert(ignored, effects)
		end
		params.FilterDescendantsInstances = ignored
	end
	return workspace:Raycast(from, direction, params)
end

local function isWall(hit: RaycastResult?): boolean
	return hit ~= nil and math.abs(hit.Normal.Y) < 0.25 and not hit.Instance:GetAttribute("NoParkour")
end

function Parkour.Flat(vector: Vector3): Vector3?
	local flat = vector * FLAT
	return if flat.Magnitude > 0.05 then flat.Unit else nil
end

-- distance entre les pieds et le sol (math.huge si rien)
function Parkour.Height(root: BasePart): number
	local hit = cast(root.Position, Vector3.new(0, -40, 0))
	return if hit then hit.Distance - FOOT else math.huge
end

-- pente du sol dans une direction : + quand ça descend, 0 à plat
function Parkour.Slope(root: BasePart, direction: Vector3): number
	local hit = cast(root.Position, Vector3.new(0, -6, 0))
	return if hit then hit.Normal:Dot(direction) else 0
end

-- mur devant, face au personnage
function Parkour.Front(root: BasePart, direction: Vector3, reach: number): RaycastResult?
	for _, height in { 0.4, -1.2, 1.6 } do
		local hit = cast(root.Position + UP * height, direction * reach)
		if isWall(hit) and direction:Dot(-(hit :: RaycastResult).Normal) > 0.72 then
			return hit
		end
	end
	return nil
end

-- mur sur le côté, assez haut pour courir dessus. Renvoie 1 (droite) ou -1 (gauche)
function Parkour.Side(root: BasePart, direction: Vector3): (number?, RaycastResult?)
	local right = direction:Cross(UP)
	for _, side in { 1, -1 } do
		local ray = right * side * 3.5
		local hit = cast(root.Position, ray)
		-- un mur abîmé suffit : il doit seulement continuer au-dessus ou en dessous
		if isWall(hit) and (isWall(cast(root.Position + UP * 1.6, ray)) or isWall(cast(root.Position - UP * 1.6, ray))) then
			return side, hit
		end
	end
	return nil, nil
end

-- le mur est-il toujours là ?
function Parkour.Touch(root: BasePart, normal: Vector3, reach: number): RaycastResult?
	local hit = cast(root.Position, -normal * reach)
	return if isWall(hit) then hit else nil
end

function Parkour.Blocked(root: BasePart, direction: Vector3, reach: number): boolean
	return cast(root.Position, direction * reach) ~= nil
end

-- au ras du sol : ce qui arrête quelqu'un qui glisse (une barre à hauteur de tête ne compte pas)
function Parkour.Low(root: BasePart, direction: Vector3, reach: number): boolean
	local hit = cast(root.Position - UP * 1.6, direction * reach)
	return hit ~= nil and math.abs(hit.Normal.Y) < 0.35 and direction:Dot(-hit.Normal) > 0.5
end

-- pendant une course sur un mur : une pierre dépasse-t-elle devant l'épaule, les pieds ou la tête ?
function Parkour.Bump(root: BasePart, normal: Vector3, along: Vector3, reach: number): boolean
	for _, offset in { Vector3.zero, -normal * 0.9, UP * 1.7 - normal * 0.6, UP * -2 - normal * 0.6 } do
		local hit = cast(root.Position + offset, along * reach)
		if hit and hit.Normal:Dot(along) < -0.45 then
			return true
		end
	end
	return false
end

-- pendant l'escalade : quelque chose au-dessus de la tête ou des épaules ?
function Parkour.Overhead(root: BasePart, normal: Vector3, reach: number): boolean
	local side = normal:Cross(UP)
	for _, offset in { Vector3.zero, -normal * 0.8, side * 1.1 - normal * 0.4, side * -1.1 - normal * 0.4 } do
		if cast(root.Position + offset, UP * reach) then
			return true
		end
	end
	return false
end

-- accroché au mur : y a-t-il encore du mur de ce côté ?
function Parkour.Beside(root: BasePart, normal: Vector3, direction: Vector3): boolean
	return cast(root.Position + direction * 0.9, -normal * 4) ~= nil and cast(root.Position, direction * 1.6) == nil
end

-- en s'écartant un peu du mur (relief, surplomb), le passage est-il libre ?
function Parkour.Around(root: BasePart, normal: Vector3, out: number, direction: Vector3, reach: number): boolean
	return cast(root.Position, normal * out) == nil and cast(root.Position + normal * out, direction * reach) == nil
end

-- haut du mur à portée de main, avec la place de s'y tenir. Renvoie la position finale du personnage
function Parkour.Ledge(root: BasePart, wall: RaycastResult): Vector3?
	local into = Parkour.Flat(-wall.Normal)
	if not into then
		return nil
	end
	local y = root.Position.Y
	local above = Vector3.new(wall.Position.X, y + 4.2, wall.Position.Z) + into * 0.6
	local top = cast(above, Vector3.new(0, -5.2, 0))
	if not top or top.Normal.Y < STEEP or top.Position.Y < y - 0.7 then
		return nil
	end
	-- appui de fenêtre, corniche, bandeau : le mur continue juste derrière, il n'y a pas la place de s'y tenir
	-- on regarde depuis le corps, jamais depuis l'intérieur d'une pièce
	local depth = math.max((top.Position - root.Position):Dot(into), 0.5)
	for _, height in { 1.1, 2.7 } do
		if isWall(cast(top.Position + UP * height - into * depth, into * (depth + ROOM - 0.5))) then
			return nil
		end
	end
	if cast(top.Position + UP * 0.1, UP * 4.6) or cast(root.Position, UP * math.max(top.Position.Y - y + 1.5, 1)) then
		return nil
	end
	-- toit en pente : on pose les pieds sur le point le plus haut sous le corps, jamais dans les tuiles
	local spot, side, ground = top.Position + into * 0.9, into:Cross(UP) * 0.9, top.Position.Y
	for _, offset in { Vector3.zero, side, -side, into * 0.5, into * -0.4 } do
		local floor = cast(spot + offset + UP * 3.2, UP * -5)
		if floor then
			ground = math.max(ground, floor.Position.Y)
		end
	end
	return Vector3.new(spot.X, ground + FOOT, spot.Z)
end

-- obstacle à franchir : entre le genou et la poitrine. Renvoie { Top, To, Over, Rise (hauteur), Stair (escalier) }
function Parkour.Obstacle(root: BasePart, direction: Vector3, reach: number)
	local low = cast(root.Position - UP * 1.7, direction * reach)
	if not isWall(low) or direction:Dot(-(low :: RaycastResult).Normal) < 0.6 then
		return nil
	end
	local hit = low :: RaycastResult
	local feet = root.Position.Y - FOOT
	local function surface(distance: number, from: number, length: number)
		local point = hit.Position + direction * distance
		return cast(Vector3.new(point.X, from, point.Z), Vector3.new(0, -length, 0))
	end
	local top = surface(0.35, feet + 5.6, 4.4)
	if not top or top.Normal.Y < 0.8 then
		return nil
	end
	local height = top.Position.Y
	-- escalier : une autre marche plus haute juste derrière
	local stair = false
	for _, distance in { 1.4, 2.2, 3.2 } do
		local after = surface(distance, height + 2.8, 2.5)
		stair = stair or (after ~= nil and after.Position.Y > height + 0.3)
	end
	if height - feet > 5 or cast(root.Position, UP * (height - feet - 0.5)) then
		return nil
	end
	-- il faut de la place au-dessus
	if cast(Vector3.new(root.Position.X, height + 1.6, root.Position.Z), direction * (hit.Distance + 1.5)) then
		return nil
	end
	-- fin de l'obstacle : on passe par-dessus s'il est mince, sinon on monte dessus
	for distance = 0.75, 6.5, 0.5 do
		if not surface(distance, height + 1, 1.6) then
			local point = hit.Position + direction * (distance + 1.5)
			if not cast(Vector3.new(root.Position.X, height + 1.6, root.Position.Z), direction * (hit.Distance + distance + 2.2)) then
				local floor = cast(Vector3.new(point.X, height + 1, point.Z), Vector3.new(0, -12, 0))
				local y = math.max(if floor then floor.Position.Y + FOOT else -math.huge, height + 1)
				return { Top = height, To = Vector3.new(point.X, y, point.Z), Over = true, Rise = height - feet, Stair = stair }
			end
			break
		end
	end
	local point = hit.Position + direction * 1.3
	return { Top = height, To = Vector3.new(point.X, height + FOOT, point.Z), Over = false, Rise = height - feet, Stair = stair }
end

return Parkour
