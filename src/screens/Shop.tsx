import { useState } from 'react';
import { ITEMS, type ShopItem } from '../items';
import { COLORS, type Profile } from '../store';
import { Avatar } from '../components/Avatar';
import { Currency } from './Home';
import * as sfx from '../sound';

export function Shop({ profile, update, onBack }: { profile: Profile; update: (fn: (p: Profile) => Profile) => void; onBack: () => void }) {
  const [msg, setMsg] = useState<string | null>(null);

  const act = (it: ShopItem) => {
    const owned = profile.owned.includes(it.id);
    if (owned) {
      update((p) => ({ ...p, avatar: { ...p.avatar, [it.slot]: p.avatar[it.slot] === it.id ? null : it.id } }));
      sfx.tap();
      return;
    }
    const have = it.currency === 'coins' ? profile.coins : profile.stars;
    if (have < it.price) {
      setMsg(`Il te manque ${it.price - have} ${it.currency === 'coins' ? '🪙' : '⭐'} pour ${it.name.toLowerCase()}.`);
      sfx.wrong();
      return;
    }
    update((p) => ({
      ...p,
      [it.currency]: p[it.currency] - it.price,
      owned: [...p.owned, it.id],
      avatar: { ...p.avatar, [it.slot]: it.id },
    }));
    setMsg(`Tu as acheté : ${it.name} !`);
    sfx.star();
  };

  return (
    <div className="screen shop">
      <div className="topbar">
        <button className="link" onClick={onBack}>
          ← Retour
        </button>
        <Currency p={profile} />
      </div>
      <h1>🎩 Boutique</h1>
      <div className="center">
        <Avatar avatar={profile.avatar} size={130} className="bounce-soft" />
      </div>
      {msg && <p className="center msg">{msg}</p>}
      <div className="label">Couleur (gratuit)</div>
      <div className="colors">
        {COLORS.map((c) => (
          <button
            key={c}
            className={`swatch ${c === profile.avatar.color ? 'on' : ''}`}
            style={{ background: c }}
            aria-label={c}
            onClick={() => update((p) => ({ ...p, avatar: { ...p.avatar, color: c } }))}
          />
        ))}
      </div>
      <div className="label">Accessoires</div>
      <div className="shop-grid">
        {ITEMS.map((it) => {
          const owned = profile.owned.includes(it.id);
          const worn = profile.avatar[it.slot] === it.id;
          const preview = { ...profile.avatar, head: it.slot === 'head' ? it.id : null, face: it.slot === 'face' ? it.id : null };
          return (
            <button key={it.id} className={`shop-item ${worn ? 'worn' : ''}`} onClick={() => act(it)}>
              <Avatar avatar={preview} size={64} />
              <div className="shop-name">{it.name}</div>
              <div className="shop-price">
                {owned ? (worn ? 'Porté ✓' : 'Mettre') : `${it.price} ${it.currency === 'coins' ? '🪙' : '⭐'}`}
              </div>
            </button>
          );
        })}
      </div>
    </div>
  );
}
