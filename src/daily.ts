import type { Profile } from './store';

/** Play time allowed per child and per day. Only active game time counts (not pauses). */
export const DAILY_LIMIT_MS = 5 * 60_000;

/** Below this, a new game would be over almost at once: the day is done. */
const MIN_GAME_MS = 15_000;

export function dayKey(d = new Date()) {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

export function playedToday(p: Profile): number {
  return p.daily && p.daily.day === dayKey() ? p.daily.ms : 0;
}

export function remainingToday(p: Profile): number {
  return Math.max(0, DAILY_LIMIT_MS - playedToday(p));
}

export function canPlayToday(p: Profile): boolean {
  return remainingToday(p) >= MIN_GAME_MS;
}

export function addPlayed(daily: Profile['daily'], ms: number): Profile['daily'] {
  const day = dayKey();
  return { day, ms: Math.round((daily && daily.day === day ? daily.ms : 0) + ms) };
}

export function minutesLabel(ms: number) {
  const m = Math.ceil(ms / 60_000);
  return ms < 60_000 ? "moins d'une minute" : `${m} min`;
}
