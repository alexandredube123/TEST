-- Tous les réglages du combat sont ici.
local function id(n) return "rbxassetid://" .. n end

local C = {
	-- où sont les cabines téléphoniques (marquées sur la carte)
	-- at : l'endroit exact dans le monde ; number : composé tout seul quand on choisit cette destination
	Booths = {
		{ name = "Park Gate", number = "101", at = Vector3.new(37.4, 0, 443.6) },
		{ name = "North Row", number = "204", at = Vector3.new(6.6, 0, 541) },
		{ name = "Mill Lane", number = "317", at = Vector3.new(-19.5, 0, 344) },
	},
	Travel = { suck = 1.15, dark = 0.35, spit = 0.6, wait = 2 }, -- voyage par téléphone : aspiré, noir, recraché, puis délai avant le suivant
	PartyMax = 4,
	Anims = {
		-- sans baguette
		IdleFree = id(99747528894694),
		WalkFree = id(131855505243879),
		SprintFree = id(123595290355797),
		-- baguette à la main
		Idle = id(85520178230105),
		Walk = id(128888850414399),
		Sprint = id(97258838836282),
		-- sortir / ranger
		Draw = id(125774543632909),
		Sheathe = id(82369872500610),
		-- stance de combat (les jambes de CombatWalk sont calculées dans Corps)
		Combat = id(78823852617954),
		CombatWalk = id(70966095203556),
		-- sorts de base
		M1_1 = id(123036448452004),
		M1_2 = id(91182581089932),
		M1_3 = id(81668263573823),
		M1_4 = id(86913135897670),
		-- parade : Parry chasse le sort à droite, Parry2 à gauche
		Parry = id(131228080687471),
		Parry2 = id(105863091203422),
		-- touché (épaule droite ou gauche en arrière), et son propre sort paré
		Hit = id(139631834141173),
		Hit2 = id(73852908464166),
		Parried = id(108664507288105),
		-- sorts
		CastDisarm = id(137356429053970),
		CastCrucio = id(110933913037421),
		Critical = id(75628233823648), -- R : la main vise, la baguette recule comme une corde d'arc, puis l'estoc
		Clash = id(132248253902053), -- tenir contre le sort de l'autre : trois façons, une chance sur trois chacune
		Clash2 = id(117052093049603),
		Clash3 = id(125747168743105),
		ClashFling = id(120393952726118), -- arracher les deux sorts sur le côté
		SitA = id(84171268234701), SitB = id(140070371736097), SitC = id(92846892601453), -- assis sur un banc
		HoodDown = id(135243451212342), HoodUp = id(110362792527168), CastAvada = id(75781444890106), CastDelere = id(94128266145864), CastSecarer = id(100754615041841), -- capuche et masque (T) ; les sorts qui tuent
		BroomCall = id(135609158552344), BroomRide = id(93137014829313),
		CrucioHold = id(97262115948758), -- tenir le sort
		CastSectum = id(121334832900295),
		Agony = id(98821736769511), -- celui qui subit Crucio
		Door = id(130426478458518), -- pousser une porte
		CastProtego = id(117363310066405), ProtegoHold = id(102001305372530), -- lever le bouclier, le tenir
		CastLumos = id(111379735689713),
		-- grimoire : le prendre à la ceinture et l'ouvrir, le lire, le refermer et le ranger
		BookOpen = id(79296298149939),
		BookRead = id(140274098208733),
		BookClose = id(74082600524736),
		-- la carte : la sortir de la poche, la déplier et la réveiller avec la baguette, la lire, la ranger
		MapOpen = id(109844420762060),
		MapRead = id(132406772312879),
		MapClose = id(120828635025832),
		-- parkour de Kagura et esquive (le saut, la chute et la réception sont faits par Corps)
		Slide = id(134819039854943),
		SlideJump = id(112937492336690),
		Vault = id(82778270786874),
		Mantle = id(101199197630125),
		Climb = id(138858207544281),
		WallRunLeft = id(77165527899348),
		WallRunRight = id(89612909300294),
		WallUp = id(92282685135629),
		SmokeIn = id(115198967408556),
		SmokeOut = id(128897524227471),
		DodgeL = id(84311047103247),
		DodgeR = id(123340534536766),
		DodgeB = id(138647214241359),
		DodgeF = id(140244839779765),
		Roll = id(110842481654673),
		RollB = id(82049961028249),
		RollL = id(127136874704617),
		RollR = id(92632017901714),
	},

	-- cast = moment où le sort part, len = durée avant le M1 suivant (secondes)
	M1 = {
		{ cast = 0.17, len = 0.42, dmg = 6, speed = 100, radius = 0.6, size = 0.5 },
		{ cast = 0.16, len = 0.42, dmg = 6, speed = 100, radius = 0.6, size = 0.5 },
		{ cast = 0.17, len = 0.44, dmg = 7, speed = 105, radius = 0.6, size = 0.55 },
		{ cast = 0.27, len = 0.85, dmg = 13, speed = 105, radius = 0.9, size = 0.8, knock = 45 },
	},
	ComboReset = 1.35,
	CombatTime = 5, -- secondes en stance de combat après une attaque, un sort, une parade ou une esquive
	Life = 2.2,

	-- santé mentale, de 100 (magie blanche) à 0 (magie noire). « mad » dans un sort : ce qu'il coûte. bench : rendu par seconde, assis sur un banc
	Sanity = { max = 100, bench = 5, twitch = 0.25 }, -- twitch : folie (0 à 1) à partir de laquelle la tête a des tics
	-- le balai (B). call : le temps qu'il arrive ; turn : plus c'est haut, plus il tourne serré
	Broom = { speed = 48, fast = 84, turn = 2.4, call = 0.82, cooldown = 1.2 },
	Mana = { max = 100, m1 = 5, regen = 14, delay = 0.8, parryGain = 15 },

	Guard = {
		radius = 3, -- taille de la zone de parade devant le joueur
		forward = 1.9,
		window = 0.3, -- secondes pendant lesquelles la parade marche
		cooldown = 0.8, -- délai avant une autre parade ; une parade réussie le remet à presque rien
		reward = 0.16,
		gesture = 0.36, -- durée du geste avant de pouvoir relancer un sort
		speed = 1.05, -- vitesse du sort dévié
		life = 0.9, -- il disparaît après ce temps
		maxSpeed = 200,
	},
	-- stun : pendant « daze », impossible d'attaquer ; pendant « freeze » (le tout début), impossible aussi de parer, d'esquiver ou de sprinter
	Stun = {
		Hit = { freeze = 0.22, daze = 0.5 },
		Flung = { freeze = 0.5, daze = 0.9 }, -- les deux sorts ont été jetés de côté : les deux sorciers vacillent
		Heavy = { freeze = 0.5, daze = 0.95 }, -- critique reçu, ou clash perdu
		Broken = { freeze = 0.45, daze = 1.4 }, -- ton critique vient d'être paré : grande ouverture
		Parried = { freeze = 0.3, daze = 0.85 }, -- ton sort vient d'être paré
		Disarmed = { freeze = 0.35, daze = 0.6 },
	},

	-- sorts à apprendre. Mêmes champs que M1, plus : mana, cooldown, anim, color, et leur effet propre
	Spells = {
		Disarm = { name = "Exarmo", text = "A red bolt that throws the wand out of your opponent's hand.", anim = "CastDisarm", cast = 0.3, len = 0.74, dmg = 4, speed = 92, radius = 0.85, size = 0.95, mana = 22, cooldown = 7, knock = 24, disarm = 3, color = Color3.fromRGB(226, 38, 44) }, -- disarm : secondes sans baguette
		-- s'il touche, garder la touche enfoncée fait durer le sort et vide la mana.
		-- hold : drain = mana par seconde, dmg toutes les « tick » secondes, time = durée maximum, range = distance maximum, short = durée si la touche est déjà relâchée
		Crucio = { name = "Crucio", text = "If the curse lands, hold the key: your victim cannot move while the pain lasts. It burns through your mana.", anim = "CastCrucio", cast = 0.3, len = 0.62, dmg = 4, speed = 120, radius = 0.75, size = 0.7, mana = 16, cooldown = 12, mad = 3, color = Color3.fromRGB(200, 14, 34),
			hold = { drain = 26, mad = 1, dmg = 2, tick = 0.3, time = 4, range = 55, short = 0.45 } },
		-- deux lames croisées, larges et courtes. La plaie saigne à chaque pas de la victime ; si elle ne bouge plus, elle se referme.
		-- casts = départ de chaque lame ; blade : largeur et angles ; bleed : dégâts par stud parcouru, par seconde sans bouger, maximum, durée, et temps immobile pour la refermer
		Sectum = { name = "Sectumsempra", text = "Two crossing blades. The wound reopens with every step the victim takes. Standing still lets it close.", anim = "CastSectum", cast = 0.235, casts = { 0.235, 0.42 }, len = 0.84, dmg = 7, speed = 118, radius = 0.5, size = 0.8, mana = 30, cooldown = 10, life = 0.55, mad = 2, color = Color3.fromRGB(206, 222, 232),
			blade = { width = 6, tilt = { 36, -36 } }, bleed = { step = 0.24, still = 0.6, max = 24, time = 7, close = 1.8 } },
		-- la baguette éclaire. Un appui l'allume, un autre l'éteint
		Lumos = { name = "Lumos", text = "Light at the tip of your wand. Press again to put it out.", anim = "CastLumos", cast = 0.24, len = 0.42, mana = 4, cooldown = 0.6, light = true, color = Color3.fromRGB(214, 232, 255) },
		-- garder la touche : un bouclier devant soi arrête tous les sorts. drain : mana par seconde ; tax : mana perdue par point de dégâts arrêté ; radius : taille ; time : durée maximum ; short : durée si la touche est déjà relâchée ; broken : délai quand il se brise
		Protego = { name = "Protego", text = "Hold the key: a shield stops every spell that comes from the front. A critical shatters it.", anim = "CastProtego", cast = 0.1, len = 0.4, mana = 12, cooldown = 5, color = Color3.fromRGB(150, 196, 255),
			shield = { drain = 14, tax = 1.1, radius = 4.3, time = 4, short = 0.4, broken = 11 } },
		-- les sorts qui tuent d'un coup. kill : ce que devient la victime (« Slain » : elle tombe morte ; « Dust » : elle s'efface en poussière ; « Cut » : elle est tranchée là où la lame passe).
		-- lents et chers : on les esquive, ou Protego les arrête et se brise. Impossible à parer. heavy : distance à laquelle ils touchent un corps
		Avada = { name = "Avada Kedavra", text = "One green flash, and it is over. It cannot be parried. Dodge it, or lose your shield to it.", anim = "CastAvada", cast = 0.75, len = 1.4, speed = 118, radius = 0.6, size = 1.7, mana = 70, cooldown = 45, heavy = 1.7, mad = 5, kill = "Slain", color = Color3.fromRGB(58, 255, 92) },
		Delere = { name = "Delere", text = "Wipes a body out of the world: flesh, clothes, bones. What is left blows away. It works on the dead too.", anim = "CastDelere", cast = 0.6, len = 1.3, speed = 96, radius = 0.6, size = 1.5, mana = 80, cooldown = 60, heavy = 1.7, mad = 5, kill = "Dust", color = Color3.fromRGB(214, 202, 176) },
		-- une seule lame, large et à plat. On saute par-dessus, on l'esquive, ou Protego l'arrête et se brise. blade.up / blade.down : jusqu'où un corps compte au-dessus et au-dessous de son milieu
		Secarer = { name = "Secarer", text = "One flat blade. It cuts a body in two exactly where it lands, living or dead. Jump over it, or pray your shield holds.", anim = "CastSecarer", cast = 0.5, len = 1.25, speed = 112, radius = 0.45, size = 1, mana = 75, cooldown = 50, life = 0.62, heavy = 0, mad = 5, kill = "Cut", color = Color3.fromRGB(196, 26, 34),
			blade = { width = 7, tilt = { 0 }, up = 2.1, down = 2.9 } },
	},
	-- mise à terre (d'après Kagura) : les dégâts normaux ne tuent jamais, seuls les sorts mortels (kill) le font
	Down = {
		time = 7, -- secondes au sol avant de se relever tout seul
		rise = 1.07, crawl = 4.2, -- durée du geste pour se lever ; vitesse en rampant
		reach = 7, lift = 1.7, liftAt = 1.25, -- B : distance pour relever quelqu'un, durée du geste, moment où l'autre est debout
		health = 0.35, helped = 0.6, -- part de vie rendue : tout seul, ou aidé
	},
	Corpse = 25, -- secondes avant qu'un mannequin ou un passant mort revienne
	-- critique (touche R) : un gros sort lent à partir, impossible à parer. On l'esquive, ou Protego l'arrête et se brise. punish : dégâts multipliés si la cible est déjà sonnée. quick : vitesse du geste juste après une parade réussie
	-- (il est ajouté aux sorts plus bas, sans prendre de case)
	Riposte = 1.2, -- secondes après une parade réussie pendant lesquelles R part presque tout de suite
	-- clash : deux sorts lancés en même temps se bloquent. Celui qui clique le plus vite pousse le sort de l'autre
	Clash = {
		step = 0.034, -- terrain gagné par clic (il en faut 0,5 de plus que l'autre)
		fastest = 15, -- clics comptés par seconde, au maximum : un logiciel de clic ne sert à rien
		time = 4.5, reach = 3.2, near = 6, far = 90, -- durée maximum ; à quelle distance deux sorts s'accrochent ; distance entre les deux sorciers
		together = 0.45, -- deux sorts commencés à moins de ça l'un de l'autre se bloquent, même de près
		fling = { after = 0.6, sweep = 0.17, slack = 0.7, grip = 0.15 }, -- tirer les fils avec la souris jusqu'à ce qu'ils cassent : pas avant « after » secondes ; part de la largeur de l'écran à parcourir ; vitesse à laquelle ils se détendent ; sensibilité de la caméra pendant ce temps, souris verrouillée
		power = 0.9, tie = 0.05, -- part des dégâts des deux sorts prise par le perdant ; écart sous lequel il y a égalité
	},
	-- les baguettes de la boutique : aucune différence de force, seulement l'allure
	Wands = {
		{ id = "StandardIssue", name = "Standard Issue", text = "Plain beech, turned by the hundred. Honest, and never late." },
		{ id = "ScholarAshwood", name = "Scholar's Ashwood", text = "Pale ash with a slim grip. It likes quiet rooms and careful hands." },
		{ id = "IronboundDuelist", name = "Ironbound Duelist", text = "Dark oak held by iron rings. Heavy for a wand, and proud of it." },
		{ id = "CrookedThorn", name = "Crooked Thorn", text = "Blackthorn, cut in winter. Nobody straightened it. Nobody could." },
	},
	Slots = { "Disarm", "Crucio", "Sectum", "Protego", "Lumos", "Avada", "Delere", "Secarer" }, -- les sorts connus, et l'ordre de départ : touches 1 à 4, puis Ctrl + 1 à 4. Le joueur choisit le sien dans le grimoire (module Barre)
	Parkour = {
		Accel = { up = 26, down = 34, ground = 20, air = 5, max = 38 }, -- prise de vitesse, ralentissement, puis perte d'élan au sol et en l'air
		DoubleTap = 0.3, -- temps maximum entre les deux W pour sprinter
		Slide = { push = 5, max = 34, min = 13, friction = 17, slope = 60, time = 1.15, cooldown = 0.6, turn = 42 }, -- Shift (ou C) en courant : on garde sa vitesse, le sol freine, une pente relance
		SlideJump = { push = 6, max = 38, up = 37 }, -- saut pendant une glissade : la vitesse de la glissade + push
		WallRun = { speed = 22, max = 32, time = 1.45, tilt = 5 }, -- il garde sa vitesse d'arrivée, qui descend vers speed
		WallJump = { away = 20, keep = 0.8, max = 32, up = 40, above = 56, aim = 30, sky = 26 }, -- keep : part de l'élan gardée ; above : propulsion vers le haut, face au mur ; aim : vitesse du saut dans la direction visée ; sky : hauteur gagnée en regardant vers le ciel
		Climb = { speed = 8, down = 7, side = 6, time = 6, rest = 0.35, leap = 1.1, grace = 0.28 }, -- Espace maintenu. time : force en secondes, elle revient au sol ; rest : part de force utilisée sans bouger ; leap : force d'une propulsion ; grace : temps pour relâcher et réappuyer sur Espace
		Mantle = 0.52, -- se hisser sur un rebord
		Vault = { min = 0.34, max = 0.44 }, -- secondes pour passer. -- passer un obstacle (tout seul en sprintant, sinon avec Espace)
		Dodge = { speed = 31, time = 0.42, steer = 430, cooldown = 1, safe = 0.3 }, -- steer = degrés par seconde : on peut courber l'esquive ; safe = secondes où les sorts passent à travers
		Roll = { window = 0.35, speed = 33, time = 0.72, steer = 130, cooldown = 1.7, safe = 0.4 }, -- Q deux fois : roulade, plus loin que l'esquive. window : temps maximum entre les deux Q ; safe : secondes où les sorts passent à travers
		Smoke = { speed = 62, fast = 88, turn = 3.4, cooldown = 0.8, keep = 0.75, land = 46 }, -- E : s'envoler en fumée. turn : plus c'est haut, plus il tourne serré
	},
	Walk = { base = 10, sprint = 27, attack = 9, parry = 8, stun = 4 },

	-- la baguette rangée dans son étui, contre la cuisse droite : place de la main et direction, dans le repère de la jambe droite
	Hip = CFrame.fromMatrix(Vector3.new(0.655, 0.6, -0.125), Vector3.new(1, 0, 0), Vector3.new(0, -0.9877, 0.1564)),
	-- le grimoire. Son repère : la charnière, x vers la tranche, z vers la couverture. Hip : dans le repère du torse ; Grip : dans la main gauche
	Book = {
		Hip = CFrame.new(-0.8, -0.62, 0.645) * CFrame.Angles(0, 0, math.rad(-9)),
		Grip = CFrame.new(0.5511, -1.2244, -0.4249, 0.8989, -0.2128, 0.383, -0.4257, -0.2182, 0.8781, -0.1033, -0.9524, -0.2867),
		female = -0.1, -- la taille est plus fine : il se rapproche du dos
		coat = { Corduroy = 0.21, Jean = 0.15 }, -- repoussé d'autant quand on porte ce manteau
		angle = 172, thick = 0.23, -- ouverture en degrés, épaisseur du livre
		open = 1, close = 0.87, -- secondes avant l'interface, puis pour le ranger
	},
	Map = { open = 2.28, close = 0.92 }, -- secondes avant l'écran de carte, puis pour la ranger
	DrawAt = 0.18, -- moment où la main l'attrape
	SheatheAt = 0.44, -- moment où elle est rangée
	DefaultWand = "StandardIssue",
	WandC0 = CFrame.new(0, -0.9, -0.13) * CFrame.Angles(-math.pi / 2, 0, 0),
}
-- mis de côté pour plus tard : tout le code est là, il suffit de remettre true (et le mannequin Dummy_Duelist rangé dans ServerStorage.Plus_tard)
C.Later = { Clash = true, Critical = true }
-- heavy : distance à laquelle le gros sort touche un corps (il ne se pare pas)
if C.Later.Critical then C.Spells.Critical = { name = "Critical", anim = "Critical", cast = 0.6, len = 1.15, dmg = 24, speed = 84, radius = 0.7, size = 3, mana = 20, cooldown = 9, knock = 66, stun = "Heavy", punish = 1.4, quick = 1.6, heavy = 2.8, color = Color3.fromRGB(176, 214, 255) } end
-- un sort s'utilise comme un M1 partout : Cfg.M1[1] ou Cfg.M1.Disarm
setmetatable(C.M1, { __index = C.Spells })
return C
