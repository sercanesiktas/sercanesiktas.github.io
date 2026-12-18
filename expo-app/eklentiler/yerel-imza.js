/**
 * YEREL YAYIN İMZASI — EAS OLMADAN.
 *
 * NEDEN VAR: Play'e gidecek dosya (.aab) bir imza anahtarıyla
 * imzalanmak zorunda. EAS bunu bulutta yapıyordu: anahtar Expo'nun
 * sunucusunda duruyor, derleme orada yapılıyor, dosya oradan
 * indiriliyordu. Artık her şey kanka'nın bilgisayarında: anahtar
 * onun diskinde, derleme onun makinesinde.
 *
 * NEDEN EKLENTİ, NEDEN build.gradle'A ELLE YAZILMIYOR: `android/`
 * klasörü elle yazılmış bir şey değil, `expo prebuild` her seferinde
 * app.json'dan ÜRETİYOR. `yerel.bat temiz` (prebuild --clean)
 * klasörü silip baştan kuruyor — elle eklenen imza ayarı ilk
 * temizlikte sessizce kaybolur ve uygulama HATA AYIKLAMA anahtarıyla
 * imzalanır. Eklenti her prebuild'de ayarı yeniden yazıyor.
 *
 * ŞİFRELER PROJEDE DEĞİL. Anahtarın yolu ve şifreleri kullanıcının
 * kendi Gradle ayar dosyasında duruyor:
 *
 *     %USERPROFILE%\.gradle\gradle.properties
 *
 * Proje klasörünün dışında: zip'e, git'e, ekran görüntüsüne girmiyor.
 *
 * TANIMSIZSA YAYIN DERLEMESİ DURUYOR. Şablonun varsayılanı, yayın
 * derlemesini sessizce hata ayıklama anahtarıyla imzalamak. O dosya
 * Play'e yüklenemez — ama daha kötüsü, testçilere dağıtılırsa Play
 * sürümü onun ÜSTÜNE kurulamaz ("imza uyuşmuyor") ve kullanıcı
 * uygulamayı silip baştan kurmak zorunda kalır. Sessiz yanlış yerine
 * gürültülü durma.
 */

const { withAppBuildGradle } = require('expo/config-plugins');

const ISARET = '// PRIZMA_YEREL_IMZA';

const IMZA_BLOGU = `
        release {
            ${ISARET}
            if (project.hasProperty('PRIZMA_UPLOAD_STORE_FILE')) {
                storeFile file(PRIZMA_UPLOAD_STORE_FILE)
                storePassword PRIZMA_UPLOAD_STORE_PASSWORD
                keyAlias PRIZMA_UPLOAD_KEY_ALIAS
                keyPassword PRIZMA_UPLOAD_KEY_PASSWORD
            }
        }`;

const DENETIM = `

${ISARET} — yayın derlemesi imzasız başlamasın.
gradle.taskGraph.whenReady { graph ->
    // Yalnız :app: görevleri — kütüphane modüllerinin adında "release"
    // geçen bir görev hata ayıklama derlemesini durdurmasın.
    def yayin = graph.allTasks.any { it.path.startsWith(':app:') && it.name.toLowerCase().contains('release') }
    if (yayin && !project.hasProperty('PRIZMA_UPLOAD_STORE_FILE')) {
        throw new GradleException(
            "Prizma: yayin imzasi tanimli degil. " +
            "%USERPROFILE%\\\\.gradle\\\\gradle.properties dosyasina PRIZMA_UPLOAD_* " +
            "satirlarini ekle (STORE_FILE, STORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD)."
        )
    }
}
`;

module.exports = function yerelImza(config) {
  return withAppBuildGradle(config, (c) => {
    let g = c.modResults.contents;
    if (g.includes(ISARET)) return c;

    const once = g;

    // 1) signingConfigs içine release ekle
    g = g.replace(/signingConfigs\s*\{/, (m) => m + IMZA_BLOGU);

    // 2) buildTypes.release içindeki debug imzasını değiştir.
    //    Yalnız release bloğundakini: debug bloğu debug anahtarıyla
    //    kalmalı.
    g = g.replace(
      /(buildTypes\s*\{[\s\S]*?release\s*\{[\s\S]*?)signingConfig signingConfigs\.debug/,
      '$1signingConfig signingConfigs.release',
    );

    // 3) imzasız yayın derlemesini durduran denetim
    g = g + DENETIM;

    /* Şablon değişir de iki değiştirmeden biri tutmazsa SESSİZCE
       geçme: yayın derlemesi yine debug anahtarına düşer. */
    if (!g.includes('signingConfig signingConfigs.release') || g === once) {
      throw new Error(
        'yerel-imza: build.gradle şablonu beklenen biçimde değil; imza ayarı eklenemedi. ' +
          'eklentiler/yerel-imza.js güncellenmeli.',
      );
    }

    c.modResults.contents = g;
    return c;
  });
};
