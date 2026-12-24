/* Prizma dil desteği: Türkçe (varsayılan) + İngilizce. Telefon dili Türkçe değilse İngilizce açılır; Ayarlar'dan değiştirilebilir.
   Oyunun metinleri Türkçe yazıldığı için İngilizce, ekrandaki yazıları çeviren bir katmandır (sözlük + kalıplar). */
(function(){
  var saved = null; try { saved = localStorage.getItem('prz2-lang'); } catch (e) {}
  var nav = ((navigator.languages && navigator.languages[0]) || navigator.language || 'tr').toLowerCase().slice(0, 2);
  var L = saved === 'tr' || saved === 'en' ? saved : (nav === 'tr' ? 'tr' : 'en');
  window.PRZ_LANG = L; window.PRZ_LOCALE = L === 'tr' ? 'tr-TR' : 'en-US';
  window.prizmaSetLang = function(l){ try { localStorage.setItem('prz2-lang', l); } catch (e) {} location.reload(); };
  if (L === 'tr'){ window.tr = function(s){ return s; }; return; }
  document.documentElement.lang = 'en';

  var X = {
    'Ana Sayfa':'Home','Ana Menü':'Main Menu','Ana Sayfaya Dön':'Back to Home','Ayarlar':'Settings','Başarılı':'Success','Başarımlar':'Achievements','Başarısız':'Failed',
    'Baştan Başla':'Start Over','Birazdan devam ediyorsun…':'Continuing in a moment…','Bölüm':'Level','Bölüm başında kullan':'Use at the start of a level','Bölümler':'Levels',
    'Canların Bitti':'Out of Lives','DOLU':'FULL','Devam Et':'Continue','Devam Et?':'Continue?','Devam Hakkı':'Second Chance','Duraklatıldı':'Paused','En İyi Kombo':'Best Combo',
    'Evet, hatırlat':'Yes, remind me','Geri Yükle':'Restore','Geçen hafta':'Last week','Giriş Ödülü':'Login Reward','Günlük Görevler':'Daily Quests','Günlük Hediye':'Daily Gift',
    'Günlük ödülünü kaçırma!':"Don't miss your daily reward!",'Güçlendirici Seç:':'Pick a power-up:','Haftalık':'Weekly','Haftalık sıralama ödülün hazır':'Your weekly ranking reward is ready',
    'Harita':'Map','Hayır, Bitir':'No, End','Hedef':'Goal','Hediye':'Gift','1 kalkanla sürdür':'Continue with 1 shield',
    'Her akşam küçük bir hatırlatma gönderelim mi? İstediğin zaman Ayarlar\'dan kapatabilirsin.':'Want a small reminder every evening? You can turn it off anytime in Settings.',
    'Işını yönlendir, kristal dalgasını durdur.':'Steer the beam, stop the crystal wave.','KOMBO x3':'COMBO x3','Kapat':'Close','Kartını seç ve ödülünü al!':'Pick a card and claim your reward!',
    'Kaydet':'Save','Günün Meydan Okuması':'Daily Challenge','PATRON':'BOSS','Para Al':'Get Coins','Can +1':'Life +1','Üçlü!':'Triple!','Kristal Hedefi':'Crystal Goal','▶  Reklamla Devam Et':'▶  Continue with an Ad','★ Aktif':'★ Active','PUAN':'POINTS','Tamam':'OK','Kristal':'Crystals','Mağaza':'Shop','Nasıl oynamak istersin?':'How do you want to play?','Oyna':'Play','Oyuncu Kodunu Gir':'Enter Player Code','PRİZMA':'PRIZMA',
    'Paylaş':'Share','Profil':'Profile','Reklam İzle · +1 Can':'Watch Ad · +1 Life','Reklam İzle · ×2':'Watch Ad · ×2','Reklamsız':'No Ads','Seri':'Streak','Ses':'Sound','Skor':'Score',
    'Son Şans!':'Last Chance!','Sonraki Bölüm':'Next Level','Sonsuz':'Endless','Sonsuz Mod':'Endless Mode','Sonsuz Modda Oyna':'Play Endless Mode','Sıralama':'Ranking',
    'Sıralamada nasıl görünmek istersin?':'How do you want to appear in the ranking?','Tamamlandı!':'Completed!','Tekrar':'Retry','Tüm Canlar':'All Lives','Vazgeç':'Cancel',
    'YENİ REKOR':'NEW RECORD','Yükleniyor...':'Loading...','Yükleniyor':'Loading','Zor!':'Hard!','ile Satın Al':'Buy with','Ödülü Al':'Claim Reward','Ödülün hazırlanıyor':'Preparing your reward',
    'Ücretsiz Al':'Get Free','Üçlü Işın':'Triple Beam','İlerleme':'Progress','Şimdi değil':'Not now','▶  Reklamla 2 Kat Al':'▶  Watch Ad for ×2','ADS':'ADS',
    'Can':'Life','Duraklat':'Pause','Geri':'Back','Görev':'Quest','Kalkan':'Shield','Para':'Coins','Reklamları Kaldır':'Remove Ads','Rekor':'Record','Üçlü ışın':'Triple beam',
    /* mağaza */
    'Canlar':'Lives','Güçlendiriciler':'Power-ups','Ücretsiz':'Free','Özel':'Special','Para Paketleri':'Coin Packs','Işın Renkleri':'Beam Colors','Işın rengi':'Beam color',
    '+1 Can':'+1 Life','+25 Para':'+25 Coins','Günde 1 kez':'Once a day','Yarın tekrar gel':'Come back tomorrow','Günde 1 kez reklamla ücretsiz':'Free once a day with an ad',
    'Bugünkü ücretsiz hak bitti':"Today's free try is used up",'Hepsini doldur':'Fill them all','Daha fazla güçlendirici':'More power-ups','Reklamsız oyna':'Play without ads',
    'Bugünkü hediyen seni bekliyor!':'Your gift for today is waiting!','Yarın yeni hediye gelecek':'A new gift arrives tomorrow','Al':'Get','Alındı':'Claimed','İzle':'Watch','▶ Ücretsiz':'▶ Free',
    'Seç':'Select','Seçili':'Selected','Sahipsin':'Owned','Klasik':'Classic','Altın':'Gold','Zümrüt':'Emerald','Pembe':'Pink','Buz Mavisi':'Ice Blue','Gökkuşağı':'Rainbow',
    'Bölüm başında seçebilirsin.':'You can pick it at the start of a level.','Kalkan aktif':'Shield active','Kalkan bitti':'Shield gone','Engellendi!':'Blocked!','Kalkan +1':'Shield +1',
    'Üçlü Işın!':'Triple Beam!','Patron geliyor!':'Boss incoming!','Patron Yenildi!':'Boss Defeated!','Bölüm Tamam!':'Level Complete!','Efsane Kombo!':'Legendary Combo!',
    'Devam Hakkı kullanıldı!':'Second Chance used!','Reklamla Devam Et':'Continue with an Ad','Reklamla Devam':'Continue with an Ad','Ücretsiz Devam':'Free Continue','Tekrar Dene':'Try Again','Can Al':'Get Life',
    'Kombo 5':'Combo 5','Kombo 10':'Combo 10','Kombo 20':'Combo 20',
    /* ışın aşamaları */
    "2'li ışın!":'Double beam!',"3'lü ışın!":'Triple beam!',
    /* bildirim/uyarılar */
    'Yeterli paran yok':'Not enough coins','Yetersiz para':'Not enough coins','Bugünkü hak bitti':"Today's limit reached",'Eklendi':'Added','+1 can':'+1 life','+25 para':'+25 coins',
    'Reklam için internet gerekli':'Internet connection required for ads','Satın alma tamamlanmadı':'Purchase not completed','Satın alma çok yakında açılıyor':'Purchases are coming soon',
    'Reklamlar kaldırıldı. Teşekkürler!':'Ads removed. Thank you!','Reklamsız sürüm aktif':'Ad-free version is active','Kopyalandı!':'Copied!','Tüm canlar doldu':'All lives restored',
    'Canların dolu!':'Your lives are full!','Bildirim izni verilmedi. Telefon ayarlarından açabilirsin':'Notification permission denied. You can enable it in phone settings',
    'Bu kodla kayıt bulunamadı':'No save found for this code','Kod 8 karakter olmalı':'Code must be 8 characters','İlerleme geri yüklendi':'Progress restored',
    'Bağlantı yok · örnek oyuncular gösteriliyor':'No connection · showing sample players','Sıralama yükleniyor…':'Loading ranking…',
    'Günlük Görev Tamam!':'Daily Quest Complete!','Tüm görevler tamam. Bir usta!':'All quests done. A true master!','Bugünkü hediyeni aldın. Yarın tekrar gel!':"You claimed today's gift. Come back tomorrow!",
    'Her gün gir, ödülün büyüsün!':'Log in every day to grow your reward!','Zor bir bölüm. Güçlendirici kullanmanı öneririz!':'A tough level. We recommend using a power-up!',
    'Çok yaklaştın, bir deneme daha!':'So close, one more try!','İyi gidiyorsun, tekrar dene.':"You're doing well, try again.",'Düşersen kaldığın yerden devam et':'If you fall, continue where you left off',
    'Işını hedefe odakla, kombo yap.':'Focus the beam on the target and build combos.','Parmağını basılı tut: ışın çıkar. Bırakınca dolar.':'Hold your finger down to fire the beam. Release to recharge.',
    'Işını kristallere doğru yönlendir':'Steer the beam toward the crystals','Harika! Kristaller çekirdeğe ulaşmasın':"Great! Don't let crystals reach the core",
    'Peş peşe vurursan ışın sayısı artar':'Chain kills to add more beams','Sen geçebilir misin?':'Can you beat it?','Mağazayı Aç':'Open Shop','Haftalık sıran: ':'Weekly rank: ',
    /* etkinlik */
    'Çifte Para Haftası':'Double Coins Week','Üçlü Işın Haftası':'Triple Beam Week','Kalkan Haftası':'Shield Week','Bölüm ödülleri 2 katı':'Level rewards are doubled','Hep 3 ışınla oyna':'Play with 3 beams all week',
    'Her bölüme kalkanla başla':'Start every level with a shield','Bölüm başında 3 ışınla başla':'Start levels with 3 beams','Bölüm başında kalkanla başla':'Start levels with a shield',
    /* profil */
    'Profilini düzenle':'Edit your profile','Profilini seç':'Choose your profile','Profili Düzenle':'Edit Profile','Toplam Yıldız':'Total Stars','Sonsuz Rekor':'Endless Record','Haftalık Skor':'Weekly Score',
    'Günlük Seri':'Daily Streak','Biten Bölüm':'Levels Done','Oyuncu Kodun':'Your Player Code','Telefon değiştirirsen bu kodla ilerlemeni ve sıralamanı geri getirirsin.':'If you change phones, use this code to restore your progress and ranking.',
    'Kodla Geri Yükle':'Restore with Code','Oyuncu':'Player','Yıldız':'Stars',
    /* ayarlar */
    'Müzik':'Music','Efekt sesleri':'Sound effects','Titreşim':'Vibration','Günlük hatırlatma':'Daily reminder','Dil':'Language',
    /* sıralama */
    'Gerçek oyuncular · bitirilen bölüm sayısı':'Real players · levels completed','Gerçek oyuncular · her hafta yenilenir':'Real players · resets every week','Örnek oyuncular':'Sample players',
    'Henüz skorun yok, Sonsuz modda oyna!':'No score yet, play Endless mode!','Haftalık Ödüller':'Weekly Rewards','Bölüm Başla İş':'Level Start',
    /* görev/başarım */
    'Bir bölümü 3 yıldızla bitir':'Finish a level with 3 stars','Hepsini bitir, bonus kazan':'Complete all, win a bonus','Görev Tamam: ':'Quest Complete: ','Başarım: ':'Achievement: ',
    'İlk Kırıklar':'First Shards','Kristal Avcısı':'Crystal Hunter','Kristal Yok Edici':'Crystal Destroyer','Yolcu':'Traveler','Kaşif':'Explorer','Usta':'Master','Patron Avcısı':'Boss Hunter',
    'Kombo Ustası':'Combo Master','Yıldız Toplayıcı':'Star Collector','Sonsuz Yolcu':'Endless Wanderer','Sadık Oyuncu':'Loyal Player','Görev Adamı':'Quest Master',
    '100 kristal kır':'Break 100 crystals','1.000 kristal kır':'Break 1,000 crystals','10.000 kristal kır':'Break 10,000 crystals','5 bölüm bitir':'Finish 5 levels','25 bölüm bitir':'Finish 25 levels',
    '100 bölüm bitir':'Finish 100 levels','10 patron yen':'Defeat 10 bosses','Tek turda 30 kombo yap':'Get a 30 combo in one run','50 yıldız topla':'Collect 50 stars',
    'Sonsuz modda 5.000 puan yap':'Score 5,000 in Endless mode','7 gün üst üste gir':'Log in 7 days in a row','20 günlük görev tamamla':'Complete 20 daily quests',
    /* seviye türleri */
    'Hızlı Dalga':'Fast Wave','Kristal Yağmuru':'Crystal Rain','Zırhlı Kristaller':'Armored Crystals','Bölünenler':'Splitters','Sıkı Sıralar':'Tight Rows',
    'Kolay':'Easy','Normal':'Normal','Dikkat':'Careful','Çok Zor!':'Very Hard!','Patron':'Boss','Patron Canı':'Boss Health','Kaçtı':'Escaped',
    'Dalga ':'Wave ','bölüm':'levels','Ödül alındı':'Reward claimed','Enerji':'Energy','Tek turda 1000 puan yap':'Score 1000 in one run','Tek turda 12 kombo yap':'Get a 12 combo in one run'
  };
  /* kelime bazlı dünya adları */
  var WA = { 'Kristal':'Crystal','Neon':'Neon','Prizma':'Prism','Işık':'Light','Yıldız':'Star','Safir':'Sapphire','Zümrüt':'Emerald','Yakut':'Ruby','Opal':'Opal','Kuvars':'Quartz','Aurora':'Aurora','Nova':'Nova','Kozmik':'Cosmic','Buz':'Ice','Ateş':'Fire' };
  var WB = { 'Ovası':'Plains','Mağarası':'Cave','Vadisi':'Valley','Kalesi':'Castle','Köprüsü':'Bridge','Tapınağı':'Temple','Çölü':'Desert','Denizi':'Sea','Ormanı':'Forest','Zirvesi':'Peak','Kalbi':'Heart','Geçidi':'Pass' };
  X['Kristal Ovası'] = 'Crystal Plains'; X['Neon Mağara'] = 'Neon Cave'; X['Prizma Kalbi'] = 'Prism Heart';

  var R = [
    [/^Bölüm (\d+) · \+(\d+) Para( · (\d+) günlük seri)?$/, function(m, a, b, c, d){ return 'Level ' + a + ' · +' + b + ' Coins' + (d ? ' · ' + d + '-day streak' : ''); }],
    [/^Günün meydan okuması tamam! \+(\d+) para$/, 'Daily challenge complete! +$1 coins'],   /* kalıplar (tam metin eşleşmesi, parçalar sayıya göre) */
    [/^Bölüm (\d+)$/, 'Level $1'], [/^Bölüm (\d+)'e Git$/, 'Go to Level $1'], [/^Bölüm (\d+) · (\d+) yıldız$/, 'Level $1 · $2 stars'], [/^Bölüm (\d+)\s*(.*)$/, 'Level $1 $2'],
    [/^Prizma Bölüm (\d+): (\d+) puan yaptım! Sen geçebilir misin\?$/, 'I scored $2 in Prizma Level $1! Can you beat it?'], [/^Prizma: (\d+) puan yaptım! Sen geçebilir misin\?$/, 'I scored $1 in Prizma! Can you beat it?'],
    [/^Görev (\d+)\/(\d+)$/, 'Quest $1/$2'], [/^Görev: (.*) · (\d+)\/(\d+)$/, 'Quest: $1 · $2/$3'], [/^(\d+)\. gün$/, 'Day $1'], [/^(\d+) gün$/, '$1 days'], [/^· (\d+) günlük seri$/, '· $1-day streak'],
    [/^(.*) · (\d+) günlük seri$/, '$1 · $2-day streak'], [/^(\d+)\. gün üst üste\. Seriyi bozma!$/, 'Day $1 in a row. Keep the streak!'], [/^Bugünkü ödülünü aldın\. Yarın (\d+) Para seni bekliyor!$/, "You claimed today's reward. Tomorrow: $1 Coins!"], [/^Bugünkü ödülünü aldın\. Yarın (\d+)\. gün$/, 'You claimed today\'s reward. Tomorrow: day $1'],
    [/^(\d[\d.]*) kristal kır$/, 'Break $1 crystals'], [/^(\d+) bölüm bitir$/, 'Finish $1 levels'], [/^Tek turda (\d+) kombo yap$/, 'Get a $1 combo in one run'], [/^1 patron yen$/, 'Defeat 1 boss'], [/^(\d+) patron yen$/, 'Defeat $1 bosses'],
    [/^Sonsuz modda (\d[\d.]*) puan yap$/, 'Score $1 in Endless mode'], [/^(\d+) yıldız topla$/, 'Collect $1 stars'], [/^(\d+) tur oyna$/, 'Play $1 rounds'], [/^(\d+) güçlendirici topla$/, 'Collect $1 power-ups'],
    [/^Yenilenmesine (\d+) gün (\d+) sa$/, 'Resets in $1d $2h'], [/^Yenilenmesine (\d+) sa (\d+) dk$/, 'Resets in $1h $2m'], [/^Bakiyen: (\d+) para$/, 'Balance: $1 coins'], [/^Kalan can: (.*)$/, 'Lives left: $1'], [/^Geçen hafta (\d+)\. oldun!$/, 'Last week you ranked #$1!'], [/^Bakiyen: (\d+)$/, 'Balance: $1'], [/^Bonus: (.*)$/, 'Bonus: $1'],
    [/^Yeni can: (\d+)$/, 'New life: $1'], [/^Eklendi: (.*)$/, 'Added: $1'], [/^(.*) ışın açıldı!$/, '$1 beam unlocked!'], [/^Haftalık hedef tamam! \+(\d+) para$/, 'Weekly goal complete! +$1 coins'],
    [/^\+(\d+) para eklendi$/, '+$1 coins added'], [/^\+(\d+) Para$/, '+$1 Coins'], [/^(\d+) Para$/, '$1 Coins'], [/^(\d+) Para \+ Üçlü Işın$/, '$1 Coins + Triple Beam'], [/^En iyi kombo: (\d+)$/, 'Best combo: $1'],
    [/^Kombo (\d+)$/, 'Combo $1'], [/^KOMBO x(\d+)$/, 'COMBO x$1'], [/^×(\d+) para!$/, '×$1 coins!'], [/^Şu an (\d+)\. sıradasın(.*)$/, 'You are currently #$1$2'], [/^İlk 100'e girmek için (\d[\d.]*) puan gerek\. Sıran: (\d+)\.$/, 'You need $1 points to reach the top 100. Your rank: $2.'],
    [/^Bu hafta bölümlerde ve Sonsuz modda yaptığın en yüksek skor sayılır\.(.*)$/, 'Your best score this week across levels and Endless mode counts.$1'],
    [/^Bu bölümde: (.*)$/, 'In this level: $1'], [/^Işın rengi görevi: (.*)$/, 'Beam color quest: $1'], [/^Tüm ışın renkleri görevleri tamam$/, 'All beam color quests complete'],
    [/^(.*)\s*·\s*Ödül alındı$/, '$1 · Reward claimed'], [/^(.*): (.*) · (\d+)\/(\d+) bölüm$/, '$1: $2 · $3/$4 levels'], [/^(.*) · (\d+)\/(\d+) bölüm$/, '$1 · $2/$3 levels'],
    [/^Haftalık sıran: (\d+)\.$/, 'Weekly rank: #$1'], [/^Yarın yeni hediye gelecek$/, 'A new gift arrives tomorrow'], [/^Hepsini bitir, bonus kazan$/, 'Complete all, win a bonus'],
    [/^(\d+) \/ (\d+)$/, '$1 / $2'], [/^kazandın!$/, 'you won!'], [/^(.*) kazandın!$/, 'You won $1!'], [/^Başarım (\d+)\/(\d+)$/, 'Achievements $1/$2'], [/^Başarımlar (\d+)\/(\d+)$/, 'Achievements $1/$2'],
    [/^(\d+)\/(\d+) başarım$/, '$1/$2 achievements'], [/^▲ Önceki Dünyalar$/, '▲ Previous Worlds'], [/^▼ Sonraki Dünyalar$/, '▼ Next Worlds']
  ];
  var WORDRX = new RegExp('(' + Object.keys(WA).join('|') + ') (' + Object.keys(WB).join('|') + ')', 'g');
  var LONG = Object.keys(X).filter(function(k){ return k.length >= 8; }).sort(function(a, b){ return b.length - a.length; });
  var TRCH = /[çğıöşüÇĞİÖŞÜ]/;

  function tr(s){
    if (typeof s !== 'string' || !s) return s;
    var k = s.trim(); if (!k) return s;
    var out = X[k];
    if (out === undefined){
      var v = k;
      for (var i = 0; i < R.length; i++){ if (R[i][0].test(v)){ v = v.replace(R[i][0], R[i][1]); break; } }
      for (var j = 0; j < LONG.length; j++){ if (v.indexOf(LONG[j]) >= 0) v = v.split(LONG[j]).join(X[LONG[j]]); }   /* cümle içinde geçen uzun bilinen metinler */
      v = v.replace(WORDRX, function(m, a, b){ return WA[a] + ' ' + WB[b]; });
      if (v === k) return s; out = v;
    }
    var lead = s.match(/^\s*/)[0], trail = s.match(/\s*$/)[0]; return lead + out + trail;
  }
  window.tr = tr;
  window.PRZ_MISSING = function(){ var a = [], w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), n; while ((n = w.nextNode())){ var t = n.nodeValue.trim(); if (t && TRCH.test(t) && n.parentNode.offsetParent !== null) a.push(t); } return a; };

  /* DOM çevirisi */
  var ATTRS = ['aria-label', 'alt', 'title', 'placeholder'], busy = false;
  function doNode(n){
    if (n.nodeType === 3){ var v = n.nodeValue, t = tr(v); if (t !== v) n.nodeValue = t; return; }
    if (n.nodeType !== 1 || n.tagName === 'SCRIPT' || n.tagName === 'STYLE') return;
    for (var i = 0; i < ATTRS.length; i++){ var a = n.getAttribute(ATTRS[i]); if (a){ var t2 = tr(a); if (t2 !== a) n.setAttribute(ATTRS[i], t2); } }
    for (var c = n.firstChild; c; c = c.nextSibling) doNode(c);
  }
  function start(){
    doNode(document.body);
    new MutationObserver(function(ms){
      if (busy) return; busy = true;
      try { for (var i = 0; i < ms.length; i++){ var m = ms[i]; if (m.type === 'characterData') doNode(m.target); else if (m.type === 'attributes') doNode(m.target); else for (var j = 0; j < m.addedNodes.length; j++) doNode(m.addedNodes[j]); } } finally { busy = false; }
    }).observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTRS });
  }
  if (document.body) start(); else document.addEventListener('DOMContentLoaded', start);
})();
