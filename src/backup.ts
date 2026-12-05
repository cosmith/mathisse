import { dayKey } from './daily';
import { isNative } from './native';

/*
 * Save of what the app keeps on this device (profiles, progress, and optionally the play
 * log), to move it to another device: from the web version to the Android app, or back.
 *
 * Format: "MATHISSE1:" + base64 of the gzipped JSON. The play log is by far the biggest part
 * (every answer of every game), so the short code used for copy/paste leaves it out: it is
 * only used to analyse games, the progress itself is in the profiles.
 */

const PREFIX = 'mathisse:';
const LOG = 'mathisse:log:';
const BACKUPS = 'mathisse:backup:';
const KIND = 'mathisse-sauvegarde';
const TAG = 'MATHISSE1:';

interface Backup {
  kind: typeof KIND;
  v: 1;
  at: string;
  /** the play log is included */
  full?: boolean;
  keys: Record<string, string>;
}

export function backupFileName() {
  return `mathisse-sauvegarde-${dayKey()}.txt`;
}

function collect(withLog: boolean): Backup {
  const keys: Record<string, string> = {};
  for (let i = 0; i < localStorage.length; i++) {
    const k = localStorage.key(i);
    if (!k || !k.startsWith(PREFIX) || k.startsWith(BACKUPS)) continue;
    if (!withLog && k.startsWith(LOG)) continue;
    keys[k] = localStorage.getItem(k) ?? '';
  }
  return { kind: KIND, v: 1, at: new Date().toISOString(), full: withLog, keys };
}

async function gzip(text: string): Promise<Uint8Array> {
  const stream = new Blob([text]).stream().pipeThrough(new CompressionStream('gzip'));
  return new Uint8Array(await new Response(stream).arrayBuffer());
}

async function gunzip(bytes: Uint8Array): Promise<string> {
  const stream = new Blob([bytes as BlobPart]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream).text();
}

function toBase64(bytes: Uint8Array): string {
  let s = '';
  for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return btoa(s);
}

function fromBase64(b64: string): Uint8Array {
  const s = atob(b64);
  const out = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) out[i] = s.charCodeAt(i);
  return out;
}

/** Compressed save as text. withLog: also the play log (bigger). */
export async function makeBackup(withLog: boolean): Promise<string> {
  return TAG + toBase64(await gzip(JSON.stringify(collect(withLog))));
}

export interface ParsedBackup {
  names: string[];
  full: boolean;
  keys: Record<string, string>;
}

/** Reads a save (compressed code, or the older plain JSON); null if the text is not one. */
export async function parseBackup(text: string): Promise<ParsedBackup | null> {
  try {
    const t = text.replace(/\s+/g, '');
    const json = t.startsWith(TAG) ? await gunzip(fromBase64(t.slice(TAG.length))) : text.trim();
    const b = JSON.parse(json) as Backup;
    if (!b || b.kind !== KIND || typeof b.keys !== 'object' || !b.keys['mathisse:v1']) return null;
    const main = JSON.parse(b.keys['mathisse:v1']) as { profiles?: { name?: string }[] };
    const names = (main.profiles ?? []).map((p) => p.name ?? '?');
    const keys: Record<string, string> = {};
    for (const [k, v] of Object.entries(b.keys)) if (k.startsWith(PREFIX) && !k.startsWith(BACKUPS) && typeof v === 'string') keys[k] = v;
    const full = b.full ?? Object.keys(keys).some((k) => k.startsWith(LOG));
    return { names, full, keys };
  } catch {
    return null;
  }
}

/**
 * Replaces the data on this device with the save. The current data is kept aside first.
 * A save without the play log leaves this device's log alone.
 */
export function restoreBackup(b: ParsedBackup) {
  const old = JSON.stringify(collect(false));
  const drop: string[] = [];
  for (let i = 0; i < localStorage.length; i++) {
    const k = localStorage.key(i);
    if (!k || !k.startsWith(PREFIX) || k.startsWith(BACKUPS)) continue;
    if (!b.full && k.startsWith(LOG)) continue;
    drop.push(k);
  }
  drop.forEach((k) => localStorage.removeItem(k));
  for (const [k, v] of Object.entries(b.keys)) localStorage.setItem(k, v);
  try {
    localStorage.setItem(`${BACKUPS}before-import`, old);
  } catch {
    /* no room: the import itself matters more */
  }
}

/** Android app: write the file and open the share sheet (Drive, Files, mail...). */
export async function shareNative(text: string, fileName: string, title: string) {
  if (!isNative) throw new Error('not native');
  const { Filesystem, Directory, Encoding } = await import('@capacitor/filesystem');
  const { Share } = await import('@capacitor/share');
  const { uri } = await Filesystem.writeFile({ path: fileName, data: text, directory: Directory.Cache, encoding: Encoding.UTF8 });
  await Share.share({ title, files: [uri] });
}
