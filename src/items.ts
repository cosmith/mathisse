export type Slot = 'head' | 'face' | 'hand' | 'back' | 'pet';

export interface ShopItem {
  id: string;
  slot: Slot;
  name: string;
  /** In coins (one coin per right answer). */
  price: number;
}

export const SLOTS: { id: Slot; label: string; icon: string }[] = [
  { id: 'head', label: 'Chapeaux', icon: '🎩' },
  { id: 'face', label: 'Visage', icon: '😎' },
  { id: 'hand', label: 'Dans la main', icon: '⚔️' },
  { id: 'back', label: 'Dans le dos', icon: '🦋' },
  { id: 'pet', label: 'Compagnons', icon: '🐾' },
];

/*
 * About 1 coin per right answer, so 40 to 80 coins on a 5-minute day.
 * Cheap things take a day, the big swords and the dragon take months.
 */
export const ITEMS: ShopItem[] = [
  // Chapeaux
  { id: 'flower', slot: 'head', name: 'Fleur', price: 30 },
  { id: 'bow', slot: 'head', name: 'Nœud', price: 45 },
  { id: 'cap', slot: 'head', name: 'Casquette', price: 60 },
  { id: 'party', slot: 'head', name: 'Chapeau de fête', price: 80 },
  { id: 'beanie', slot: 'head', name: 'Bonnet', price: 120 },
  { id: 'headphones', slot: 'head', name: 'Casque audio', price: 180 },
  { id: 'hat', slot: 'head', name: 'Haut-de-forme', price: 250 },
  { id: 'pirate', slot: 'head', name: 'Chapeau de pirate', price: 400 },
  { id: 'viking', slot: 'head', name: 'Casque de viking', price: 600 },
  { id: 'wizard', slot: 'head', name: 'Chapeau de magicien', price: 800 },
  { id: 'knight', slot: 'head', name: 'Heaume de chevalier', price: 1200 },
  { id: 'unicorn', slot: 'head', name: 'Corne de licorne', price: 1500 },
  { id: 'astronaut', slot: 'head', name: "Casque d'astronaute", price: 2000 },
  { id: 'crown', slot: 'head', name: 'Couronne', price: 3000 },
  { id: 'diamond', slot: 'head', name: 'Couronne de diamants', price: 6000 },
  // Visage
  { id: 'clown', slot: 'face', name: 'Nez de clown', price: 25 },
  { id: 'glasses', slot: 'face', name: 'Lunettes', price: 50 },
  { id: 'mustache', slot: 'face', name: 'Moustache', price: 70 },
  { id: 'sunglasses', slot: 'face', name: 'Lunettes de soleil', price: 120 },
  { id: 'hearts', slot: 'face', name: 'Lunettes cœurs', price: 200 },
  { id: 'eyepatch', slot: 'face', name: 'Cache-œil de pirate', price: 300 },
  { id: 'beard', slot: 'face', name: 'Barbe de magicien', price: 450 },
  { id: 'mask', slot: 'face', name: 'Masque de héros', price: 700 },
  { id: 'diving', slot: 'face', name: 'Masque de plongée', price: 900 },
  { id: 'visor', slot: 'face', name: 'Visière laser', price: 1600 },
  // Dans la main
  { id: 'lollipop', slot: 'hand', name: 'Sucette', price: 35 },
  { id: 'balloon', slot: 'hand', name: 'Ballon', price: 60 },
  { id: 'icecream', slot: 'hand', name: 'Glace', price: 90 },
  { id: 'woodsword', slot: 'hand', name: 'Épée en bois', price: 150 },
  { id: 'fishing', slot: 'hand', name: 'Canne à pêche', price: 280 },
  { id: 'shield', slot: 'hand', name: 'Bouclier', price: 450 },
  { id: 'wand', slot: 'hand', name: 'Baguette magique', price: 650 },
  { id: 'guitar', slot: 'hand', name: 'Guitare', price: 900 },
  { id: 'trident', slot: 'hand', name: 'Trident', price: 1200 },
  { id: 'sword', slot: 'hand', name: 'Épée de chevalier', price: 1500 },
  { id: 'laser', slot: 'hand', name: 'Épée laser', price: 2500 },
  { id: 'firesword', slot: 'hand', name: 'Épée de feu', price: 4000 },
  { id: 'crystal', slot: 'hand', name: 'Épée de cristal', price: 7000 },
  // Dans le dos
  { id: 'backpack', slot: 'back', name: 'Sac à dos', price: 100 },
  { id: 'cape', slot: 'back', name: 'Cape de héros', price: 350 },
  { id: 'butterfly', slot: 'back', name: 'Ailes de papillon', price: 700 },
  { id: 'angel', slot: 'back', name: "Ailes d'ange", price: 1400 },
  { id: 'jetpack', slot: 'back', name: 'Jetpack', price: 2200 },
  { id: 'dragonwings', slot: 'back', name: 'Ailes de dragon', price: 3500 },
  { id: 'phoenix', slot: 'back', name: 'Ailes de feu', price: 5000 },
  // Compagnons
  { id: 'chick', slot: 'pet', name: 'Poussin', price: 200 },
  { id: 'bunny', slot: 'pet', name: 'Lapin', price: 450 },
  { id: 'cat', slot: 'pet', name: 'Chat', price: 600 },
  { id: 'dog', slot: 'pet', name: 'Chien', price: 600 },
  { id: 'owl', slot: 'pet', name: 'Hibou', price: 1000 },
  { id: 'robot', slot: 'pet', name: 'Robot', price: 1800 },
  { id: 'unicornpet', slot: 'pet', name: 'Licorne', price: 3500 },
  { id: 'dragon', slot: 'pet', name: 'Bébé dragon', price: 6000 },
];

export type Rarity = 'commun' | 'rare' | 'epique' | 'legendaire';

export function rarity(price: number): Rarity {
  if (price < 100) return 'commun';
  if (price < 500) return 'rare';
  if (price < 2000) return 'epique';
  return 'legendaire';
}

export const RARITY_LABEL: Record<Rarity, string> = { commun: 'Commun', rare: 'Rare', epique: 'Épique', legendaire: 'Légendaire' };

export const itemById = (id: string | null | undefined) => (id ? ITEMS.find((i) => i.id === id) : undefined);

export const HOUSE_STAGES = [
  { name: 'Les fondations', cost: 5 },
  { name: 'Les murs', cost: 10 },
  { name: 'La porte', cost: 8 },
  { name: 'Les fenêtres', cost: 10 },
  { name: 'Le toit', cost: 15 },
  { name: 'La cheminée', cost: 10 },
  { name: 'Le jardin fleuri', cost: 12 },
  { name: 'Un grand arbre', cost: 12 },
  { name: 'La barrière', cost: 15 },
  { name: 'Le drapeau', cost: 8 },
  { name: 'Un chat', cost: 20 },
  { name: 'Un arc-en-ciel', cost: 25 },
];
