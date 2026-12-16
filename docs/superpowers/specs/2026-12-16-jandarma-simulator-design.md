# Jandarma Simülatörü — Tasarım

## Amaç ve neden
Mobil mağazalarda (Google Play, App Store) yayınlanacak, Türkçe, kariyer temelli bir karar oyunu. Oyuncu küçük bir karakolda başlar ve il jandarma komutanlığına yükselir. Site ile ilgisi yok; bağımsız bir uygulama.

## Hedefler
- Gerçek jandarma kademelerini ve rütbelerini doğru yansıtan kariyer ilerlemesi.
- Kısa oturumlarda (2-5 dk) oynanabilen, bağımlılık yapan karar döngüsü.
- Çevrimdışı çalışma, hesap yok.
- Android ve iOS'ta tek kod tabanı.

## Hedef dışı
- Gerçek zamanlı 3D/2D saha oyunu, harita, çok oyunculu mod.
- İlk sürümde reklam, satın alma, çevrimiçi sıralama.
- Resmî amblem, logo, "T.C. Jandarma" markası (mağaza ret riski). Özgün, resmî olmayan işaretler kullanılır.

## Kariyer basamakları (yaklaşık, gerçeğe uygun)
| # | Görev | Rütbe |
|---|---|---|
| 1 | Karakol komutanı | Teğmen / Üsteğmen |
| 2 | İlçe jandarma komutanı | Üsteğmen / Yüzbaşı / Binbaşı |
| 3 | İl jandarma şube müdürü (asayiş, trafik, istihbarat, operasyon) | Binbaşı / Yarbay |
| 4 | İl jandarma komutan yardımcısı | Yarbay / Albay |
| 5 | İl jandarma komutanı | Albay / Tuğgeneral |

Rütbe sırası: Asteğmen, Teğmen, Üsteğmen, Yüzbaşı, Binbaşı, Yarbay, Albay, Tuğgeneral. Başlangıç: Teğmen, karakol komutanı. (Rütbe-görev eşleşmesi yazarın bilgisine dayanır; içerik yazımı sırasında doğrulanacak.)

## Oyun döngüsü
- Her turda bir olay kartı gelir (hırsızlık, kaçakçılık, trafik kazası, seçim güvenliği, afet, personel sorunu...). 2-3 seçenek sunulur.
- Seçim dört göstergeyi etkiler: halk güveni, asayiş, personel morali, üst makam itibarı (0-100).
- Herhangi bir gösterge 0'a düşerse görevden alınma, oyun biter ya da bir basamak geriler (yazım sırasında ayarlanacak).
- Belirli tur sayısı ve gösterge eşiği sağlanınca terfi gelir; rütbe/görev ve olay havuzu değişir. Üst basamaklarda olaylar çok ilçeli ve daha ağır sonuçlu olur.

## Kararlar (benim çağrılarım, onaylanacak)
- **Yaklaşım:** Flutter (Dart), kullanıcı seçti. Alternatifler: web+Capacitor (mağazada web hissi), Godot/Unity (bu tür için gereğinden ağır).
- Olay içeriği JSON dosyalarında tutulur; kod ile içerik ayrılır.
- Yerel kayıt: `shared_preferences`.
- Dil: Türkçe; metinler ileride İngilizce eklenebilecek şekilde ayrı tutulur.
- Koyu tema, belirgin animasyon (Rusça sınavla uyumlu).
- Depo: yeni depo açılmayacak; uygulama bu depoda `jandarma_simulator/` klasöründe durur. Not: GitHub Pages bu klasörü de herkese açık yayınlar (kaynak kod görünür).
- Android bu ortamda derlenip test edilir; iOS derlemesi bulut (macOS runner) ile, geliştirici hesapları kullanıcıdadır.

## Yapıcıya bırakılanlar
Olay metinleri ve sayısı, gösterge dengesi, terfi eşikleri, ikonlar ve görsel tasarım, uygulama adı ve mağaza metinleri.

## Açık nokta
Uygulama adı ve ikon: resmî kurumla karışmayacak bir ad seçilecek.
