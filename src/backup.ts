import { dayKey } from './daily';
import { isNative } from './native';

/*
 * Full save of everything the app keeps on this device (profiles, progress, play log), to
 * move it to another device: from the web version to the Android app, or the other way.
 */

const PREFIX = 'mathisse:';
const KIND = 'mathisse-sauvegarde';

interface Backup {
  kind: typeof KIND;
  v: 1;
  at: string;
  keys: Record<string, string>;
}

export function backupFileName() {
  return `mathisse-sauvegarde-${dayKey()}.json`;
}

export function makeBackup(): string {
  const keys: Record<string, string> = {};
  for (let i = 0; i < localStorage.length; i++) {
    const k = localStorage.key(i);
    if (k && k.startsWith(PREFIX) && !k.startsWith(`${PREFIX}backup:`)) keys[k] = localStorage.getItem(k) ?? '';
  }
  const b: Backup = { kind: KIND, v: 1, at: new Date().toISOString(), keys };
  return JSON.stringify(b);
}

/** Reads a save; returns null if the text is not one. */
export function parseBackup(text: string): { names: string[]; keys: Record<string, string> } | null {
  try {
    const b = JSON.parse(text.trim()) as Backup;
    if (!b || b.kind !== KIND || typeof b.keys !== 'object' || !b.keys['mathisse:v1']) return null;
    const main = JSON.parse(b.keys['mathisse:v1']) as { profiles?: { name?: string }[] };
    const names = (main.profiles ?? []).map((p) => p.name ?? '?');
    const keys: Record<string, string> = {};
    for (const [k, v] of Object.entries(b.keys)) if (k.startsWith(PREFIX) && typeof v === 'string') keys[k] = v;
    return { names, keys };
  } catch {
    return null;
  }
}

/** Replaces everything on this device with the save (the current data is kept aside first). */
export function restoreBackup(keys: Record<string, string>) {
  const old = makeBackup();
  const drop: string[] = [];
  for (let i = 0; i < localStorage.length; i++) {
    const k = localStorage.key(i);
    if (k && k.startsWith(PREFIX) && !k.startsWith(`${PREFIX}backup:`)) drop.push(k);
  }
  drop.forEach((k) => localStorage.removeItem(k));
  for (const [k, v] of Object.entries(keys)) {
    if (!k.startsWith(`${PREFIX}backup:`)) localStorage.setItem(k, v);
  }
  try {
    localStorage.setItem(`${PREFIX}backup:before-import`, old);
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
