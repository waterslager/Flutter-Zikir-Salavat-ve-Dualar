# Zikir Salavat ve Dualar (Flutter)

Word dosyasındaki duâları bölümlere göre gösterir: Arapça, Türkçe okunuş (vurgulu harfler özgün
renkleriyle) ve meal.

## Çalıştırma
```bash
flutter create --platforms=android,ios --project-name zikir_dua .   # platform klasörlerini üretir (bir kez)
python3 tool/set_app_name.py "Zikir Salavat ve Dualar"   # ana ekran adı
flutter pub get
dart run flutter_launcher_icons                              # simgeler
flutter run
flutter test        # renk kuralı ve veri testleri
```
> `google_fonts` fontları ilk açılışta internetten indirir. Çevrimdışı için font dosyalarını
> `assets/google_fonts/` altına koyup pubspec'e ekleyin.

## APK'yı GitHub'da derleme
Dosyaları depoya yükle (zip'i açıp **içindekileri**, `.github/workflows/build_apk.yml` dahil).
GitHub > **Actions** > **APK Oluştur** > **Run workflow**. Bitince çalışmanın sayfasındaki
**Artifacts** bölümünden `zikir-salavat-ve-dualar-apk` indirilir. `android/` klasörünü iş akışı kendisi üretir.
Not: APK şimdilik debug anahtarıyla imzalanır (yüklemek için yeterli); Google Play için kendi anahtarınız gerekir.

## Uygulama simgesi
`assets/icon/app_icon.png` (1024x1024) ve `app_icon_foreground.png` dosyalarını koy, sonra
`dart run flutter_launcher_icons` çalıştır (Android adaptive + iOS simgeleri üretilir).

## Duâ sınırları (Word'deki çizgiler)
Referans Word dosyasında **düz çizgi** (paragraf alt kenarlığı) bir duâyı bitirir ve yeni kart başlatır;
**kesik çizgi** (`-----`) aynı duânın ilişkili parçalarını ayırır, kart bölünmez (kartta kesik çizgi olarak görünür).
Aynı kart içindeki ardışık Arapça paragraflar tek metin olur. "Namazdan Sonra Duâ" bölümü içeriği
sonradan eklenmek üzere boş yer tutucudur (`tool/convert_docx.py` içinde).

## Yazım düzeltmeleri
Word'de hata olsa bile Arapça (Kur'an yazımı: şedde+fetha, hançer elif, eksik boşluk...) ve Türkçe yazım doğruları
`tool/corrections.py` kurallarıyla uygulanır; uygulanan her düzeltme `tool/duzeltmeler_raporu.txt` dosyasına yazılır.
`tool/verify.py` "Word + düzeltmeler = uygulama" olarak doğrular. Kural eklemek için `corrections.py` listelerine satır ekleyin.

## Boş rozetler
`tool/convert_docx.py` içindeki `SHOW_MAIN_DOC = False` iken yalnızca güncel dosya (`guncel_dualar.docx`) ve ek
dosyalarla (`ekler/`) gelen rozetler dolu görünür; diğerleri boştur ("yakında eklenecek"). Ana belgedeki duâlar
silinmedi; `True` yapılırsa yeniden görünür. Boş bir rozeti doldurmak için ek dosya verin.

## Ek duâ dosyaları (bir rozete duâ eklemek)
`tool/source/ekler/<bölüm-id>__<sıra>.docx` dosyalarındaki duâlar ilgili bölümün SONUNA eklenir
(ör. `namazdan-sonra-dua__01.docx`). Dosyada başlık gerekmez; duâlar arası uzun kesik çizgi (30+ tire),
aynı duânın parçaları arası kısa kesik çizgi (5-29 tire) kullanılır. Bölüm kimlikleri: namazdan-sonra-dua,
gece-uyanma, hamd-salavat, ismi-azam, tovbe-istigfar, genel, istek-ve-dilek-dualari,
sikinti-bela-musibet-dert-keder-uzuntu-icin, rizik-borc, sifa, zikir, sabah-aksam-okunacak-dualar.

## Doğrulama (Word = uygulama)
`python3 tool/verify.py` Word dosyalarını kendi okuyucusuyla yeniden okur ve her paragrafın her harfini (kod noktası),
italiğini, turuncu/kırmızı harf rengini ve yeşil/otomatik tonunu `duas.json` ile karşılaştırır. GitHub derlemesi de
bu kontrolü yapar; fark varsa APK üretilmez. Italik bilgisi Word'den okunur (uygulama kendi italiğini dayatmaz).

## Güncel duâlar dosyası
`tool/source/guncel_dualar.docx` ana Word dosyasının üzerine yazar (şu an: Gece Uyanınca Zikir ve Namazdan Sonra Duâ).
Kurallar aynı (düz/kesik çizgiler); ek olarak otomatik (siyah/beyaz) metin rengi ile yeşil ton ayrımı tanınır:
Arapça, okunuş ve mealdeki yeşil parçalar yeşil, otomatik renkli parçalar düz tonda gösterilir.
Başlık satırı `NAMAZDAN SONRA DUÂ` gibi tanımlı başlıklar için `OVERLAY_HEADINGS` (convert_docx.py) kullanılır.

## Word'ü güncelleme
`tool/source/zikir_istigfar_dua.docx` dosyasını değiştirip: `python3 tool/convert_docx.py`
(`assets/data/duas.json` yeniden üretilir; ek paket gerekmez). Bölüm başlıkları
`tool/convert_docx.py` içindeki `TITLES` listesindedir.

## Renk kuralı (önemli)
Okunuştaki iki vurgu rengi her temada ayrı kalır: **kırmızı = kalın harf**, **turuncu = ince harf**
(veride FF0000 ve C00000 olarak saklanır; ana ekranda ve bölüm ekranında "Harf rehberi" gösterir).
Tasarım serbesttir, bu ayrım değişmez. Renkler `lib/theme.dart` içindeki `ZikirPalette`
(`thick` / `thin`) ile yönetilir; ayarlardan Koyu/Açık seçilir.
`test/data_test.dart` verideki iki ayrı rengi ve harf sayılarını doğrular.

## Arapça font ve yön
Varsayılan font **Scheherazade New** (harekeli Arapçayı ve Kur'an işaretlerini doğru konumlandırır,
renkli değildir). Arapça metinler `Directionality(rtl)` + `locale: ar` ile çizilir; ekstra RTL paketi gerekmez.
Yayın için fontları uygulamaya gömmek (internet gerektirmesin) en sağlamı:
`assets/google_fonts/` altına ScheherazadeNew, NotoSerif ve Nunito `.ttf` dosyalarını koyup
pubspec `assets:` listesine ekleyin ve `main()` içinde `GoogleFonts.config.allowRuntimeFetching = false;` yapın.

## Mağaza (Google Play)
`store/play_icon_512.png` Play Store simgesidir (512x512).

## Kendi Arapça fontun
`pubspec.yaml` içindeki `fonts:` bloğunu aç, `.ttf`'yi `assets/fonts/` altına koy,
`lib/theme.dart` içinde `ZikirFonts.customArabicFamily`'yi font adıyla doldur.

## Başka projeye (Diyanet namaz uygulaması) entegrasyon
`lib/` + `assets/data/duas.json` + `google_fonts` bağımlılığı taşınır; ekran açmak için
`Navigator.push(context, MaterialPageRoute(builder: (_) => const ZikirDuaEntry()))`.
Modül kendi temasını ve ayarlarını getirir, host temasını etkilemez.
