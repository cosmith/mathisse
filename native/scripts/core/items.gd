class_name Items
## Shop items and house stages. The ids and prices of the web version are kept; items marked
## "new" exist only in the app (the web version simply shows nothing for them).

const SLOTS := [
	{"id": "head", "label": "Chapeaux", "icon": "featured_seasonal_and_gifts"},
	{"id": "face", "label": "Visage", "icon": "face"},
	{"id": "hand", "label": "Main", "icon": "swords"},
	{"id": "back", "label": "Dos", "icon": "flutter_dash"},
	{"id": "pet", "label": "Compagnons", "icon": "pets"},
]

const ITEMS := [
	{"id": "flower", "slot": "head", "name": "Fleur", "price": 30},
	{"id": "catears", "slot": "head", "name": "Oreilles de chat", "price": 90, "new": true},
	{"id": "bunnyears", "slot": "head", "name": "Oreilles de lapin", "price": 140, "new": true},
	{"id": "flowercrown", "slot": "head", "name": "Couronne de fleurs", "price": 220, "new": true},
	{"id": "chef", "slot": "head", "name": "Toque de chef", "price": 320, "new": true},
	{"id": "cowboy", "slot": "head", "name": "Chapeau de cowboy", "price": 500, "new": true},
	{"id": "propeller", "slot": "head", "name": "Casquette à hélice", "price": 950, "new": true},
	{"id": "halo", "slot": "head", "name": "Auréole", "price": 2500, "new": true},
	{"id": "bow", "slot": "head", "name": "Nœud", "price": 45},
	{"id": "cap", "slot": "head", "name": "Casquette", "price": 60},
	{"id": "party", "slot": "head", "name": "Chapeau de fête", "price": 80},
	{"id": "beanie", "slot": "head", "name": "Bonnet", "price": 120},
	{"id": "headphones", "slot": "head", "name": "Casque audio", "price": 180},
	{"id": "hat", "slot": "head", "name": "Haut-de-forme", "price": 250},
	{"id": "pirate", "slot": "head", "name": "Chapeau de pirate", "price": 400},
	{"id": "viking", "slot": "head", "name": "Casque de viking", "price": 600},
	{"id": "wizard", "slot": "head", "name": "Chapeau de magicien", "price": 800},
	{"id": "knight", "slot": "head", "name": "Heaume de chevalier", "price": 1200},
	{"id": "unicorn", "slot": "head", "name": "Corne de licorne", "price": 1500},
	{"id": "astronaut", "slot": "head", "name": "Casque d'astronaute", "price": 2000},
	{"id": "crown", "slot": "head", "name": "Couronne", "price": 3000},
	{"id": "diamond", "slot": "head", "name": "Couronne de diamants", "price": 6000},
	{"id": "clown", "slot": "face", "name": "Nez de clown", "price": 25},
	{"id": "glasses", "slot": "face", "name": "Lunettes", "price": 50},
	{"id": "starglasses", "slot": "face", "name": "Lunettes étoiles", "price": 160, "new": true},
	{"id": "monocle", "slot": "face", "name": "Monocle", "price": 380, "new": true},
	{"id": "mustache", "slot": "face", "name": "Moustache", "price": 70},
	{"id": "sunglasses", "slot": "face", "name": "Lunettes de soleil", "price": 120},
	{"id": "hearts", "slot": "face", "name": "Lunettes cœurs", "price": 200},
	{"id": "eyepatch", "slot": "face", "name": "Cache-œil de pirate", "price": 300},
	{"id": "beard", "slot": "face", "name": "Barbe de magicien", "price": 450},
	{"id": "mask", "slot": "face", "name": "Masque de héros", "price": 700},
	{"id": "diving", "slot": "face", "name": "Masque de plongée", "price": 900},
	{"id": "visor", "slot": "face", "name": "Visière laser", "price": 1600},
	{"id": "lollipop", "slot": "hand", "name": "Sucette", "price": 35},
	{"id": "balloon", "slot": "hand", "name": "Ballon", "price": 60},
	{"id": "flowers", "slot": "hand", "name": "Bouquet de fleurs", "price": 120, "new": true},
	{"id": "teddy", "slot": "hand", "name": "Doudou ourson", "price": 220, "new": true},
	{"id": "umbrella", "slot": "hand", "name": "Parapluie", "price": 400, "new": true},
	{"id": "book", "slot": "hand", "name": "Livre de sorts", "price": 1000, "new": true},
	{"id": "icecream", "slot": "hand", "name": "Glace", "price": 90},
	{"id": "woodsword", "slot": "hand", "name": "Épée en bois", "price": 150},
	{"id": "fishing", "slot": "hand", "name": "Canne à pêche", "price": 280},
	{"id": "shield", "slot": "hand", "name": "Bouclier", "price": 450},
	{"id": "wand", "slot": "hand", "name": "Baguette magique", "price": 650},
	{"id": "guitar", "slot": "hand", "name": "Guitare", "price": 900},
	{"id": "trident", "slot": "hand", "name": "Trident", "price": 1200},
	{"id": "sword", "slot": "hand", "name": "Épée de chevalier", "price": 1500},
	{"id": "laser", "slot": "hand", "name": "Épée laser", "price": 2500},
	{"id": "firesword", "slot": "hand", "name": "Épée de feu", "price": 4000},
	{"id": "crystal", "slot": "hand", "name": "Épée de cristal", "price": 7000},
	{"id": "backpack", "slot": "back", "name": "Sac à dos", "price": 100},
	{"id": "bee", "slot": "back", "name": "Ailes d'abeille", "price": 180, "new": true},
	{"id": "turtle", "slot": "back", "name": "Carapace de tortue", "price": 260, "new": true},
	{"id": "fairy", "slot": "back", "name": "Ailes de fée", "price": 900, "new": true},
	{"id": "cape", "slot": "back", "name": "Cape de héros", "price": 350},
	{"id": "butterfly", "slot": "back", "name": "Ailes de papillon", "price": 700},
	{"id": "angel", "slot": "back", "name": "Ailes d'ange", "price": 1400},
	{"id": "jetpack", "slot": "back", "name": "Jetpack", "price": 2200},
	{"id": "dragonwings", "slot": "back", "name": "Ailes de dragon", "price": 3500},
	{"id": "phoenix", "slot": "back", "name": "Ailes de feu", "price": 5000},
	{"id": "chick", "slot": "pet", "name": "Poussin", "price": 200},
	{"id": "bunny", "slot": "pet", "name": "Lapin", "price": 450},
	{"id": "fish", "slot": "pet", "name": "Poisson rouge", "price": 350, "new": true},
	{"id": "cat", "slot": "pet", "name": "Chat", "price": 600},
	{"id": "penguin", "slot": "pet", "name": "Pingouin", "price": 800, "new": true},
	{"id": "fox", "slot": "pet", "name": "Renard", "price": 900, "new": true},
	{"id": "panda", "slot": "pet", "name": "Panda", "price": 1400, "new": true},
	{"id": "dog", "slot": "pet", "name": "Chien", "price": 600},
	{"id": "owl", "slot": "pet", "name": "Hibou", "price": 1000},
	{"id": "robot", "slot": "pet", "name": "Robot", "price": 1800},
	{"id": "unicornpet", "slot": "pet", "name": "Licorne", "price": 3500},
	{"id": "dragon", "slot": "pet", "name": "Bébé dragon", "price": 6000},
]

const RARITY_LABEL := {"commun": "Commun", "rare": "Rare", "epique": "Épique", "legendaire": "Légendaire"}
const RARITY_COLOR := {"commun": Color("#8fd3ff"), "rare": Color("#5be37d"), "epique": Color("#c77dff"), "legendaire": Color("#ffc233")}

## The island's chapters: the house first, then three more islands joined by bridges. A
## chapter's first stage brings its island. Prices make the whole thing (1350 bricks) take
## about four months at two games a day; once everything is built, games give coins only.
const CHAPTERS := [
	{"name": "Ma maison", "done": "Ta maison est finie !"},
	{"name": "La ferme", "done": "Ta ferme est finie !"},
	{"name": "Le château", "done": "Ton château est fini !"},
	{"name": "La base de l'espace", "done": "Tout est construit !"},
]

const HOUSE_STAGES := [
	{"name": "Les fondations", "cost": 5, "ch": 0},
	{"name": "Les murs", "cost": 10, "ch": 0},
	{"name": "La porte", "cost": 8, "ch": 0},
	{"name": "Les fenêtres", "cost": 10, "ch": 0},
	{"name": "Le toit", "cost": 15, "ch": 0},
	{"name": "La cheminée", "cost": 10, "ch": 0},
	{"name": "Le jardin fleuri", "cost": 12, "ch": 0},
	{"name": "Un grand arbre", "cost": 12, "ch": 0},
	{"name": "La barrière", "cost": 15, "ch": 0},
	{"name": "Le drapeau", "cost": 8, "ch": 0},
	{"name": "Un chat", "cost": 20, "ch": 0},
	{"name": "Un arc-en-ciel", "cost": 25, "ch": 0},
	{"name": "L'île de la ferme", "cost": 25, "ch": 1},
	{"name": "Le potager", "cost": 30, "ch": 1},
	{"name": "La mare aux canards", "cost": 30, "ch": 1},
	{"name": "La grange", "cost": 45, "ch": 1},
	{"name": "Les poules", "cost": 35, "ch": 1},
	{"name": "La balançoire", "cost": 35, "ch": 1},
	{"name": "Le moulin", "cost": 50, "ch": 1},
	{"name": "Le tracteur", "cost": 50, "ch": 1},
	{"name": "L'île du château", "cost": 35, "ch": 2},
	{"name": "Les remparts", "cost": 50, "ch": 2},
	{"name": "Les tours", "cost": 60, "ch": 2},
	{"name": "Le donjon", "cost": 65, "ch": 2},
	{"name": "La grande porte", "cost": 45, "ch": 2},
	{"name": "Les bannières", "cost": 40, "ch": 2},
	{"name": "Le coffre au trésor", "cost": 50, "ch": 2},
	{"name": "Le dragon", "cost": 75, "ch": 2},
	{"name": "L'île de l'espace", "cost": 50, "ch": 3},
	{"name": "Le télescope", "cost": 60, "ch": 3},
	{"name": "Le robot", "cost": 70, "ch": 3},
	{"name": "Les planètes", "cost": 80, "ch": 3},
	{"name": "La tour de lancement", "cost": 90, "ch": 3},
	{"name": "La fusée", "cost": 130, "ch": 3},
]


## True once every stage of every island is built: from then on, games give no more bricks.
static func all_built(p: Dictionary) -> bool:
	return int(p.get("house", 0)) >= HOUSE_STAGES.size()


## Index of the first stage of a chapter, and its number of stages.
static func chapter_start(ch: int) -> int:
	for i in HOUSE_STAGES.size():
		if HOUSE_STAGES[i].ch == ch:
			return i
	return HOUSE_STAGES.size()


static func chapter_size(ch: int) -> int:
	return HOUSE_STAGES.filter(func(s): return s.ch == ch).size()


static func rarity(price: int) -> String:
	if price < 100:
		return "commun"
	if price < 500:
		return "rare"
	if price < 2000:
		return "epique"
	return "legendaire"


static func by_id(id) -> Dictionary:
	if id == null:
		return {}
	for it in ITEMS:
		if it.id == id:
			return it
	return {}


static func of_slot(slot: String) -> Array:
	var out := ITEMS.filter(func(i): return i.slot == slot)
	out.sort_custom(func(a, b): return a.price < b.price)
	return out
