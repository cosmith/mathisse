import { useMemo, useState } from 'react';
import { itemById, ITEMS, rarity, RARITY_LABEL, SLOTS, type ShopItem, type Slot } from '../items';
import { COLORS, type Avatar as AvatarT, type Profile } from '../store';
import { Avatar, ItemArt } from '../components/Avatar';
import * as sfx from '../sound';

type Tab = Slot | 'color';

export function Shop({ profile, update, onBack }: { profile: Profile; update: (fn: (p: Profile) => Profile) => void; onBack: () => void }) {
  const [tab, setTab] = useState<Tab>('head');
  const [selected, setSelected] = useState<string | null>(null);
  const [cheer, setCheer] = useState(0);
  const sel = itemById(selected);

  const items = useMemo(() => (tab === 'color' ? [] : ITEMS.filter((i) => i.slot === tab).sort((a, b) => a.price - b.price)), [tab]);
  const owned = (it: ShopItem) => profile.owned.includes(it.id);
  const worn = (it: ShopItem) => profile.avatar[it.slot] === it.id;

  // Trying on: the big avatar shows the selected item before buying it.
  const preview: AvatarT = sel ? { ...profile.avatar, [sel.slot]: sel.id } : profile.avatar;

  const wear = (it: ShopItem, on: boolean) => update((p) => ({ ...p, avatar: { ...p.avatar, [it.slot]: on ? it.id : null } }));

  const buy = (it: ShopItem) => {
    if (owned(it) || profile.coins < it.price) return;
    update((p) => ({ ...p, coins: p.coins - it.price, owned: [...p.owned, it.id], avatar: { ...p.avatar, [it.slot]: it.id } }));
    sfx.fanfare();
    setCheer((c) => c + 1);
  };

  const pick = (it: ShopItem) => {
    sfx.tap();
    setSelected(selected === it.id ? null : it.id);
  };

  let action: React.ReactNode = <p className="shop-tip">Touche un objet pour l'essayer 👆</p>;
  if (sel) {
    const missing = sel.price - profile.coins;
    action = (
      <div className="shop-action">
        <div className="shop-action-info">
          <b>{sel.name}</b>
          <span className={`rar r-${rarity(sel.price)}`}>{RARITY_LABEL[rarity(sel.price)]}</span>
        </div>
        {owned(sel) ? (
          worn(sel) ? (
            <button className="btn ghost" onClick={() => wear(sel, false)}>
              Enlever
            </button>
          ) : (
            <button className="btn" onClick={() => wear(sel, true)}>
              Mettre
            </button>
          )
        ) : missing <= 0 ? (
          <button className="btn buy" onClick={() => buy(sel)}>
            Acheter · {sel.price} 🪙
          </button>
        ) : (
          <div className="shop-missing">
            <span>Il te manque {missing} 🪙</span>
            <div className="bar">
              <div className="bar-mastered" style={{ width: `${(profile.coins / sel.price) * 100}%` }} />
            </div>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="screen shop">
      <div className="topbar">
        <button className="link pill" onClick={onBack}>
          ← Retour
        </button>
        <span className="pill coins-pill">🪙 {profile.coins}</span>
      </div>

      <div className={`shop-stage ${sel && !owned(sel) ? 'trying' : ''}`}>
        <div className="shop-spot" />
        <div key={cheer} className={cheer ? 'shop-cheer' : ''}>
          <Avatar avatar={preview} size={250} wide className="bounce-soft" />
        </div>
        {sel && !owned(sel) && <span className="shop-trying">Essayage</span>}
      </div>

      <div className="shop-tabs" role="tablist">
        {SLOTS.map((s) => (
          <button
            key={s.id}
            role="tab"
            aria-selected={tab === s.id}
            className={tab === s.id ? 'on' : ''}
            onClick={() => {
              sfx.tap();
              setTab(s.id);
              setSelected(null);
            }}
          >
            <span>{s.icon}</span>
            {s.label}
          </button>
        ))}
        <button
          role="tab"
          aria-selected={tab === 'color'}
          className={tab === 'color' ? 'on' : ''}
          onClick={() => {
            sfx.tap();
            setTab('color');
            setSelected(null);
          }}
        >
          <span>🎨</span>Couleur
        </button>
      </div>

      {tab === 'color' ? (
        <div className="card">
          <div className="label">Ta couleur (gratuit)</div>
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
        </div>
      ) : (
        <div className="shop-grid">
          {items.map((it) => {
            const r = rarity(it.price);
            const has = owned(it);
            const on = worn(it);
            const afford = profile.coins >= it.price;
            return (
              <button key={it.id} className={`sitem r-${r} ${selected === it.id ? 'sel' : ''} ${has ? 'owned' : ''}`} onClick={() => pick(it)}>
                {on && <span className="sitem-worn">Porté</span>}
                <span className="sitem-art">
                  <ItemArt slot={it.slot} id={it.id} color={profile.avatar.color} size={78} />
                </span>
                <span className="sitem-name">{it.name}</span>
                {has ? (
                  <span className="sitem-price mine">✓ À toi</span>
                ) : (
                  <span className={`sitem-price ${afford ? 'ok' : ''}`}>{it.price} 🪙</span>
                )}
              </button>
            );
          })}
        </div>
      )}

      <div className="shop-bar">{action}</div>
    </div>
  );
}
