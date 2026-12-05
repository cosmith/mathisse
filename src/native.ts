import { Capacitor } from '@capacitor/core';
import { App as CapApp } from '@capacitor/app';

/** True inside the Android app (Capacitor), false in a browser. */
export const isNative = Capacitor.isNativePlatform();

/*
 * The Android "back" gesture used to leave the app (or the page) in the middle of a game.
 * Now it never leaves: it calls the handler set by the app, which goes back one screen,
 * or does nothing during a game.
 *
 * - In the Android app, Capacitor hands us the back button / gesture and nothing else happens.
 * - In a browser, an extra history entry sits on top of the page: going back lands on the
 *   entry below, we notice (popstate) and put one back. Browsers skip entries added without a
 *   tap, so a fresh one is added on the next tap as well.
 */
let handler: () => void = () => {};

export function setBackHandler(fn: () => void) {
  handler = fn;
}

let installed = false;

export function installBackGuard() {
  if (installed) return;
  installed = true;

  if (isNative) {
    void CapApp.addListener('backButton', () => handler());
    return;
  }

  let armed = false;
  const arm = () => {
    if (armed) return;
    armed = true;
    history.pushState({ mathisseGuard: Date.now() }, '');
  };
  window.addEventListener('pointerdown', arm, true);
  window.addEventListener('keydown', arm, true);
  window.addEventListener('popstate', () => {
    armed = false;
    history.pushState({ mathisseGuard: Date.now() }, '');
    handler();
  });
}
