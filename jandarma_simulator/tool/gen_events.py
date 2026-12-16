"""Olay içeriğini assets/events/tier*.json olarak üretir.
Etki sırası: (halk güveni, asayiş, personel morali, üst makam itibarı)."""
import json

T = {}
T[0] = [  # Karakol komutanı
 ("Köy muhtarı, tarlalardan tekrar tekrar traktör aküsü çalındığını söylüyor.", [
  ("Gece devriyelerini artır", (3, 5, -4, 1)), ("Köylülerle nöbet düzeni kur", (5, 2, 0, -1)), ("Tutanak tutup işlemi uzat", (-5, -3, 2, 2))]),
 ("Okul önünde trafik yoğunluğu nedeniyle velilerden şikâyet geliyor.", [
  ("Sabah ve akşam personel görevlendir", (4, 2, -3, 1)), ("Okul müdürüyle plan yap", (3, 3, 0, 0)), ("Şikâyeti dikkate alma", (-5, -2, 2, 0))]),
 ("Bir vatandaş komşusunun kaçak ağaç kestiğini ihbar ediyor.", [
  ("Hemen yerinde tespit yap", (2, 4, -2, 2)), ("Önce orman işletmesine bilgi ver", (1, 2, 0, 3)), ("Gelişmeleri bekle", (-3, -3, 1, -1))]),
 ("Yaşlı bir vatandaş dağda kaybolmuş, gece bastırıyor.", [
  ("Tüm personelle arama başlat", (6, 0, -4, 2)), ("AFAD ve köylülerle ortak arama kur", (5, 1, 0, 3)), ("Sabaha kadar bekle", (-12, -2, 2, -5))]),
 ("Personelden biri nöbette uyuyakalmış.", [
  ("Disiplin işlemi başlat", (0, 2, -6, 3)), ("Sözlü uyarı ve nöbet düzenini gözden geçir", (0, 1, 3, 0)), ("Görmezden gel", (-1, -3, 4, -4))]),
 ("Düğünde havaya ateş açıldığı ihbar ediliyor.", [
  ("Hemen müdahale et, silahı al", (-2, 6, -1, 3)), ("Muhtarla birlikte uyarıya git", (3, 3, 0, 0)), ("Düğün bitince ilgilen", (-4, -4, 2, -2))]),
 ("İki aile arasında arazi sınırı kavgası çıkıyor.", [
  ("İki aileyi karakolda uzlaştır", (5, 4, -2, 1)), ("Tapu kadastroya yönlendir", (1, 2, 0, 2)), ("Taraflardan birini tut", (-8, -4, 1, -2))]),
 ("Karakolun ısıtma sistemi bozuldu, personel üşüyor.", [
  ("Kendi imkânlarınla onar", (0, 0, 6, -3)), ("Resmî talep gönder, geçici çözüm bul", (0, 0, 3, 2)), ("Bekle, bütçe yok de", (0, -1, -8, 0))]),
 ("Köyde şüpheli bir araç sürekli dolaşıyor.", [
  ("Aracı durdurup kimlik kontrolü yap", (-1, 6, -1, 3)), ("Plakayı ilçeye bildir, takip et", (1, 4, 0, 4)), ("Önemsiz say", (0, -5, 1, -2))]),
 ("Bir çocuk köy yolunda bisikletle kaza yaptı.", [
  ("İlk yardım ve sevk, ardından aileyi ziyaret et", (7, 1, 0, 1)), ("Sadece tutanak tut", (-2, 0, 1, 2)), ("Ambulans gelene kadar bekle", (-6, -1, 0, -2))]),
 ("Üst makam, haftalık rapor için istatistik şişirmeni ima ediyor.", [
  ("Doğru verileri gönder", (2, 0, 2, -4)), ("Verileri biraz yumuşatarak sun", (-1, -2, 0, 4)), ("Açıkça reddet ve yazı yaz", (3, 1, 3, -6))]),
 ("Seçim öncesi köyde gerginlik yükseliyor.", [
  ("Tarafsız kal, her iki tarafa da uyarı yap", (4, 4, 0, 2)), ("Devriyeyi artır", (1, 5, -4, 1)), ("Müdahale etme", (-6, -6, 1, -2))]),
]
T[1] = [  # İlçe jandarma komutanı
 ("İlçede pazar yerinde cebir ve hırsızlık olayları artıyor.", [
  ("Sivil ekiplerle pazar operasyonu", (3, 6, -4, 2)), ("Esnafla toplantı yap, önlem birlikte planla", (5, 3, 0, 0)), ("Karakollara talimat yaz, bekle", (-4, -3, 1, 1))]),
 ("Kaymakam, bir etkinlik için tüm devriyelerin çekilmesini istiyor.", [
  ("Talebi tam karşıla", (0, -5, -3, 5)), ("Yarı yarıya karşıla, sorumluluğu paylaş", (1, 1, 1, 1)), ("Ret et, gerekçeyle bildir", (2, 4, 2, -5))]),
 ("Dağ köylerinde kar yüzünden yollar kapanıyor.", [
  ("Paletli araçla ulaşım ekibi kur", (6, 0, -4, 2)), ("Belediye iş makineleriyle koordine ol", (4, 2, 0, 3)), ("Yolların açılmasını bekle", (-8, -3, 2, -3))]),
 ("Bir karakol komutanı hakkında rüşvet ihbarı geliyor.", [
  ("Hemen idari soruşturma aç", (4, 3, -5, 4)), ("Önce gizli doğrulama yap", (2, 3, -1, 2)), ("İhbarı yok say", (-7, -5, 3, -5))]),
 ("Kaçak göçmen taşıyan bir araç ihbarı var.", [
  ("Yol kontrol noktası kur, operasyon yap", (1, 7, -3, 3)), ("Bölge komutanlığı ve emniyetle ortak çalış", (1, 4, 0, 5)), ("Karakola bildir", (0, -4, 0, -2))]),
 ("Esnaf, gece güvenliği için ek devriye istiyor.", [
  ("Devriyeyi artır, personel nöbetleri uzasın", (5, 4, -6, 1)), ("Güvenlik kameraları için belediyeyle protokol", (4, 3, 0, 2)), ("Talebi reddet", (-5, -3, 2, 0))]),
 ("Büyük bir trafik kazasında yaralılar var, medya geliyor.", [
  ("Önce kurtarma, sonra açıklama", (4, 2, 0, 3)), ("Hızlı basın açıklaması yap", (2, 0, 0, 4)), ("Gazetecileri uzak tut", (-5, -1, 0, -4))]),
 ("Personelin izinleri yaklaşan bayramda iptal edilmek isteniyor.", [
  ("İzinleri aynen tut", (0, -3, 6, -3)), ("Dönüşümlü izin planı yap", (1, 1, 3, 1)), ("İzinleri iptal et", (0, 3, -9, 3))]),
 ("Ormanda yangın çıktı, köyler tehlikede.", [
  ("Tahliyeyi hemen başlat", (6, 1, -2, 2)), ("Orman işletme ve itfaiyeyle ortak komuta", (4, 2, 0, 4)), ("Rüzgârı bekle", (-10, -3, 1, -5))]),
 ("İlçede organize hırsızlık çetesi şüphesi var.", [
  ("Teknik takip ve savcılıkla operasyon planla", (2, 6, -2, 4)), ("Hemen baskın yap", (0, 3, -3, -2)), ("Şikâyetçileri bekle", (-3, -5, 1, -1))]),
 ("Belediye başkanı, bir kaçak yapıya göz yummanı istiyor.", [
  ("Nazikçe reddet, kanuna uy", (2, 4, 2, -3)), ("Savcılığa bildir", (3, 4, 0, 1)), ("Göz yum", (-6, -5, -3, 4))]),
 ("Bir köyde su kıtlığı yüzünden kavga çıkacak gibi.", [
  ("Taraflarla ve DSİ ile toplantı kur", (5, 3, 0, 2)), ("Nöbetçi ekip yerleştir", (1, 4, -3, 0)), ("Olay çıkarsa müdahale ederiz", (-3, -4, 1, -1))]),
]
T[2] = [  # Şube müdürü
 ("Asayiş şubesi: son ayda motosiklet hırsızlığı iki katına çıktı.", [
  ("Motorlu devriye ve plaka okuma sistemi", (3, 6, -3, 3)), ("Mahalle muhtarlarıyla önlem planı", (5, 3, 0, 1)), ("İlçelerden rapor iste", (-2, -2, 1, 2))]),
 ("Trafik şubesi: bayram trafiğinde ölümlü kazalar arttı.", [
  ("Radar ve hız kontrolünü artır", (2, 5, -3, 3)), ("Sürücü bilgilendirme kampanyası", (5, 2, 0, 2)), ("Standart denetimle yetin", (-4, -3, 2, 0))]),
 ("İstihbarat şubesi: gençler arasında uyuşturucu yayıldığı bilgisi geliyor.", [
  ("Okul çevrelerinde operasyon", (1, 7, -2, 3)), ("Aile ve okul eğitimi programı", (6, 2, 0, 1)), ("Bilgiyi doğrulanmaya bırak", (-3, -4, 1, -1))]),
 ("Personel şubesi: bir ilçede hızlı yıpranma ve istifa var.", [
  ("Tayin ve dinlenme hakkını yeniden düzenle", (0, -1, 7, 0)), ("Moral gezileri ve ödül sistemi", (0, 0, 5, -2)), ("Görevi hatırlat, devam et", (0, 2, -8, 2))]),
 ("Operasyon şubesi: büyük bir miting için güvenlik planı hazırlanmalı.", [
  ("Ayrıntılı plan, yedek ekip, tahliye yolları", (3, 4, -3, 4)), ("Standart planı uygula", (0, 1, 0, 0)), ("Son anda karar ver", (-5, -5, 0, -3))]),
 ("Bir mahalleli, jandarma aracının hız yaptığını bildiriyor.", [
  ("Şeffaf soruşturma yap, sonucu açıkla", (5, 2, -2, 2)), ("İç denetimle sessizce çöz", (1, 1, 0, 2)), ("Gerek yok de", (-6, -2, 2, -2))]),
 ("Sınır güvenliği için ek bütçe talep edebilirsin.", [
  ("Gerekçeli ve rakamlı rapor sun", (0, 4, 0, 4)), ("Mevcut kaynaklarla idare et", (0, 0, -3, 1)), ("Abartılı talep gönder", (0, 3, 0, -5))]),
 ("Bir uzman jandarma terfi sıralamasının haksız olduğunu söylüyor.", [
  ("Sıralamayı şeffaf ölçütle yeniden incele", (0, 0, 6, 1)), ("Gerekçeyi yazılı açıkla", (0, 0, 3, 2)), ("Şikâyeti kapat", (0, -1, -7, 1))]),
 ("Siber dolandırıcılık ihbarları şubeni zorluyor.", [
  ("Uzman ekip kur, bankalarla işbirliği", (4, 5, -2, 3)), ("Bilgilendirme afişleri ve mesajlar", (5, 1, 0, 1)), ("Emniyete devret", (-3, -2, 2, 1))]),
 ("Bir ilçede asayiş artıyor ama personel çok yoruldu.", [
  ("Takviye ekip gönder, mola düzeni kur", (2, 3, 4, 0)), ("Personeli motive eden konuşma yap", (0, 1, 3, 1)), ("Aynı tempoda devam", (0, 3, -7, 2))]),
 ("Bir iş insanı, 'özel koruma' karşılığında bağış öneriyor.", [
  ("Nazikçe reddet, kurala uy", (2, 0, 2, 3)), ("Resmî kanallara yönlendir", (1, 0, 0, 2)), ("Kabul et", (-6, -2, -3, -6))]),
 ("Gece operasyonunda bir personel hafif yaralandı.", [
  ("Hastaneye git, aileyi ziyaret et", (0, 0, 7, 1)), ("Resmî tebrik yaz", (0, 0, 3, 2)), ("Operasyona devam", (0, 2, -6, 1))]),
]
T[3] = [  # İl komutan yardımcısı
 ("İl genelinde büyük bir sel uyarısı verildi.", [
  ("Önceden tahliye planını işlet", (6, 3, -2, 4)), ("Sadece hazırlık yap", (1, 1, 0, 1)), ("Gelişmelere göre karar ver", (-7, -4, 1, -4))]),
 ("İl komutanı yokken büyük bir olay çıkıyor, kararı senin vermen gerek.", [
  ("Hızlıca karar ver, sonra raporla", (2, 5, 0, 3)), ("Komutanı arayıp onay iste", (0, 1, 0, 2)), ("Karardan kaçın", (-3, -5, -2, -4))]),
 ("İlçe komutanları arasında kaynak paylaşımı kavgası var.", [
  ("Ortak toplantı yap, ölçütleri açıkla", (0, 2, 5, 2)), ("Her ilçeye eşit pay ver", (0, 0, 2, 0)), ("Kayırdığın ilçeyi destekle", (0, -2, -6, -2))]),
 ("Yeni bir personel tayin dalgası geliyor.", [
  ("Görüş al, tercihleri değerlendir", (0, 1, 6, 1)), ("Sadece ihtiyaca göre dağıt", (0, 3, -4, 2)), ("Listeyi üstten aynen uygula", (0, 0, -6, 1))]),
 ("Basında jandarma aleyhine bir haber çıktı.", [
  ("Hızlıca belgeleri paylaşıp açıklama yap", (4, 0, 1, 3)), ("Hukuki yola başvur", (0, 0, 0, 2)), ("Cevap verme", (-5, 0, -2, -3))]),
 ("Büyük bir terör ihbarı: şehir merkezinde şüpheli paket.", [
  ("Bölgeyi tahliye et, uzmanları çağır", (5, 6, -2, 4)), ("Sessizce önlem al", (1, 3, 0, 1)), ("Sahte alarm say", (-10, -8, 0, -8))]),
 ("Vali, yeni bir güvenlik politikasını acilen uygulamanı istiyor.", [
  ("Hemen uygula", (0, 4, -4, 4)), ("Kısmen uygula, gerekçeyi anlat", (2, 3, 0, 1)), ("Tartış ve ertele", (0, -1, 1, -4))]),
 ("Bir personelin ağır bir disiplin ihlali ortaya çıkıyor.", [
  ("Adil soruşturma, gerekçeli karar", (1, 2, 3, 3)), ("Örnek olması için ağır ceza", (0, 3, -6, 2)), ("Örtbas et", (-5, -3, -4, -6))]),
 ("Sınır ilçesinde gerginlik yükseliyor.", [
  ("Takviye gönder, diplomatik temas kur", (2, 6, -3, 4)), ("Yerel komutana yetki ver", (0, 2, 2, 0)), ("Beklemede kal", (-4, -6, 0, -3))]),
 ("Büyük bir spor müsabakası için güvenlik planı gerekiyor.", [
  ("Çok katmanlı plan, drone ve yedek", (4, 5, -3, 4)), ("Geçen yılki planı kullan", (0, 2, 0, 0)), ("Yerel ekibe bırak", (-3, -4, 0, -2))]),
 ("Medya, ilçe komutanlarından birinin başarısını öne çıkarmak istiyor.", [
  ("Ekibi öne çıkar", (3, 0, 6, 1)), ("Kendini öne çıkar", (1, 0, -6, 4)), ("Haber değeri yok de", (0, 0, -3, 0))]),
 ("Bütçe kesintisi: araç yenileme ertelenebilir.", [
  ("Kritik araçları yenile, diğerlerini ertele", (0, 3, 1, 1)), ("Hepsini ertele, tasarruf et", (0, -3, -3, 3)), ("Ek bütçe iste", (0, 2, 0, -3))]),
]
T[4] = [  # İl jandarma komutanı
 ("Şehirde büyük bir deprem oldu, tüm birimler seferber.", [
  ("Tüm ekipleri bölgeye gönder, merkez kur", (7, 2, -4, 4)), ("AFAD ile ortak komuta, kademeli sevk", (5, 3, 0, 5)), ("Mevcut devriyelerle yetin", (-12, -5, 2, -6))]),
 ("Bakanlık, ilde bir operasyonu hemen başlatmanı istiyor.", [
  ("Planı hızla hazırla ve başlat", (0, 6, -3, 5)), ("Planı tamamlanana kadar ertele", (0, 2, 1, -2)), ("Operasyonu reddet", (0, -3, 2, -6))]),
 ("Seçim günü ilin tüm sandık güvenliği senin sorumluluğunda.", [
  ("Tarafsızlık talimatı ver, yedek ekip kur", (5, 6, 0, 4)), ("Standart plan uygula", (1, 2, 0, 0)), ("Siyasi baskıya boyun eğ", (-9, -6, -3, -5))]),
 ("Bir ilçe komutanı büyük bir başarı elde etti.", [
  ("Törenle ödüllendir", (2, 0, 7, 2)), ("Kısa bir tebrik yaz", (0, 0, 3, 1)), ("Önemseme", (0, 0, -5, 0))]),
 ("Kamuoyunda jandarmaya güven azalıyor.", [
  ("Şeffaflık programı ve halkla buluşma", (7, 1, 0, 3)), ("Medya kampanyası yürüt", (3, 0, 0, 3)), ("Zamanla düzelir", (-5, -2, 1, -2))]),
 ("Büyük bir organize suç soruşturması tehlikeli bir aşamada.", [
  ("Savcılıkla birlikte geniş operasyon yap", (3, 7, -3, 5)), ("Kademeli operasyonla ilerle", (2, 4, 0, 2)), ("Soruşturmayı dondur", (-4, -6, 1, -4))]),
 ("İl genelinde personel eğitimi için bütçe ayırabilirsin.", [
  ("Eğitim programını genişlet", (1, 2, 6, 2)), ("Sadece zorunlu eğitimi ver", (0, 1, 0, 0)), ("Bütçeyi başka işe harca", (0, 0, -5, 1))]),
 ("Bir ilçede ağır bir yolsuzluk iddiası var, kendi ekibinden biri.", [
  ("Hemen soruşturma, kimseyi kayırma", (5, 3, -3, 4)), ("Önce özel inceleme yap", (2, 2, 0, 2)), ("Örtbas et", (-8, -4, -4, -7))]),
 ("Vali ve belediye başkanı farklı güvenlik talepleriyle çelişiyor.", [
  ("Her ikisini dinleyip ortak plan öner", (3, 3, 0, 4)), ("Valinin dediğini yap", (0, 2, 0, 2)), ("Belediye başkanını destekle", (1, -2, 0, -4))]),
 ("Tarihî bir bayram töreni için il güvenliği planlanıyor.", [
  ("Detaylı plan, tören provası ve yedek", (4, 3, 0, 5)), ("Standart plan", (1, 1, 0, 1)), ("Plansız git", (-4, -5, 0, -4))]),
 ("Personel sendikası haklar için toplantı istiyor.", [
  ("Toplantıyı yap, talepleri dinle", (0, 0, 7, 1)), ("Yazılı yanıt ver", (0, 0, 2, 1)), ("Reddet", (0, -1, -7, 2))]),
 ("Emekliliğine yakın bir komutan, yerine kimin geleceğini soruyor.", [
  ("Liyakate göre en uygununu belirle", (0, 2, 5, 3)), ("Yakın arkadaşını öner", (0, -2, -5, 2)), ("Karar vermeden ertele", (0, 0, -2, -1))]),
]

keys = ["trust", "order", "morale", "standing"]
for t, evs in T.items():
    out = []
    for i, (text, chs) in enumerate(evs):
        out.append({
            "id": f"t{t}-{i + 1:02d}", "tier": t, "text": text,
            "choices": [{"text": c, "effects": {k: v for k, v in zip(keys, e) if v}} for c, e in chs],
        })
    json.dump(out, open(f"assets/events/tier{t}.json", "w"), ensure_ascii=False, indent=1)
print({t: len(v) for t, v in T.items()})
