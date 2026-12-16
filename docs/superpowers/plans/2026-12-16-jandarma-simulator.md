# Jandarma Simülatörü Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Türkçe, çevrimdışı, kart tabanlı bir jandarma kariyer karar oyunu (Flutter), Android ve iOS için.

**Architecture:** Saf Dart oyun motoru (`lib/engine`) UI'dan bağımsızdır ve birim testlidir. Olaylar JSON asset'lerinden yüklenir. UI (`lib/ui`) motoru çağırır, kayıt `shared_preferences` ile tutulur.

**Tech Stack:** Flutter (stable), Dart, `shared_preferences`, `flutter_launcher_icons`, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-16-jandarma-simulator-design.md`

## Global Constraints

- Uygulama klasörü: `jandarma_simulator/` (bu depoda, yeni depo yok).
- Dil Türkçe; metinler `lib/l10n/tr.dart` içinde, ileride İngilizce eklenebilir.
- Göstergeler: halk güveni, asayiş, personel morali, üst makam itibarı; her biri 0-100.
- Başlangıç: Teğmen, karakol komutanı. Basamaklar: karakol komutanı → ilçe jandarma komutanı → şube müdürü → il komutan yardımcısı → il jandarma komutanı.
- Rütbe sırası: Asteğmen, Teğmen, Üsteğmen, Yüzbaşı, Binbaşı, Yarbay, Albay, Tuğgeneral.
- Resmî amblem, logo ve "T.C. Jandarma" adı kullanılmaz; ikon ve görseller özgün.
- Reklam, satın alma, hesap, internet yok. Koyu tema.

## Review Focus

- Kayıt dosyası bozuk/boş: oyun çökmez, yeni oyun başlar.
- Olay havuzu boşalır: aynı basamaktan olay tekrar kullanılır, oyun donmaz.
- Gösterge sınırın dışına taşan etki: 0-100'e kırpılır.
- Aynı turda iki gösterge 0'a iner: tek oyun sonu tetiklenir.
- Son basamakta (il komutanı) terfi eşiği: oyun "tamamlandı" ekranına gider, rütbe listesinden taşmaz.

---

### Task 1: Flutter kurulumu, iskelet ve ikon

**Files:**
- Create: `jandarma_simulator/` (`flutter create --org com.sercanesiktas --project-name jandarma_simulator`), `jandarma_simulator/tool/make_icon.py`, `jandarma_simulator/assets/icon/icon.png`, `icon_fg.png`
- Modify: `jandarma_simulator/pubspec.yaml`, `jandarma_simulator/android/app/src/main/AndroidManifest.xml` (uygulama adı)

**Interfaces:**
- Produces: çalışan boş uygulama; uygulama adı sabiti `kAppName` (`lib/l10n/tr.dart`, çalışma adı "Karakol Komutanı", resmî kurumla karışmaz).

- [ ] **Step 1:** Flutter stable SDK'yı `/opt/flutter` altına indir (storage.googleapis.com), `flutter --version` ve `flutter doctor` çalıştır; Android SDK eksikse cmdline-tools kur.
- [ ] **Step 2:** `flutter create` ile iskeleti oluştur; `flutter test` varsayılan testi geçer.
- [ ] **Step 3:** `tool/make_icon.py` (Pillow) ile 1024x1024 `icon.png` üret: koyu lacivert zemin, altın yıldız ve kalkan şekli, metinsiz, resmî amblem kopyası değil. Adaptive için ön plan `icon_fg.png` (şeffaf).
- [ ] **Step 4:** `flutter_launcher_icons` ekle ve yapılandır (`adaptive_icon_background: "#0B1F3A"`); `dart run flutter_launcher_icons` çalıştır; Android `mipmap-*` ve iOS `AppIcon.appiconset` dosyalarının oluştuğunu doğrula.
- [ ] **Step 5:** İkonu önizleme için PNG olarak kullanıcıya göster, onay al.
- [ ] **Step 6: Commit** `jandarma_simulator/` (build çıktıları `.gitignore`'da).

### Task 2: Oyun modeli ve motor

**Files:**
- Create: `lib/engine/models.dart`, `lib/engine/game_engine.dart`, `test/engine/game_engine_test.dart`

**Interfaces:**
- Produces: `enum Stat {trust, order, morale, standing}`; `class Choice {String text; Map<Stat,int> effects;}`; `class GameEvent {String id; int tier; String text; List<Choice> choices;}`; `class GameState {int tier; int rankIndex; Map<Stat,int> stats; int turn;}`; `class GameEngine { GameEngine(List<GameEvent> events, {Random? rng}); GameState state; GameEvent nextEvent(); TurnResult choose(GameEvent e, int choiceIndex); }`; `enum TurnResult {continued, promoted, dismissed, completed}`.

- [ ] **Step 1:** Testler (adlarıyla): `starts as Teğmen at tier 0 with all stats 50`; `effects are clamped to 0..100`; `any stat at 0 returns dismissed exactly once`; `promotes after 10 turns when all stats >= 55 and advances tier and rank`; `at final tier promotion returns completed`; `nextEvent reuses events when tier pool is exhausted`.
- [ ] **Step 2:** Testleri çalıştır, başarısız olduklarını doğrula (`flutter test test/engine`).
- [ ] **Step 3:** `GameEngine` uygula; terfi eşiği 10 tur ve tüm göstergeler ≥55 (ilk değer, dengeleme sonra); terfide `rankIndex` basamak tablosuna göre artar.
- [ ] **Step 4:** Testlerin geçtiğini doğrula; commit.

### Task 3: Olay içeriği ve yükleyici

**Files:**
- Create: `assets/events/tier0.json` … `tier4.json` (her basamak için en az 12 olay), `lib/engine/event_loader.dart`, `test/engine/event_loader_test.dart`

**Interfaces:**
- Consumes: `GameEvent`, `Choice`, `Stat`.
- Produces: `Future<List<GameEvent>> loadEvents(AssetBundle bundle)`.

- [ ] **Step 1:** Test: `every tier has at least 12 events`; `every event has 2-3 choices and non-empty effects`; `ids are unique`.
- [ ] **Step 2:** Başarısız olduğunu doğrula; JSON'ları yaz (karakol: köy olayları; ilçe: çok köylü olaylar; şube: asayiş/trafik/istihbarat; yardımcı/il komutanı: il çapı kriz, afet, seçim güvenliği); yükleyiciyi uygula.
- [ ] **Step 3:** Testler geçer; commit.

### Task 4: Kayıt

**Files:**
- Create: `lib/data/save_store.dart`, `test/data/save_store_test.dart`

**Interfaces:**
- Produces: `class SaveStore { Future<GameState?> load(); Future<void> save(GameState s); Future<void> clear(); }`

- [ ] **Step 1:** Testler (`SharedPreferences.setMockInitialValues`): `round trip keeps state`; `corrupt json returns null`; `missing key returns null`.
- [ ] **Step 2:** Başarısız → uygula (JSON encode, hatada `null`) → geçer; commit.

### Task 5: Arayüz

**Files:**
- Create: `lib/ui/home_screen.dart`, `lib/ui/game_screen.dart`, `lib/ui/end_screen.dart`, `lib/ui/theme.dart`, `lib/l10n/tr.dart`, `test/ui/game_screen_test.dart`
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: `GameEngine`, `SaveStore`, `loadEvents`.

- [ ] **Step 1:** Widget testi: `choosing an option updates stat bars and shows next event`; `dismissal shows end screen with restart button`; `continue button loads saved game`.
- [ ] **Step 2:** Başarısız → ekranları uygula: ana ekran (Yeni oyun / Devam), oyun ekranı (rütbe+görev başlığı, 4 gösterge çubuğu, olay kartı, seçenekler, kart geçiş animasyonu), bitiş ve terfi ekranları; koyu tema → geçer.
- [ ] **Step 3:** `flutter analyze` temiz; commit.

### Task 6: Android derlemesi ve iOS hazırlığı

**Files:**
- Create: `.github/workflows/ios-build.yml` (macOS runner, imzasız `flutter build ios --no-codesign`), `jandarma_simulator/STORE.md` (mağaza metni, gizlilik notu: veri toplanmaz)

- [ ] **Step 1:** `flutter build apk --debug` çalıştır, APK oluşur; Android emülatör yoksa `flutter test` + `flutter analyze` sonuçlarını raporla ve emülatörsüz sınırı açıkça belirt.
- [ ] **Step 2:** iOS workflow'unu ekle (çalıştırmak kullanıcının Apple hesabına ve imza ayarına bağlı); commit.

---

**Self-review:** Spec kapsamı: kariyer/rütbe (T2), olay döngüsü ve göstergeler (T2-3), kayıt (T4), koyu tema/animasyon (T5), ikon (T1), Android/iOS (T6). Tür tutarlılığı: `GameEvent`/`Choice`/`GameState`/`TurnResult` T2'de tanımlı, sonrakiler aynı adları kullanıyor.
