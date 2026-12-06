import { isAdult, type Profile } from './store';

/**
 * Each child plays a few short games a day. A game lasts GAME_MS of active play
 * (pauses do not count); it is counted as soon as its first bubble appears, so
 * leaving and starting again does not give extra games.
 */
export const GAMES_PER_DAY = 2;
export const GAME_MS = 90_000;

export function dayKey(d = new Date()) {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

const todays = (p: Profile) => (p.daily && p.daily.day === dayKey() ? p.daily : null);

/** Active play time today, in ms (for the parents' page and the export). */
export function playedToday(p: Profile): number {
  return todays(p)?.ms ?? 0;
}

export function gamesToday(p: Profile): number {
  return todays(p)?.games ?? 0;
}

/** Games allowed today: the usual ones plus the ones a parent added. */
export function gamesAllowed(p: Profile): number {
  return GAMES_PER_DAY + (todays(p)?.extra ?? 0);
}

/** Adults play as much as they like. */
export function gamesLeft(p: Profile): number {
  if (isAdult(p)) return Infinity;
  return Math.max(0, gamesAllowed(p) - gamesToday(p));
}

/**
 * Active time left in a game the child left midway today (0 if none). That game was already
 * counted, so it can be finished even when no game is left.
 */
export function unfinishedMs(p: Profile): number {
  return todays(p)?.left ?? 0;
}

export function canPlayToday(p: Profile): boolean {
  return gamesLeft(p) > 0 || unfinishedMs(p) > 0;
}

type Daily = NonNullable<Profile['daily']>;
const today = (daily: Profile['daily']): Daily => (daily && daily.day === dayKey() ? daily : { day: dayKey(), ms: 0, games: 0 });

/** Add play time and/or one game to today's count (starting afresh on a new day). */
export function addPlayed(daily: Profile['daily'], ms: number, game: boolean): Daily {
  const d = today(daily);
  return { ...d, ms: Math.round(d.ms + ms), games: (d.games ?? 0) + (game ? 1 : 0) };
}

/** One more game for today (parents' area). */
export function addExtra(daily: Profile['daily']): Daily {
  const d = today(daily);
  return { ...d, extra: (d.extra ?? 0) + 1 };
}

/** Remember how much of the current game is left (0: nothing to resume). */
export function setUnfinished(daily: Profile['daily'], leftMs: number): Daily {
  const { left: _old, ...d } = today(daily);
  return leftMs > 0 ? { ...d, left: Math.round(leftMs) } : d;
}

/** "45 s" or "1:05", for time left in a game. */
export function shortTime(ms: number) {
  const total = Math.ceil(ms / 1000);
  return total < 60 ? `${total} s` : `${Math.floor(total / 60)}:${String(total % 60).padStart(2, '0')}`;
}

export function gamesLabel(n: number) {
  if (n === Infinity) return 'autant de parties que tu veux';
  return n === 1 ? '1 partie' : `${n} parties`;
}

/** A game's length in words, e.g. "1 minute 30" or "30 secondes". */
export function durationLabel(ms: number) {
  const total = Math.round(ms / 1000);
  const min = Math.floor(total / 60);
  const sec = total % 60;
  if (min === 0) return `${sec} secondes`;
  const m = min === 1 ? '1 minute' : `${min} minutes`;
  return sec ? `${m} ${sec}` : m;
}
