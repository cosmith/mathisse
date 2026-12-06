import { useEffect, useMemo, useState } from 'react';
import { isAdult, type AppData } from '../store';
import { Avatar } from '../components/Avatar';
import { dayKey, durationLabel, GAME_MS, GAMES_PER_DAY, gamesAllowed, gamesToday, playedToday } from '../daily';
import { buildExport, logStats } from '../log';
import { isNative } from '../native';
import { backupFileName, makeBackup, parseBackup, restoreBackup, shareNative } from '../backup';

/** For grown-ups: today's play time, and an export of the progress to analyse. */
export function Parents({ data, onBack, onExtraGame }: { data: AppData; onBack: () => void; onExtraGame: (id: string) => void }) {
  const [msg, setMsg] = useState<string | null>(null);
  const [extraMsg, setExtraMsg] = useState<string | null>(null);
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
          et la boutique restent ouverts. « +1 » ajoute une partie pour aujourd'hui. Une partie quittée en cours reprend avec le temps qui restait.
        </p>
        <div className="today-list">
          {data.profiles.map((p) => {
            const ms = playedToday(p);
            const allowed = gamesAllowed(p);
            const games = Math.min(allowed, gamesToday(p));
            const clock = `${Math.floor(ms / 60_000)}:${String(Math.floor((ms % 60_000) / 1000)).padStart(2, '0')}`;
            if (isAdult(p))
              return (
                <div key={p.id} className="today-row">
                  <Avatar avatar={p.avatar} size={40} />
                  <b>{p.name}</b>
                  <small style={{ flex: 1, width: 'auto', textAlign: 'left', opacity: 0.6 }}>sans limite</small>
                  <small>{clock}</small>
                </div>
              );
            return (
              <div key={p.id} className="today-row">
                <Avatar avatar={p.avatar} size={40} />
                <b>{p.name}</b>
                <div className="bar">
                  <div className="bar-known" style={{ width: `${(games / allowed) * 100}%` }} />
                </div>
                <small>
                  {games}/{allowed} · {clock}
                </small>
                <button
                  className="btn small"
                  aria-label={`Une partie de plus pour ${p.name} aujourd'hui`}
                  onClick={() => {
                    onExtraGame(p.id);
                    setExtraMsg(`Une partie de plus pour ${p.name} aujourd'hui.`);
                  }}
                >
                  +1
                </button>
              </div>
            );
          })}
        </div>
        {extraMsg && <p className="hint left">{extraMsg}</p>}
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
  // Prepared ahead (compression is async), so that share / download / copy run straight
  // from the tap: browsers refuse them a moment later.
  const [file, setFile] = useState<{ text: string; url: string } | null>(null);
  const [code, setCode] = useState<string | null>(null);
  const name = backupFileName();

  useEffect(() => {
    let url = '';
    let live = true;
    void makeBackup(true).then((text) => {
      if (!live) return;
      url = URL.createObjectURL(new Blob([text], { type: 'text/plain' }));
      setFile({ text, url });
    });
    void makeBackup(false).then((c) => live && setCode(c));
    return () => {
      live = false;
      if (url) URL.revokeObjectURL(url);
    };
  }, []);

  const shareFile = async () => {
    if (!file) return;
    try {
      if (isNative) await shareNative(file.text, name, 'Sauvegarde Mathisse');
      else await navigator.share({ files: [new File([file.text], name, { type: 'text/plain' })], title: 'Sauvegarde Mathisse' });
    } catch (e) {
      if ((e as Error).name !== 'AbortError') setMsg({ ok: false, text: "Le partage n'a pas marché, essaie « Copier le code »." });
    }
  };

  const copy = async () => {
    if (!code) return;
    try {
      await navigator.clipboard.writeText(code);
      setMsg({ ok: true, text: `Code copié (${code.length} caractères). Sur l'autre appareil : « Coller un code ».` });
    } catch {
      setPaste(code);
      setMsg({ ok: false, text: 'Copie automatique impossible : sélectionne le code ci-dessous et copie-le.' });
    }
  };

  const restore = async (text: string) => {
    const b = await parseBackup(text);
    if (!b) {
      setMsg({ ok: false, text: "Ce n'est pas une sauvegarde Mathisse (ou le code est incomplet)." });
      return;
    }
    const who = b.names.length ? b.names.join(', ') : 'aucun joueur';
    if (!window.confirm(`Remplacer les joueurs de cet appareil par ceux de la sauvegarde (${who}) ?`)) return;
    restoreBackup(b);
    window.location.reload();
  };

  const pickFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const f = e.target.files?.[0];
    e.target.value = '';
    if (f) void f.text().then(restore);
  };

  const pasteFromClipboard = async () => {
    try {
      const t = await navigator.clipboard.readText();
      if (t.trim()) {
        setPaste(t);
        await restore(t);
        return;
      }
    } catch {
      /* not allowed here: paste by hand */
    }
    setPaste('');
  };

  return (
    <div className="card">
      <h2>Changer d'appareil</h2>
      <p className="hint left">
        Pour passer du site à l'application Android (ou l'inverse). Le plus simple : « Copier le code » ici, puis « Coller un code » sur l'autre appareil. Tout suit : joueurs,
        progression, pièces, maison.
      </p>
      <div className="export-btns">
        <button className="btn" onClick={copy} disabled={!code}>
          📋 Copier le code
        </button>
        <button className="btn ghost" onClick={pasteFromClipboard}>
          📥 Coller un code
        </button>
      </div>
      {paste !== null && (
        <div className="paste-box">
          <textarea value={paste} onChange={(e) => setPaste(e.target.value)} placeholder="Colle le code ici" rows={4} />
          <button className="btn" disabled={!paste.trim()} onClick={() => void restore(paste)}>
            Restaurer
          </button>
        </div>
      )}
      <p className="hint left">Ou avec un fichier (il contient aussi le détail des parties) :</p>
      <div className="export-btns">
        {isNative || canShare ? (
          <button className="btn ghost" onClick={shareFile} disabled={!file}>
            💾 Sauvegarder
          </button>
        ) : (
          <a
            className={`btn ghost ${file ? '' : 'disabled'}`}
            href={file?.url}
            download={name}
            onClick={() => setMsg({ ok: true, text: `Fichier « ${name} » enregistré dans les téléchargements.` })}
          >
            💾 Sauvegarder
          </a>
        )}
        <label className="btn ghost">
          📂 Restaurer
          <input type="file" accept=".txt,.json,text/plain,application/json" hidden onChange={pickFile} />
        </label>
      </div>
      {msg && <p className={`export-msg ${msg.ok ? '' : 'bad'}`}>{msg.text}</p>}
    </div>
  );
}
