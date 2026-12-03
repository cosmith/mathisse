import { useMemo, useState } from 'react';
import type { AppData } from '../store';
import { Avatar } from '../components/Avatar';
import { dayKey, durationLabel, GAME_MS, GAMES_PER_DAY, gamesToday, playedToday } from '../daily';
import { buildExport, logStats } from '../log';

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
          {canShare && (
            <button className="btn" onClick={share}>
              📤 Partager
            </button>
          )}
          <button className={`btn ${canShare ? 'ghost' : ''}`} onClick={download}>
            ⬇️ Télécharger
          </button>
          <button className="btn ghost" onClick={copy}>
            📋 Copier
          </button>
        </div>
        {msg && <p className="export-msg">{msg}</p>}
      </div>
    </div>
  );
}
