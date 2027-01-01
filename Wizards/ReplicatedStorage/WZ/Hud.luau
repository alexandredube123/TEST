-- Vie, mana, sorts, fumée et états, en bas de l'écran.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Art = require(script.Parent:WaitForChild("Art"))
local Cfg = require(script.Parent:WaitForChild("Config"))
local Barre = require(script.Parent:WaitForChild("Barre"))
local CREAM = Color3.fromRGB(222, 211, 186)
local FONT = Font.fromEnum(Enum.Font.SpecialElite)
local W, SLOT = 420, 72
local CRIT = Cfg.Later.Critical
local KNOWN = Barre.ROW
local second = false -- la deuxième page de sorts est montrée
local SLOTS = KNOWN + (if CRIT then 1 else 0) -- les sorts, puis le critique (R)
local function spellOf(i) return if i > KNOWN then "Critical" else Barre.list[i + (if second then KNOWN else 0)] end
-- états montrés au-dessus des sorts, seulement pendant qu'ils durent
local STATES = {
	{ icon = "st_bleed", on = function(char) return char:GetAttribute("Bleed") end, color = Color3.fromRGB(206, 92, 84) },
	{ icon = "st_disarmed", on = function(char) return char:GetAttribute("Disarmed") end },
	{ icon = "st_agony", on = function(char) return char:GetAttribute("Agony") end, color = Color3.fromRGB(206, 92, 84) },
	{ icon = "st_daze", on = function(char, me, now) return now < math.min(me.daze, now + 5) and not char:GetAttribute("Agony") end },
}

local function new(class, props, parent)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end

local Hud = {}
function Hud.start(who, near) -- near : quelqu'un à terre qu'on peut aider
	local gui = new("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- bords de l'écran : encre noire quand il souffre, brume pâle quand il n'a presque plus de vie
	local pain = Art.piece("hurt_dark", 1, { Name = "Pain", Size = UDim2.fromScale(1, 1), ResampleMode = Enum.ResamplerMode.Pixelated, ImageTransparency = 1 }, gui)
	local weak = Art.piece("hurt_light", 1, { Name = "Weak", Size = UDim2.fromScale(1, 1), ResampleMode = Enum.ResamplerMode.Pixelated, ImageTransparency = 1, ImageColor3 = Color3.fromRGB(214, 150, 140) }, gui)
	local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(W, 164), BackgroundTransparency = 1 }, gui)
	local scale = new("UIScale", {}, box)

	-- fond d'ardoise, la vie perdue (os) qui descend en retard, la barre, puis le cadre par-dessus
	local function bar(name, y, h, colour, lost, inset, size)
		local f = new("Frame", { Name = name, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, y), Size = UDim2.fromOffset(W, h), BackgroundTransparency = 1 }, box)
		local hole = new("Frame", { Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -2 * inset, 1, -2 * inset), BackgroundColor3 = Color3.fromRGB(27, 37, 46), BorderSizePixel = 0 }, f)
		local function strip(c, z) return new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = z }, hole) end
		local late = lost and strip(Color3.fromRGB(227, 214, 191), 2)
		local fill = strip(colour, 3)
		Art.piece("bar", W, { Size = UDim2.fromScale(1, 1), SliceScale = size, ZIndex = 4 }, f)
		return { now = 1, late = 1, wait = 0, fill = fill, lost = late }
	end
	local mana = bar("Mana", 0, 24, Color3.fromRGB(72, 114, 125), false, 4, 0.33)
	local hp = bar("Health", -26, 28, Color3.fromRGB(136, 45, 44), true, 4, 0.33)

	local slots = {}
	local left = -(SLOTS * (SLOT + 6) + 62) / 2 -- les sorts, puis la fumée, centrés ensemble
	local function key(s, str, dim)
		local k = new("TextLabel", { Name = "Key", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(34, 17), FontFace = FONT, Text = str, TextSize = 13, TextColor3 = Art.INK, ZIndex = 6 }, s)
		local _, skin = Art.skin(k, "tab", 0.36)
		if dim then k.TextTransparency, skin.ImageColor3 = 0.4, Color3.fromRGB(150, 150, 150) end
		return k, skin
	end
	for i = 1, SLOTS do
		local s = new("Frame", { Name = "Spell" .. i, Position = UDim2.new(0.5, left + (i - 1) * (SLOT + 6), 0, 18), Size = UDim2.fromOffset(SLOT, SLOT), BackgroundTransparency = 1 }, box)
		key(s, if i > KNOWN then "R" else tostring(i))
		local set = Art.skin(s, "frame", 0.34)
		local shade = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 0), BackgroundColor3 = Color3.fromRGB(72, 114, 125), BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 2 }, s)
		local name = new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -18), BackgroundTransparency = 1, FontFace = FONT, Text = "", TextSize = 14, TextScaled = true, TextColor3 = CREAM, ZIndex = 4 }, s)
		local cap = new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 6 }, name)
		slots[i] = { set = set, name = name, cap = cap, shade = shade, cool = 0, lit = 0 }
	end
	-- Ctrl : l'onglet s'allume quand la deuxième page est montrée
	local ctrl = new("TextLabel", { Name = "Ctrl", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, left - 8, 0, 54), Size = UDim2.fromOffset(46, 20), FontFace = FONT, Text = "Ctrl", TextSize = 14, TextColor3 = Art.INK, ZIndex = 6 }, box)
	local _, ctrlSkin = Art.skin(ctrl, "tab", 0.36)
	-- la fumée (E)
	local puff = Art.piece("round", 68, { Name = "Smoke", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, left + SLOTS * (SLOT + 6) + 34, 0, 54) }, box)
	local ghost = Art.piece("st_smoke", 46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ImageColor3 = CREAM, ZIndex = 2 }, puff)
	key(puff, "E")
	-- états
	local row = new("Frame", { Name = "States", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(W, 46), BackgroundTransparency = 1 }, box)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local marks = {}
	for i, st in STATES do
		local f = new("Frame", { Name = st.icon, LayoutOrder = i, Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Visible = false }, row)
		Art.skin(f, "frame", 0.36)
		Art.piece(st.icon, 36, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = st.color or CREAM, ZIndex = 2 }, f)
		marks[i] = f
	end

	-- quelqu'un à terre tout près : B ; soi-même à terre : le temps qui reste
	local help = new("Frame", { Name = "Help", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -44), Size = UDim2.fromOffset(200, 26), BackgroundTransparency = 1, Visible = false }, box)
	local cap = new("TextLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 42, 0.5, 0), Size = UDim2.fromOffset(28, 20), FontFace = FONT, Text = "B", TextSize = 14, TextColor3 = Art.INK, ZIndex = 6 }, help)
	Art.skin(cap, "tab", 0.36)
	local line = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = FONT, Text = "", TextSize = 20, TextColor3 = CREAM, TextStrokeTransparency = 0.6, TextXAlignment = Enum.TextXAlignment.Center }, help)
	local look = 0

	Art.guard(gui)
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		scale.Scale = math.clamp(cam.ViewportSize.Y / 1080, 0.8, 1.6)
		box.Visible = not Players.LocalPlayer:GetAttribute("Reading") -- rien derrière le grimoire ouvert
		local me = who()
		if not me or not me.char.Parent then return end
		local now = os.clock()
		local h = math.clamp(me.hum.Health / me.hum.MaxHealth, 0, 1)
		if h < hp.now - 0.001 then hp.wait = now + 0.45 end -- la partie perdue reste un instant, puis fond
		hp.now = h
		hp.late = if h >= hp.late then h elseif now > hp.wait then math.max(h, hp.late - dt * 0.55) else hp.late
		hp.fill.Size, hp.lost.Size = UDim2.fromScale(h, 1), UDim2.fromScale(hp.late, 1)
		local most = me.char:GetAttribute("MaxMana") or Cfg.Mana.max
		local m = (me.char:GetAttribute("Mana") or 0) / most
		mana.now += (m - mana.now) * (1 - math.exp(-14 * dt))
		mana.fill.Size = UDim2.fromScale(mana.now, 1)
		local till = me.char:GetAttribute("Down")
		if till then
			help.Visible, cap.Visible, line.Position = me.hum.Health > 0, false, UDim2.new()
			line.Text = "Getting up in " .. math.max(1, math.ceil(till - workspace:GetServerTimeNow()))
		elseif now > look then
			look = now + 0.15
			help.Visible, cap.Visible, line.Position, line.Text = near(me) ~= nil, true, UDim2.fromOffset(18, 0), "Help up"
		end
		second = Barre.second()
		ctrlSkin.ImageColor3 = if second then Color3.new(1, 1, 1) else Color3.fromRGB(150, 146, 140)
		local ease = Players.LocalPlayer:GetAttribute("NoCooldown") == true
		for i, s in slots do
			local name = spellOf(i)
			local spell = name and Cfg.Spells[name]
			if not spell then
				if s.is ~= false then
					s.is = false
					s.set("frame_dim")
					s.shade.Size, s.name.Text = UDim2.new(1, -12, 0, 0), ""
				end
				continue
			end
			local ready = me.cool[name] or 0
			if s.is ~= name then s.is, s.cool, s.lit = name, ready, 0 end -- une autre rangée : rien ne clignote
			if ready ~= s.cool then
				s.cool = ready
				s.lit = now + 0.3 -- le cadre clair s'allume quand le sort part
			end
			local wait = math.max(0, ready - now)
			local poor = not ease and m * most < spell.mana
			s.set(if now < s.lit then "frame_on" elseif wait > 0.05 then "frame_cool" elseif poor then "frame_dim" else "frame")
			s.shade.Size = UDim2.new(1, -12, (1 - 12 / SLOT) * wait / spell.cooldown, 0)
			s.name.Text = if wait > 0.05 then tostring(math.ceil(wait)) elseif spell.name:find(" ") then spell.name:gsub(" ", "\n") elseif #spell.name > 9 then spell.name:sub(1, #spell.name // 2) .. "-\n" .. spell.name:sub(#spell.name // 2 + 1) else spell.name -- un nom long passe sur deux lignes
			s.cap.MaxTextSize = if wait > 0.05 then 26 else 15 -- un nom long rétrécit pour rester dans sa case
			s.name.TextTransparency = if wait <= 0.05 and poor then 0.5 else 0
		end
		local flying = me.char:GetAttribute("SmokeLocal")
		local rest = now < (me.smokeReady or 0)
		puff.ImageColor3 = if rest then Color3.fromRGB(120, 120, 120) else Color3.new(1, 1, 1)
		ghost.ImageTransparency = if flying then 0.1 elseif rest then 0.7 else 0.35
		for i, st in STATES do marks[i].Visible = st.on(me.char, me, now) and me.hum.Health > 0 or false end
		local beat = 0.5 + 0.5 * math.sin(now * 5)
		local a = if me.char:GetAttribute("Agony") then 0.05 + 0.2 * beat else 1
		pain.ImageTransparency += (a - pain.ImageTransparency) * (1 - math.exp(-8 * dt))
		local b = if h < 0.3 and h > 0 then 0.35 + 0.3 * beat else 1
		weak.ImageTransparency += (b - weak.ImageTransparency) * (1 - math.exp(-5 * dt))
		pain.Visible, weak.Visible = pain.ImageTransparency < 0.98, weak.ImageTransparency < 0.98
	end)
	task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(Art.all()) end)
	return gui
end
return Hud
