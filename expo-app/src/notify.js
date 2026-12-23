// Gunluk odul hatirlaticisi: yerel bildirimler (sunucu yok, veri gonderilmez).
// Uygulama her acildiginda onumuzdeki 7 gun icin saat 19:00 bildirimi yeniden kurulur;
// 7 gun hic acilmazsa bildirimler kendiliginden biter (rahatsiz etmez).
import { Platform } from 'react-native';
let N = null;
try { N = require('expo-notifications'); } catch (e) { N = null; }

const MSG = [
  ['Günlük ödülün seni bekliyor!', 'Bugünkü giriş ödülünü almayı unutma.'],
  ['Prizma seni özledi', 'Yeni günlük görevler hazır. Ödüllerini topla!'],
  ['Seriyi bozma!', 'Bugün gir, giriş ödülü serin devam etsin.'],
  ['Kristaller geliyor!', 'Işını yönlendir, günlük görevleri tamamla.'],
  ['Haftalık sıralamada yerini al', 'Sonsuz modda skorunu yükselt, ödülü kap!'],
  ['Hediye kartların hazır', 'Bugünkü ücretsiz hediyeni seç.'],
  ['Bir tur atmaya ne dersin?', 'Günlük görevlerin seni bekliyor.']];
const HOUR = 19;

export async function syncReminders(on, claimedToday, ask) {
  if (!N) return false;
  try {
    let perm = await N.getPermissionsAsync();
    let ok = perm.granted || (perm.ios && perm.ios.status === N.IosAuthorizationStatus.PROVISIONAL);
    if (!on) { await N.cancelAllScheduledNotificationsAsync(); return ok; }
    if (!ok && ask) { perm = await N.requestPermissionsAsync({ ios: { allowAlert: true, allowBadge: false, allowSound: true } }); ok = perm.granted; }
    if (!ok) return false;
    if (Platform.OS === 'android') await N.setNotificationChannelAsync('daily', { name: 'Günlük hatırlatma', importance: N.AndroidImportance.DEFAULT });
    await N.cancelAllScheduledNotificationsAsync();
    const now = new Date();
    for (let d = 0; d < 7; d++) {
      const t = new Date(now.getFullYear(), now.getMonth(), now.getDate() + d, HOUR, 0, 0);
      if (t.getTime() <= now.getTime() + 60000) continue;      // gecmis saat
      if (d === 0 && claimedToday) continue;                    // bugun odul alinmis
      const m = MSG[(t.getDate() + t.getMonth()) % MSG.length];
      await N.scheduleNotificationAsync({
        content: { title: m[0], body: m[1] },
        trigger: { type: N.SchedulableTriggerInputTypes.DATE, date: t, channelId: 'daily' },
      });
    }
    return true;
  } catch (e) { return false; }
}
