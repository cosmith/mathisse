import type { CapacitorConfig } from '@capacitor/cli';

// Android app: the built site (dist/) packed into an APK. See android/ and .github/workflows/android.yml.
const config: CapacitorConfig = {
  appId: 'com.cosmith.mathisse',
  appName: 'Mathisse',
  webDir: 'dist',
  android: { backgroundColor: '#5ec8f2' },
};

export default config;
