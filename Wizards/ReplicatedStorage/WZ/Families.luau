-- Noms et familles. Tout se règle ici : ajouter une famille = une ligne.
-- weight : plus c'est grand, plus elle sort souvent. bonus : health, mana, regen, power, parry (voir LABEL)
local F = {
	Rolls = 5, -- relances gratuites par joueur, pour tous ses personnages
	Slots = 3,
	Rarity = {
		Common = { order = 1, color = Color3.fromRGB(176, 170, 158) },
		Uncommon = { order = 2, color = Color3.fromRGB(126, 158, 128) },
		Rare = { order = 3, color = Color3.fromRGB(112, 146, 184) },
		Legendary = { order = 4, color = Color3.fromRGB(206, 164, 84) },
	},
	Families = {
		Ashby = { rarity = "Common", weight = 9 },
		Fletcher = { rarity = "Common", weight = 9 },
		Marlow = { rarity = "Common", weight = 9 },
		Pike = { rarity = "Common", weight = 9 },
		Holloway = { rarity = "Common", weight = 9 },
		Thatcher = { rarity = "Common", weight = 9 },
		Crane = { rarity = "Common", weight = 9 },
		Hargreave = { rarity = "Uncommon", weight = 6, bonus = { health = 8 } },
		Vance = { rarity = "Uncommon", weight = 6, bonus = { mana = 8 } },
		Pembrook = { rarity = "Uncommon", weight = 6, bonus = { regen = 0.08 } },
		Blackthorn = { rarity = "Uncommon", weight = 6, bonus = { power = 0.04 } },
		Ravenscroft = { rarity = "Rare", weight = 3.5, bonus = { mana = 12, regen = 0.1 } },
		Grimshaw = { rarity = "Rare", weight = 3.5, bonus = { health = 12, power = 0.05 } },
		Riddle = { rarity = "Legendary", weight = 1, bonus = { power = 0.12, mana = 15 } },
		Dumbledore = { rarity = "Legendary", weight = 1, bonus = { mana = 30, regen = 0.2 } },
		Potter = { rarity = "Legendary", weight = 1, bonus = { health = 20, parry = 0.06 } },
	},
	Names = {
		Male = {
			"Albert", "Alfred", "Alistair", "Ambrose", "Angus", "Archibald", "Arthur", "Aubrey", "Barnaby", "Bartholomew", "Basil", "Benedict",
			"Bernard", "Bertram", "Callum", "Caspian", "Clement", "Conrad", "Cormac", "Cuthbert", "Cyril", "Desmond", "Digby", "Dorian",
			"Duncan", "Edgar", "Edmund", "Edwin", "Elias", "Ellis", "Emrys", "Ernest", "Eustace", "Everett", "Ewan", "Felix",
			"Fergus", "Finnian", "Frederick", "Gareth", "George", "Gideon", "Gilbert", "Godfrey", "Graham", "Hamish", "Harold", "Harvey",
			"Hector", "Henry", "Horace", "Hugo", "Humphrey", "Ignatius", "Isaac", "Ivor", "Jasper", "Jonas", "Jonathan", "Julian",
			"Kenneth", "Lachlan", "Lambert", "Lawrence", "Leopold", "Lionel", "Lloyd", "Lucian", "Magnus", "Malcolm", "Marcus", "Matthias",
			"Maxwell", "Mortimer", "Nathaniel", "Neville", "Nigel", "Norman", "Oliver", "Oscar", "Oswald", "Owen", "Percival", "Philip",
			"Quentin", "Ralph", "Reginald", "Rhys", "Roderick", "Rowan", "Rufus", "Rupert", "Samuel", "Sebastian", "Silas", "Simon",
			"Solomon", "Stanley", "Sylvester", "Theodore", "Thomas", "Tobias", "Tristan", "Ulric", "Victor", "Vincent", "Walter", "Warren",
			"Wilfred", "Winston",
		},
		Female = {
			"Ada", "Adelaide", "Agatha", "Agnes", "Alice", "Amelia", "Anastasia", "Annabel", "Araminta", "Astrid", "Audrey", "Aurora",
			"Beatrice", "Bernadette", "Blythe", "Bridget", "Bronwen", "Camilla", "Caroline", "Catherine", "Cecily", "Celeste", "Charlotte", "Clara",
			"Clementine", "Constance", "Cora", "Cordelia", "Daphne", "Deirdre", "Delphine", "Dinah", "Dorothea", "Edith", "Eileen", "Eleanor",
			"Elowen", "Elspeth", "Emmeline", "Enid", "Esme", "Estelle", "Eugenia", "Evangeline", "Evelyn", "Felicity", "Fiona", "Flora",
			"Florence", "Frances", "Freya", "Genevieve", "Gertrude", "Gladys", "Greta", "Gwendolyn", "Harriet", "Hazel", "Heather", "Helena",
			"Henrietta", "Hester", "Imogen", "Ingrid", "Iris", "Isadora", "Isobel", "Ivy", "Josephine", "Judith", "Juliet", "Lavinia",
			"Lenore", "Lillian", "Lorna", "Louisa", "Lucinda", "Lydia", "Mabel", "Maeve", "Margaret", "Marigold", "Matilda", "Maude",
			"Mildred", "Millicent", "Miriam", "Morgana", "Muriel", "Nora", "Octavia", "Odette", "Olive", "Ophelia", "Pearl", "Penelope",
			"Philippa", "Phoebe", "Primrose", "Prudence", "Rosalind", "Rosemary", "Rowena", "Ruth", "Sabrina", "Saoirse", "Selene", "Sibyl",
			"Sylvia", "Tabitha", "Thea", "Theodora", "Ursula", "Verity", "Violet", "Vivian", "Wilhelmina", "Winifred", "Zelda",
		},
	},

}
local LABEL = {
	{ "health", function(v) return "+" .. v .. " health" end },
	{ "mana", function(v) return "+" .. v .. " mana" end },
	{ "regen", function(v) return "+" .. math.round(v * 100) .. "% mana regeneration" end },
	{ "power", function(v) return "+" .. math.round(v * 100) .. "% spell damage" end },
	{ "parry", function(v) return "+" .. string.format("%.2f", v) .. " s to parry" end },
}
function F.describe(family) -- liste des bonus, en texte
	local out, f = {}, F.Families[family]
	for _, l in LABEL do
		local v = f and f.bonus and f.bonus[l[1]]
		if v then table.insert(out, l[2](v)) end
	end
	return out
end
-- "Male", "Female" ou nil
function F.sex(first)
	return if table.find(F.Names.Male, first) then "Male" elseif table.find(F.Names.Female, first) then "Female" else nil
end
function F.bonus(family) return F.Families[family] and F.Families[family].bonus or {} end
function F.roll(rng)
	local total, names = 0, {}
	for n, f in F.Families do
		total += f.weight
		table.insert(names, n)
	end
	table.sort(names)
	local x = rng:NextNumber() * total
	for _, n in names do
		x -= F.Families[n].weight
		if x <= 0 then return n end
	end
	return names[1]
end
return F
