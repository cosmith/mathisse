import { useMemo, useState } from 'react';
import type { AppData } from '../store';
import { Avatar } from '../components/Avatar';
import { dayKey, durationLabel, GAME_MS, GAMES_PER_DAY, gamesToday, playedToday } from '../daily';
import { buildExport, logStats } from '../log';
import { isNative } from '../native';
import { backupFileName, makeBackup, parseBackup, restoreBackup, shareNative } from '../backup';

/** For grown-ups: today's play time, and an export of the progress to analyse. */
export function Parents({ data, onBack }: { data: AppData; onBack: () => void }) {
  const [msg, setMsg] = useState<string | null>(null);
  const stats = useMemo(logStats, []);
  const fileName = `mathisse-progression-${dayKey()}.json`;

  const json = () => JSON.stringify(buildExport(data), null, 1);

  const file = () => new File([json()], fileName, { type: 'application/json' });
  const canShare = useMemo(() => {
    try {
      return !!navigator.canShare?.({ files: [new File(['{}'], 'test.json', { type: 'application/json' })] });
    } catch {
      return false;
    }
  }, []);

  const share = async () => {
    try {
      if (isNative) {
        await shareNative(json(), fileName, 'Progression Mathisse');
        return;
      }
      await navigator.share({ files: [file()], title: 'Progression Mathisse' });
      setMsg('Fichier partagé.');
    } catch (e) {
      if ((e as Error).name !== 'AbortError') setMsg("Le partage n'a pas marché, essaie « Télécharger ».");
    }
  };

  const download = () => {
    const url = URL.createObjectURL(file());
    const a = document.createElement('a');
    a.href = url;
    a.download = fileName;
    document.body.appendChild(a);
    a.click();
    a.remove();
    window.setTimeout(() => URL.revokeObjectURL(url), 2000);
    setMsg(`Fichier « ${fileName} » téléchargé.`);
  };

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(json());
      setMsg('Copié ! Tu peux le coller dans un message.');
    } catch {
      setMsg('Impossible de copier ici, essaie « Télécharger ».');
    }
  };

  return (
    <div className="screen parents">
      <div className="topbar">
        <button className="link pill" onClick={onBack}>
          ← Retour
        </button>
      </div>
      <h1>👪 Espace parents</h1>

      <div className="card">
        <h2>Temps de jeu aujourd'hui</h2>
        <p className="hint left">
          Chaque enfant a {GAMES_PER_DAY} parties de {durationLabel(GAME_MS)} par jour (les pauses ne comptent pas). Ensuite, le jeu propose de revenir demain ; le chemin, la maison
          et la boutique restent ouverts.
        </p>
        <div className="today-list">
          {data.profiles.map((p) => {
            const ms = playedToday(p);
            const games = Math.min(GAMES_PER_DAY, gamesToday(p));
            return (
              <div key={p.id} className="today-row">
                <Avatar avatar={p.avatar} size={40} />
                <b>{p.name}</b>
                <div className="bar">
                  <div className="bar-known" style={{ width: `${(games / GAMES_PER_DAY) * 100}%` }} />
                </div>
                <small>
                  {games}/{GAMES_PER_DAY} · {Math.floor(ms / 60_000)}:{String(Math.floor((ms % 60_000) / 1000)).padStart(2, '0')}
                </small>
              </div>
            );
          })}
        </div>
      </div>

      <div className="card">
        <h2>Exporter la progression</h2>
        <p className="hint left">
          Un fichier avec l'état de chaque calcul pour chaque enfant, et le détail des parties : chaque bulle, le temps de réponse, les erreurs. De quoi régler la vitesse et la
          difficulté du jeu.
        </p>
        <p className="export-stats">
          {stats.sessions > 0
            ? `${stats.sessions} partie${stats.sessions > 1 ? 's' : ''} et ${stats.answers} réponses enregistrées depuis le ${new Date(stats.since!).toLocaleDateString('fr-FR')}.`
            : "Le détail des parties s'enregistre à partir de maintenant ; l'état des calculs est déjà dans le fichier."}
        </p>
        <div className="export-btns">
          {(canShare || isNative) && (
            <button className="btn" onClick={share}>
              📤 Partager
            </button>
          )}
          {!isNative && (
            <button className={`btn ${canShare ? 'ghost' : ''}`} onClick={download}>
              ⬇️ Télécharger
            </button>
          )}
          <button className="btn ghost" onClick={copy}>
            📋 Copier
          </button>
        </div>
        {msg && <p className="export-msg">{msg}</p>}
      </div>

      <Transfer canShare={canShare} />
    </div>
  );
}

/** Move everything (profiles, progress, coins, house...) to another device, e.g. into the Android app. */
function Transfer({ canShare }: { canShare: boolean }) {
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);
  const [paste, setPaste] = useState<string | null>(null);

  const save = async () => {
    const text = makeBackup();
    const name = backupFileName();
    try {
      if (isNative) {
        await shareNative(text, name, 'Sauvegarde Mathisse');
        return;
      }
      const file = new File([text], name, { type: 'application/json' });
      if (canShare) {
        await navigator.share({ files: [file], title: 'Sauvegarde Mathisse' });
        return;
      }
      const url = URL.createObjectURL(file);
      const a = document.createElement('a');
      a.href = url;
      a.download = name;
      document.body.appendChild(a);
      a.click();
      a.remove();
      window.setTimeout(() => URL.revokeObjectURL(url), 2000);
      setMsg({ ok: true, text: `Fichier « ${name} » téléchargé.` });
    } catch (e) {
      if ((e as Error).name !== 'AbortError') setMsg({ ok: false, text: "La sauvegarde n'a pas marché, essaie « Copier »." });
    }
  };

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(makeBackup());
      setMsg({ ok: true, text: 'Sauvegarde copiée. Colle-la dans « Coller une sauvegarde » sur l’autre appareil.' });
    } catch {
      setMsg({ ok: false, text: 'Impossible de copier ici.' });
    }
  };

  const restore = (text: string) => {
    const b = parseBackup(text);
    if (!b) {
      setMsg({ ok: false, text: "Ce n'est pas une sauvegarde Mathisse." });
      return;
    }
    const who = b.names.length ? b.names.join(', ') : 'aucun joueur';
    if (!window.confirm(`Remplacer tout ce qui est sur cet appareil par la sauvegarde (${who}) ?`)) return;
    restoreBackup(b.keys);
    window.location.reload();
  };

  const pickFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const f = e.target.files?.[0];
    e.target.value = '';
    if (f) void f.text().then(restore);
  };

  return (
    <div className="card">
      <h2>Changer d'appareil</h2>
      <p className="hint left">
        Pour passer du site à l'application Android (ou l'inverse) : « Sauvegarder » ici, puis « Restaurer » sur l'autre appareil. Tout suit : joueurs, progression, pièces,
        maison.
        {!isNative && (
          <>
            {' '}
            L'application Android :{' '}
            <a href="https://github.com/cosmith/mathisse/releases/latest/download/mathisse.apk">télécharger mathisse.apk</a>.
          </>
        )}
      </p>
      <div className="export-btns">
        <button className="btn" onClick={save}>
          💾 Sauvegarder
        </button>
        <label className="btn ghost">
          📂 Restaurer
          <input type="file" accept="application/json,.json,text/plain" hidden onChange={pickFile} />
        </label>
        <button className="btn ghost" onClick={copy}>
          📋 Copier
        </button>
        <button className="btn ghost" onClick={() => setPaste(paste === null ? '' : null)}>
          📥 Coller une sauvegarde
        </button>
      </div>
      {paste !== null && (
        <div className="paste-box">
          <textarea value={paste} onChange={(e) => setPaste(e.target.value)} placeholder="Colle la sauvegarde ici" rows={4} />
          <button className="btn" disabled={!paste.trim()} onClick={() => restore(paste)}>
            Restaurer
          </button>
        </div>
      )}
      {msg && <p className={`export-msg ${msg.ok ? '' : 'bad'}`}>{msg.text}</p>}
    </div>
  );
}
