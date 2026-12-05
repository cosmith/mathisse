import { useState } from 'react';
import { OP_INFO, OPS, type Op } from '../facts';
import { ADULT_AGE, AGES, ageLabel, COLORS, type Profile } from '../store';
import { Avatar } from '../components/Avatar';

export function ProfilePicker({
  profiles,
  onPick,
  onEdit,
  onAdd,
  onParents,
}: {
  profiles: Profile[];
  onPick: (id: string) => void;
  onEdit: (id: string) => void;
  onAdd: () => void;
  onParents: () => void;
}) {
  return (
    <div className="screen picker">
      <h1 className="logo">
        Math<span>isse</span>
      </h1>
      <p className="subtitle">Qui joue aujourd'hui ?</p>
      <div className="profile-grid">
        {profiles.map((p) => (
          <div key={p.id} className="profile-card" onClick={() => onPick(p.id)}>
            <Avatar avatar={p.avatar} size={130} wide />
            <div className="profile-name">{p.name}</div>
            <button
              className="gear"
              aria-label={`Réglages de ${p.name}`}
              onClick={(e) => {
                e.stopPropagation();
                onEdit(p.id);
              }}
            >
              ⚙️
            </button>
          </div>
        ))}
        <div className="profile-card add" onClick={onAdd}>
          <div className="plus">+</div>
          <div className="profile-name">Quelqu'un d'autre</div>
        </div>
      </div>
      <button className="link parents-link" onClick={onParents}>
        👪 Espace parents
      </button>
    </div>
  );
}

export function EditProfile({
  profile,
  onSave,
  onDelete,
  onCancel,
}: {
  profile: Profile | null;
  onSave: (name: string, color: string, ops: Record<Op, boolean>, age: number) => void;
  onDelete?: () => void;
  onCancel: () => void;
}) {
  const [name, setName] = useState(profile?.name ?? '');
  const [color, setColor] = useState(profile?.avatar.color ?? COLORS[Math.floor(Math.random() * COLORS.length)]);
  const [ops, setOps] = useState<Record<Op, boolean>>(profile?.ops ?? { add: true, mul: false, div: false });
  const [age, setAge] = useState<number | null>(profile?.age ?? null);
  const [confirmDelete, setConfirmDelete] = useState(false);
  const valid = name.trim().length > 0 && OPS.some((o) => ops[o]) && age !== null;

  return (
    <div className="screen">
      <div className="card form">
        <h2>{profile ? `Réglages de ${profile.name}` : 'Nouveau joueur'}</h2>
        <div className="center">
          <Avatar avatar={{ head: null, face: null, ...profile?.avatar, color }} size={140} wide />
        </div>
        <label>
          Prénom
          <input value={name} maxLength={16} onChange={(e) => setName(e.target.value)} placeholder="Prénom" autoFocus={!profile} />
        </label>
        <div className="label">Âge</div>
        <AgePicker
          value={age}
          onChange={(a) => {
            setAge(a);
            // Adult mode: every operation on by default.
            if (a === ADULT_AGE && age !== ADULT_AGE) setOps({ add: true, mul: true, div: true });
          }}
        />
        {age === ADULT_AGE && <p className="hint">Mode adulte : plus rapide, plus de calculs à la fois, toutes les tables ouvertes dès le début, sans limite de parties.</p>}
        <div className="label">Couleur</div>
        <div className="colors">
          {COLORS.map((c) => (
            <button key={c} className={`swatch ${c === color ? 'on' : ''}`} style={{ background: c }} onClick={() => setColor(c)} aria-label={c} />
          ))}
        </div>
        <div className="label">Ce qu'on apprend</div>
        <div className="ops">
          {OPS.map((o) => (
            <button key={o} className={`op-toggle ${ops[o] ? 'on' : ''}`} onClick={() => setOps({ ...ops, [o]: !ops[o] })}>
              <span className="op-symbol">{OP_INFO[o].symbol}</span>
              {OP_INFO[o].label}
              {OP_INFO[o].hard && <small> (plus dur)</small>}
            </button>
          ))}
        </div>
        <div className="row">
          <button className="btn ghost" onClick={onCancel}>
            Annuler
          </button>
          <button className="btn" disabled={!valid} onClick={() => age !== null && onSave(name.trim(), color, ops, age)}>
            Enregistrer
          </button>
        </div>
        {onDelete &&
          (confirmDelete ? (
            <div className="danger-zone">
              <p>Supprimer {profile?.name} et toute sa progression ? On ne pourra pas revenir en arrière.</p>
              <div className="row">
                <button className="btn ghost" onClick={() => setConfirmDelete(false)}>
                  Non
                </button>
                <button className="btn danger" onClick={onDelete}>
                  Oui, supprimer
                </button>
              </div>
            </div>
          ) : (
            <button className="link danger-link" onClick={() => setConfirmDelete(true)}>
              Supprimer ce joueur
            </button>
          ))}
      </div>
    </div>
  );
}

export function AgePicker({ value, onChange }: { value: number | null; onChange: (a: number) => void }) {
  return (
    <div className="ages">
      {AGES.map((a) => (
        <button key={a} className={`age ${value === a ? 'on' : ''}`} onClick={() => onChange(a)}>
          {ageLabel(a)}
        </button>
      ))}
    </div>
  );
}

export function AskAge({ profile, onSave, onBack }: { profile: Profile; onSave: (age: number) => void; onBack: () => void }) {
  return (
    <div className="screen">
      <div className="card center ask-age">
        <Avatar avatar={profile.avatar} size={140} wide className="bounce-soft" />
        <h2>Quel âge as-tu, {profile.name} ?</h2>
        <p className="hint">Le jeu va plus ou moins vite selon l'âge, puis s'adapte à ta façon de jouer.</p>
        <AgePicker value={null} onChange={onSave} />
        <button className="link" onClick={onBack}>
          ← Retour
        </button>
      </div>
    </div>
  );
}
