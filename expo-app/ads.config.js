// ============ REKLAM AYARLARI — AKSAM BURAYI DOLDUR ============
// 1) AdMob'da (HayalAI ile ayni hesap) Prizma icin YENI uygulama ekle (Android ve iOS ayri). HayalAI'nin kimliklerini kullanma.
// 2) Asagiya App ID ve reklam birimi ID'lerini yaz (Odullu + Gecis).
// 3) useTestAds:false yap, yayinla.bat ile build al (yerel.bat / eas-ios.bat bu dosyadan app.json'u kendisi gunceller)
// Test ID'leri Google'in resmi test reklamlaridir; yayinlamadan once mutlaka useTestAds:false yap.
module.exports = {
  enabled: true,        // false: gercek reklam yok, oyundaki 3 sn'lik sahte sayac calisir
  useTestAds: false,    // true: Google test reklamlari (gelistirirken kendi reklamina TIKLAMA: hesap kapanabilir)
  android: {
    appId: 'ca-app-pub-3850786497771340~9746249536',
    rewarded: 'ca-app-pub-3850786497771340/9429041991',        // Odullu reklam birimi
    interstitial: 'ca-app-pub-3850786497771340/1215830855',    // Gecis reklami birimi
  },
  ios: {
    appId: 'ca-app-pub-3850786497771340~5298225299',
    rewarded: 'ca-app-pub-3850786497771340/1901905765',
    interstitial: 'ca-app-pub-3850786497771340/5531672352',
  },
};
