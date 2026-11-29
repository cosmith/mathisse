export interface ShopItem {
  id: string;
  slot: 'head' | 'face';
  name: string;
  price: number;
  currency: 'coins' | 'stars';
}

export const ITEMS: ShopItem[] = [
  { id: 'cap', slot: 'head', name: 'Casquette', price: 15, currency: 'coins' },
  { id: 'flower', slot: 'head', name: 'Fleur', price: 20, currency: 'coins' },
  { id: 'glasses', slot: 'face', name: 'Lunettes', price: 25, currency: 'coins' },
  { id: 'mustache', slot: 'face', name: 'Moustache', price: 30, currency: 'coins' },
  { id: 'sunglasses', slot: 'face', name: 'Lunettes de soleil', price: 40, currency: 'coins' },
  { id: 'hat', slot: 'head', name: 'Chapeau', price: 50, currency: 'coins' },
  { id: 'headphones', slot: 'head', name: 'Casque audio', price: 70, currency: 'coins' },
  { id: 'wizard', slot: 'head', name: 'Chapeau de magicien', price: 8, currency: 'stars' },
  { id: 'crown', slot: 'head', name: 'Couronne', price: 15, currency: 'stars' },
];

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
