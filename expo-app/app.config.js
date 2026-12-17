const ads = require('./ads.config');
module.exports = {
  expo: {
    name: 'Prizma',
    slug: 'prizma',
    version: '1.0.0',
    orientation: 'portrait',
    icon: './assets/icon.png',
    userInterfaceStyle: 'dark',
    backgroundColor: '#0b0830',
    splash: { image: './assets/splash-icon.png', resizeMode: 'contain', backgroundColor: '#0b0830' },
    ios: { supportsTablet: false, bundleIdentifier: 'com.prizma.game', buildNumber: '1', infoPlist: { UIRequiresFullScreen: true, ITSAppUsesNonExemptEncryption: false } },
    android: {
      package: 'com.prizma.game', versionCode: 1,
      adaptiveIcon: { foregroundImage: './assets/android-icon-foreground.png', backgroundImage: './assets/android-icon-background.png', backgroundColor: '#0b0830' },
    },
    plugins: [
      'expo-asset',
      ['react-native-google-mobile-ads', { androidAppId: ads.android.appId, iosAppId: ads.ios.appId, userTrackingUsageDescription: 'Sana uygun reklamlar gösterebilmek için kullanılır.' }],
    ],
  },
};
