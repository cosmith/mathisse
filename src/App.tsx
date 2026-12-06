import { lazy, Suspense, useCallback, useEffect, useState } from 'react';
import { setBackHandler } from './native';
import type { Op } from './facts';
import { loadData, newProfile, saveData, type AppData, type Profile } from './store';
import { setMuted } from './sound';
import { ProfilePicker, EditProfile, AskAge } from './screens/Profiles';
import { Home } from './screens/Home';
import { BubbleGame, type Delta } from './screens/BubbleGame';
import { PathMap } from './screens/Path';
import { Shop } from './screens/Shop';
import { House } from './screens/House';
import { Parents } from './screens/Parents';
import { addExtra, addPlayed, setUnfinished } from './daily';

// three.js is big: load it only once a player is picked.
const Stage = lazy(() => import('./three/Stage'));

type Screen =
  | { name: 'profiles' }
  | { name: 'edit'; id: string | null }
  | { name: 'home' }
  | { name: 'game'; ops: Op[]; round: number }
  | { name: 'path' }
  | { name: 'shop' }
  | { name: 'house' }
  | { name: 'parents' };

export default function App() {
  const [data, setData] = useState<AppData>(loadData);
  const [currentId, setCurrentId] = useState<string | null>(null);
  const [screen, setScreen] = useState<Screen>({ name: 'profiles' });
  // On the home screen, the 3D world only shows once the child is choosing where to play.
  const [choosing, setChoosing] = useState(false);

  useEffect(() => saveData(data), [data]);
  useEffect(() => setMuted(data.muted), [data.muted]);

  const profile = data.profiles.find((p) => p.id === currentId) ?? null;

  // Android back gesture: one screen back, never out of the app, and nothing at all during a
  // game (children swipe by accident; the game has its own button to stop).
  useEffect(() => {
    setBackHandler(() => {
      switch (screen.name) {
        case 'game':
        case 'profiles':
          return;
        case 'home':
          if (choosing) setChoosing(false);
          else setScreen({ name: 'profiles' });
          return;
        case 'path':
        case 'shop':
        case 'house':
          setScreen(profile ? { name: 'home' } : { name: 'profiles' });
          return;
        default:
          setScreen({ name: 'profiles' });
      }
    });
  }, [screen, choosing, profile]);

  const update = useCallback(
    (fn: (p: Profile) => Profile) => {
      setData((d) => ({ ...d, profiles: d.profiles.map((p) => (p.id === currentId ? fn(p) : p)) }));
    },
    [currentId],
  );

  const apply = useCallback(
    (delta: Delta) =>
      update((p) => ({
        ...p,
        cards: delta.cardId && delta.card ? { ...p.cards, [delta.cardId]: delta.card } : p.cards,
        coins: p.coins + (delta.coins ?? 0),
        bricks: p.bricks + (delta.bricks ?? 0),
        totalCorrect: p.totalCorrect + (delta.correct ?? 0),
        skill: delta.skill ?? p.skill,
        daily: dailyAfter(p.daily, delta),
      })),
    [update],
  );

  const muteBtn = screen.name !== 'game' && (
    <button className="mute" onClick={() => setData((d) => ({ ...d, muted: !d.muted }))} aria-label="Son">
      {data.muted ? '🔇' : '🔊'}
    </button>
  );

  let body: React.ReactNode = null;

  if (screen.name === 'edit') {
    const existing = data.profiles.find((p) => p.id === screen.id) ?? null;
    body = (
      <EditProfile
        profile={existing}
        onCancel={() => setScreen({ name: 'profiles' })}
        onSave={(name, color, ops, age) => {
          setData((d) => {
            if (existing) {
              return {
                ...d,
                profiles: d.profiles.map((p) => (p.id === existing.id ? { ...p, name, ops, age, avatar: { ...p.avatar, color } } : p)),
              };
            }
            const np = newProfile(name, color, age);
            np.ops = ops;
            return { ...d, profiles: [...d.profiles, np] };
          });
          setScreen({ name: 'profiles' });
        }}
        onDelete={
          existing
            ? () => {
                setData((d) => ({ ...d, profiles: d.profiles.filter((p) => p.id !== existing.id) }));
                setScreen({ name: 'profiles' });
              }
            : undefined
        }
      />
    );
  } else if (screen.name === 'parents') {
    body = (
      <Parents
        data={data}
        onBack={() => setScreen({ name: 'profiles' })}
        onExtraGame={(id) => setData((d) => ({ ...d, profiles: d.profiles.map((p) => (p.id === id ? { ...p, daily: addExtra(p.daily) } : p)) }))}
      />
    );
  } else if (screen.name === 'profiles' || !profile) {
    body = (
      <ProfilePicker
        profiles={data.profiles}
        onPick={(id) => {
          setCurrentId(id);
          setScreen({ name: 'home' });
        }}
        onEdit={(id) => setScreen({ name: 'edit', id })}
        onAdd={() => setScreen({ name: 'edit', id: null })}
        onParents={() => setScreen({ name: 'parents' })}
      />
    );
  } else if (profile.age === undefined) {
    body = <AskAge profile={profile} onSave={(age) => update((p) => ({ ...p, age }))} onBack={() => setScreen({ name: 'profiles' })} />;
  } else if (screen.name === 'home') {
    body = (
      <Home
        profile={profile}
        theme={data.theme}
        onTheme={(theme) => setData((d) => ({ ...d, theme }))}
        choosing={choosing}
        setChoosing={setChoosing}
        onPlay={(ops) => {
          setChoosing(false);
          setScreen({ name: 'game', ops, round: Date.now() });
        }}
        onPath={() => setScreen({ name: 'path' })}
        onShop={() => setScreen({ name: 'shop' })}
        onHouse={() => setScreen({ name: 'house' })}
        onSwitch={() => {
          setChoosing(false);
          setScreen({ name: 'profiles' });
        }}
        onDismissBonus={() => update((p) => ({ ...p, starBonus: undefined }))}
      />
    );
  } else if (screen.name === 'game') {
    body = (
      <BubbleGame
        key={screen.round}
        profile={profile}
        ops={screen.ops}
        theme={data.theme}
        apply={apply}
        onExit={() => setScreen({ name: 'home' })}
        onReplay={() => setScreen({ ...screen, round: Date.now() })}
      />
    );
  } else if (screen.name === 'path') {
    body = <PathMap profile={profile} onBack={() => setScreen({ name: 'home' })} />;
  } else if (screen.name === 'shop') {
    body = <Shop profile={profile} update={update} onBack={() => setScreen({ name: 'home' })} />;
  } else if (screen.name === 'house') {
    body = <House profile={profile} update={update} onBack={() => setScreen({ name: 'home' })} />;
  }

  const showStage = !!profile && profile.age !== undefined && (screen.name === 'game' || (screen.name === 'home' && choosing));

  return (
    <div className={`app ${showStage ? 'with-stage' : ''}`}>
      {showStage && (
        <Suspense fallback={<div className={`stage-loading theme-${data.theme}`} />}>
          <Stage theme={data.theme} mode={screen.name === 'game' ? 'game' : 'home'} />
        </Suspense>
      )}
      {body}
      {muteBtn}
    </div>
  );
}

/** Today's record after a game event: time played, a game started, time left in this game. */
function dailyAfter(daily: Profile['daily'], delta: Delta): Profile['daily'] {
  let d = daily;
  if (delta.playedMs || delta.gameStarted) d = addPlayed(d, delta.playedMs ?? 0, !!delta.gameStarted);
  if (delta.unfinishedMs !== undefined) d = setUnfinished(d, delta.unfinishedMs);
  return d;
}
