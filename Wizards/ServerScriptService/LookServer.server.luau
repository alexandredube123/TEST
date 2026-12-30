-- Les personnages du joueur : 3 emplacements, avec leur nom, leur famille et leur apparence. Tout est décidé et gardé ici.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local WZ = game:GetService("ReplicatedStorage"):WaitForChild("WZ")
local Looks = require(WZ:WaitForChild("Looks"))
local Families = require(WZ:WaitForChild("Families"))
local Barre = require(WZ:WaitForChild("Barre"))
local Remote, Slots = WZ:WaitForChild("Look"), WZ:WaitForChild("Slots")
local rng = Random.new()

local okStore, store = pcall(function() return DataStoreService:GetDataStore("Slots_v1") end)
local okOld, oldLooks = pcall(function() return DataStoreService:GetDataStore("Looks_v1") end)
local data = {} -- [joueur] = { slots, pending, rolls, saved, loaded }
local last, calls = {}, {}

local function try(f)
	for i = 1, 3 do
		local ok, r = pcall(f)
		if ok then return true, r end
		if i < 3 then task.wait(1) end
	end
	return false
end
local function dress(player)
	if player.Character then Looks.apply(player.Character, Looks.read(player)) end
end

-- sauvegarde : jamais si le chargement a raté, sinon on effacerait les personnages du joueur
local function save(player)
	local d = data[player]
	if not d or not d.saved or not d.dirty or d.busy then return end
	d.dirty, d.busy = false, true
	local pack = { v = 1, slots = {}, pending = {}, rolls = d.rolls }
	for i = 1, Families.Slots do
		pack.slots[tostring(i)], pack.pending[tostring(i)] = d.slots[i], d.pending[i]
	end
	if not try(function() store:SetAsync("p" .. player.UserId, pack) end) then
		d.dirty = true
		warn("Personnages non sauvegardés pour " .. player.Name)
	end
	d.busy = false
end
local function touch(player)
	local d = data[player]
	d.dirty = true
	if d.waiting then return end
	d.waiting = true
	task.delay(4, function()
		d.waiting = false
		if data[player] == d then save(player) end
	end)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 5)
		if not char.Parent then char.AncestryChanged:Wait() end
		char:SetAttribute("Cape", player:GetAttribute("Cape"))
		char:SetAttribute("Mask", player:GetAttribute("Mask"))
		char:SetAttribute("Uniform", player:GetAttribute("Uniform"))
		dress(player)
	end)
	dress(player)
	local d = { slots = {}, pending = {}, rolls = Families.Rolls }
	local ok, pack = false, nil
	if okStore then ok, pack = try(function() return store:GetAsync("p" .. player.UserId) end) end
	if not player.Parent then return end
	d.saved = ok
	if ok and type(pack) == "table" then
		d.rolls = math.clamp(tonumber(pack.rolls) or 0, 0, 1000)
		for i = 1, Families.Slots do
			local s, p = pack.slots and pack.slots[tostring(i)], pack.pending and pack.pending[tostring(i)]
			if type(s) == "table" and Families.Families[s.family] then d.slots[i] = { first = tostring(s.first), family = s.family, look = Looks.clean(s.look), made = s.made, wand = if type(s.wand) == "string" and WZ.Wands:FindFirstChild(s.wand) then s.wand else nil, bar = if type(s.bar) == "string" then Barre.write(Barre.read(s.bar)) else nil } end
			if Families.Families[p] then d.pending[i] = p end
		end
	elseif ok and okOld then -- premier passage : on repart de l'apparence déjà choisie avant les emplacements
		local _, l = try(function() return oldLooks:GetAsync("p" .. player.UserId) end)
		d.look = l and Looks.clean(l) or nil
	end
	if player.Parent then data[player] = d end
end

local function view(d)
	local out = { slots = {}, rolls = d.rolls, saved = d.saved }
	for i = 1, Families.Slots do
		local s = d.slots[i]
		out.slots[i] = if s then { first = s.first, family = s.family, look = s.look } else false
	end
	return out
end
local function enter(player, d, i, fresh)
	local s = d.slots[i]
	d.current = i
	player:SetAttribute("Look", HttpService:JSONEncode(s.look))
	player:SetAttribute("FirstName", s.first)
	player:SetAttribute("Family", s.family)
	player:SetAttribute("Wand", s.wand)
	player:SetAttribute("Bar", s.bar or Barre.write(Barre.read()))
	dress(player)
	player:SetAttribute("LookNew", fresh) -- le menu d'apparence s'ouvre pour un nouveau personnage
end

local ACTION = {
	List = function(player, d) return view(d) end,
	-- la famille est tirée une fois et reste liée à l'emplacement : quitter et revenir ne donne pas un tirage gratuit
	New = function(player, d, i)
		if d.slots[i] then return end
		if not d.pending[i] then
			d.pending[i] = Families.roll(rng)
			touch(player)
		end
		return { family = d.pending[i], rolls = d.rolls }
	end,
	Roll = function(player, d, i)
		if d.slots[i] or not d.pending[i] or d.rolls < 1 then return end
		d.rolls -= 1
		d.pending[i] = Families.roll(rng)
		touch(player)
		return { family = d.pending[i], rolls = d.rolls }
	end,
	Create = function(player, d, i, first)
		if d.slots[i] or not d.pending[i] or type(first) ~= "string" or not Families.sex(first) then return end
		local look = d.look or Looks.clean(nil)
		look.Body = if Families.sex(first) == "Female" then 2 else 1 -- point de départ ; il peut encore changer dans le menu
		d.slots[i] = { first = first, family = d.pending[i], look = look, made = os.time() }
		d.pending[i] = nil
		touch(player)
		enter(player, d, i, true)
		return true
	end,
	Play = function(player, d, i)
		if not d.slots[i] then return end
		enter(player, d, i, false)
		return true
	end,
	Delete = function(player, d, i)
		if not d.slots[i] or d.current then return end
		d.slots[i] = nil
		touch(player)
		return view(d)
	end,
}
Slots.OnServerInvoke = function(player, action, i, first)
	local t = os.clock()
	while not data[player] do
		if not player.Parent or os.clock() - t > 20 then return end
		task.wait(0.1)
	end
	if not ACTION[action] or t - (calls[player] or -1) < 0.08 then return end
	calls[player] = t
	if action ~= "List" and (type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > Families.Slots) then return end
	return ACTION[action](player, data[player], i, first)
end

Remote.OnServerEvent:Connect(function(player, look)
	local d = data[player]
	if type(look) ~= "table" or not d or not d.current or os.clock() - (last[player] or -10) < 1.5 then return end
	last[player] = os.clock()
	look = Looks.clean(look)
	d.slots[d.current].look = look
	player:SetAttribute("Look", HttpService:JSONEncode(look))
	player:SetAttribute("LookNew", false)
	dress(player)
	touch(player)
end)

-- ordre des sorts, choisi dans le grimoire. Une place invalide ou en double devient vide
WZ:WaitForChild("Bar").OnServerEvent:Connect(function(player, text)
	local d = data[player]
	if type(text) ~= "string" or #text > 200 or not d or not d.current then return end
	local bar = Barre.write(Barre.read(text))
	d.slots[d.current].bar = bar
	player:SetAttribute("Bar", bar)
	touch(player)
end)

-- baguette choisie chez le marchand : il faut être devant lui
WZ:WaitForChild("WandPick").OnServerEvent:Connect(function(player, name)
	local d, keeper = data[player], workspace:FindFirstChild("Shopkeeper")
	local char = player.Character
	if type(name) ~= "string" or not d or not d.current or not keeper or not char or not WZ.Wands:FindFirstChild(name) then return end
	if (char:GetPivot().Position - keeper:GetPivot().Position).Magnitude > 18 then return end
	d.slots[d.current].wand = name
	player:SetAttribute("Wand", name)
	touch(player)
end)

Players.PlayerRemoving:Connect(function(p)
	save(p)
	last[p], calls[p], data[p] = nil, nil, nil
end)
game:BindToClose(function()
	local n = 0
	for p in data do
		n += 1
		task.spawn(function()
			save(p)
			n -= 1
		end)
	end
	local t = os.clock()
	while n > 0 and os.clock() - t < 20 do task.wait() end
end)
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
