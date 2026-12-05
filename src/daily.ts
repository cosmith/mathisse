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

/** Adults play as much as they like. */
export function gamesLeft(p: Profile): number {
  if (isAdult(p)) return Infinity;
  return Math.max(0, GAMES_PER_DAY - gamesToday(p));
}

export function canPlayToday(p: Profile): boolean {
  return gamesLeft(p) > 0;
}

/** Add play time and/or one game to today's count (starting afresh on a new day). */
export function addPlayed(daily: Profile['daily'], ms: number, game: boolean): Profile['daily'] {
  const day = dayKey();
  const same = daily && daily.day === day ? daily : null;
  return { day, ms: Math.round((same?.ms ?? 0) + ms), games: (same?.games ?? 0) + (game ? 1 : 0) };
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
