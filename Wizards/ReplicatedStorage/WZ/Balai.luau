-- Le balai, vu par tout le monde : il arrive du ciel quand on l'appelle, se glisse sous le sorcier, suit son corps, puis repart seul.
-- Le vol est dans Parkour. Ici, seulement le modèle, d'après l'attribut Broom du personnage.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local WZ = script.Parent
local Cfg = require(WZ:WaitForChild("Config"))
local Corps = require(WZ:WaitForChild("Corps"))
local Son = require(WZ:WaitForChild("Son"))
local Fumee = require(WZ:WaitForChild("Fumee"))
local SEAT = CFrame.new() -- le balai et la pose sont faits ensemble : le manche passe déjà dans les deux poings
local Kit = WZ:WaitForChild("BroomModel")
local CALL = Cfg.Broom.call
local AWAY = 1.3 -- durée du départ
local flying = {} -- [personnage] = le balai en cours
local leaving = {}

local function make()
	local b = { list = {}, box = Instance.new("Folder") }
	b.box.Name = "Broom"
	for _, src in Kit:GetChildren() do
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = b.box
		table.insert(b.list, { p, src:GetAttribute("Offset") })
	end
	-- des brins et de la poussière quand il file
	local tail = Instance.new("Attachment")
	tail.Position = Vector3.new(0, 0, 1.2)
	for _, x in b.list do if x[1].Name == "paille" then tail.Parent = x[1] end end
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.Rate, dust.Lifetime, dust.Speed = "rbxasset://textures/particles/smoke_main.dds", 0, NumberRange.new(0.4, 0.9), NumberRange.new(0.5, 2)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.9) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 1) })
	dust.Color, dust.LightInfluence, dust.Parent = ColorSequence.new(Color3.fromRGB(196, 200, 204)), 1, tail
	b.dust = dust
	b.box.Parent = workspace
	return b
end
local function place(b, cf)
	b.cf = cf
	for _, x in b.list do x[1].CFrame = cf * x[2] end
end
local function start(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or flying[char] then return end
	local b = make()
	b.root, b.t = root, 0
	local side = if math.random() < 0.5 then -1 else 1
	-- il descend de derrière, de côté, puis rase le sol
	b.from = root.CFrame * CFrame.new(side * 16, 24, 44)
	b.bend = root.CFrame * CFrame.new(side * 5, 0.6, 20)
	flying[char] = b
	place(b, b.from)
	task.delay(CALL * 0.3, function() if flying[char] == b then Son.Play("Swing", root) end end)
	task.delay(CALL * 0.92, function() if flying[char] == b then Son.Play("Jump", root, 0.8) end end)
end
local function stop(char)
	local b = flying[char]
	if not b then return end
	flying[char] = nil
	Fumee.hush(char, false)
	b.t = 0
	b.v = if b.root.Parent then b.root.AssemblyLinearVelocity else Vector3.zero
	leaving[b] = true
end
local function watch(char)
	char:GetAttributeChangedSignal("Broom"):Connect(function()
		if char:GetAttribute("Broom") then start(char) else stop(char) end
	end)
	if char:GetAttribute("Broom") then start(char) end
	char.Destroying:Once(function()
		local b = flying[char]
		flying[char] = nil
		if b then b.box:Destroy() end
	end)
end
CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watch)
for _, c in CollectionService:GetTagged("Fighter") do watch(c) end

RunService.RenderStepped:Connect(function(dt)
	for char, b in flying do
		if not b.root.Parent then
			flying[char] = nil
			b.box:Destroy()
			continue
		end
		b.t += dt
		-- le corps penche autour du milieu de son torse : le balai aussi, pour rester entre ses jambes
		local rig = Corps.Rigs[char]
		local ride = b.root.CFrame
		if rig and rig.lean and rig.seat and b.t > CALL then ride *= CFrame.new(rig.seat) * rig.lean * CFrame.new(-rig.seat) end
		ride *= SEAT
		-- en l'air, pas un bruit de pas
		if not b.quiet and b.t > CALL * 0.9 then
			b.quiet = true
			Fumee.hush(char, true)
		end
		local u = math.clamp(b.t / (CALL + 0.06), 0, 1)
		if u < 1 then
			local e = 1 - (1 - u) ^ 1.7
			local p0, p1, p2 = b.from.Position, b.bend.Position, ride.Position
			local at = p0:Lerp(p1, e):Lerp(p1:Lerp(p2, e), e)
			local way = (p1 - p0):Lerp(p2 - p1, e)
			local face = CFrame.lookAlong(at, way.Unit) * CFrame.Angles(0, 0, (1 - e) * 2.4)
			local k = math.clamp((u - 0.55) / 0.45, 0, 1)
			place(b, CFrame.new(at) * face.Rotation:Lerp(ride.Rotation, k * k * (3 - 2 * k)))
		else
			place(b, ride)
		end
		local pace = b.root.AssemblyLinearVelocity.Magnitude
		b.dust.Rate = if pace > 30 then math.min(26, pace * 0.3) else 0
	end
	for b in leaving do
		b.t += dt
		local u = b.t / AWAY
		if u >= 1 then
			leaving[b] = nil
			b.box:Destroy()
			continue
		end
		-- un petit recul, puis il file vers le ciel
		b.v = b.v:Lerp((b.cf.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0.75, 0)) * (110 * u * u), 1 - math.exp(-7 * dt))
		local at = b.cf.Position + b.v * dt
		local goal = if b.v.Magnitude > 4 then CFrame.lookAlong(at, b.v.Unit) else b.cf.Rotation + at
		place(b, CFrame.new(at) * b.cf.Rotation:Lerp(goal.Rotation, 1 - math.exp(-5 * dt)))
		if u > 0.7 then
			for _, x in b.list do x[1].Transparency = (u - 0.7) / 0.3 end
		end
	end
end)
return {}
