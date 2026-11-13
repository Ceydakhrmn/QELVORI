# QELVORİ --- Flutter Mobil Uygulama Teknik Dokümantasyonu

**Doküman sürümü:** 1.0\
**Tarih:** 12 Kasım 2026\
**Ürün:** QELVORİ\
**İstemci:** Flutter / Dart\
**Backend:** Mevcut Spring Boot API\
**Veritabanı:** PostgreSQL (backend tarafında)\
**Doküman dili:** Türkçe; kod, sınıf, alan ve endpoint adları İngilizce\
**Uygulama arayüz dili:** İngilizce

> Bu doküman QELVORİ'nin Flutter istemcisinin ürün davranışını,
> ekranlarını, tasarım sistemini, uygulama mimarisini, backend
> entegrasyonunu, test yaklaşımını ve geliştirme sırasını tanımlar.
> Mevcut backend kodunun gerçek sözleşmesi Swagger/OpenAPI ve kaynak kod
> üzerinden doğrulanmalıdır. Bu belge, henüz doğrulanmamış endpoint veya
> alanların var olduğunu iddia etmez.

------------------------------------------------------------------------

# 1. Ürün Tanımı

QELVORİ; kullanıcının kişisel notlarını, araştırmalarını ve fikirlerini
tek bir yerde toplamasını; bunları Markdown ile düzenlemesini, klasör ve
etiketlerle organize etmesini, aramasını ve AI yardımıyla işlemesini
sağlayan kişisel bilgi yönetimi uygulamasıdır.

QELVORİ yalnızca bir not uygulaması veya genel amaçlı chatbot değildir.
Temel değer önerisi, kullanıcının kendi bilgi alanını zaman içinde
oluşturması ve AI'ın bu bilgi üzerinde kullanıcının seçtiği kapsamda
çalışabilmesidir.

## 1.1 Ürün ilkeleri

1.  Kullanıcının notu ve orijinal içeriği kullanıcıya aittir.
2.  AI bir yardımcıdır; kullanıcının yerine karar vermez.
3.  AI çıktısı kullanıcı onayı olmadan mevcut notun üzerine yazılmaz.
4.  Kişisel notlardan gelen bilgi ile web kaynaklarından gelen bilgi
    birbirinden ayrılır.
5.  Her kullanıcı yalnızca kendi verilerine erişebilir.
6.  AI sağlayıcı anahtarları (Groq, Gemini vb.) veya başka servis
    sırları Flutter uygulamasına eklenmez.
7.  Mobil ve web istemcileri aynı backend ve hesap verisini kullanır.
8.  Her geliştirme fazı sonunda çalışan, test edilebilir bir ürün
    bırakılır.

## 1.2 Platform kapsamı

-   Android
-   iOS
-   Web

Üç hedef Flutter projesinden üretilecektir. Mobil ve web aynı domain
modellerini ve iş akışlarını paylaşabilir; ancak yerleşim, klavye/fare
etkileşimi, pencere genişliği, tarayıcı navigasyonu ve oturum güvenliği
platforma göre uyarlanmalıdır.

## 1.3 Ürün kapsamı ve fazlar

  -----------------------------------------------------------------------
  Sürüm/Faz                           Kapsam
  ----------------------------------- -----------------------------------
  MVP                                 E-posta/şifre ve Google giriş, not
                                      CRUD, Markdown, klasör, etiket,
                                      favori, arşiv, klasik arama, seçili
                                      metin ve mevcut not üzerinde AI, AI
                                      önizleme/onay

  V2                                  Embedding, pgvector, semantik
                                      arama, RAG, kişisel bilgi üzerinden
                                      soru-cevap, kaynak notlar, ilgili
                                      notlar, karşılaştırma ve sentez

  V2.5                                Web araştırması, kişisel bilgi +
                                      web, kaynak atıfları, araştırma
                                      oturumları, gerektiğinde streaming

  V3                                  PDF/DOCX/görsel ekleri, OCR,
                                      import/export, not sürüm geçmişi,
                                      knowledge graph/map, gelişmiş
                                      araştırma
  -----------------------------------------------------------------------

Web araştırması ürünün hedef kapsamındadır; ancak MVP'nin ilk çalışan
sürümüne zorunlu olarak yüklenmez. Backend ve Flutter mimarisi ileride
bu özelliği eklemeyi kolaylaştırmalıdır.

------------------------------------------------------------------------

# 2. Görsel Kimlik ve UI/UX Tasarım Sistemi

> Kesin renk, tipografi, boşluk ve bileşen ölçüleri, ekranların widget
> yapısı, responsive yerleşim ve koyu tema `docs/DESIGN_SYSTEM.md`
> dosyasındadır. Bu bölüm özettir; çelişki olursa `DESIGN_SYSTEM.md` geçerlidir.

Referans alınan tasarım dili: açık şeftali/beyaz zemin, turuncu ana renk ve tonları,
yuvarlatılmış kartlar, yumuşak gölgeler, sade çizgisel ikonlar ve
kontrollü gradient kullanımı.

Tasarım, paylaşılan QELVORİ mobil ekran konseptinin yerleşimine dayanır; konseptteki
mor renkler yerine turuncu ve tonları kullanılır. Görseldeki
metinler ve örnek veriler gerçek ürün içeriği değil, tasarım örneğidir.
Konseptteki Türkçe metinler uygulamada İngilizce karşılıklarıyla kullanılır
(ör. "Bilgilerim" → "My Knowledge", "Son Notların" → "Recent notes").

## 2.1 Renk paleti

Başlangıç renk tokenları aşağıdaki gibi tanımlanır. Uygulama
geliştirilirken kontrast testleriyle son değerleri doğrulanmalıdır.

  Token             Önerilen renk   Kullanım
  ----------------- --------------- ----------------------------------------------
  `primary`         `#C2410C`       Ana buton, seçili navigasyon, önemli aksiyon
  `primaryDark`     `#7C2D12`       Koyu turuncu alanlar, vurgu
  `primaryLight`    `#FFEDD5`       Seçili chip, açık turuncu yüzey
  `accentSoft`      `#FED7AA`       Dekoratif alanlar, grafikler
  `background`      `#FFF9F5`       Ana sayfa zemini
  `surface`         `#FFFFFF`       Kartlar, dialog ve paneller
  `textPrimary`     `#2A1A12`       Ana metin
  `textSecondary`   `#7A6558`       Yardımcı metin
  `border`          `#F5E1D3`       Kart ve input sınırları
  `success`         `#23865B`       Başarılı durum
  `warning`         `#B7791F`       Uyarı
  `error`           `#C43D55`       Hata

Renkler doğrudan widget'lara dağınık biçimde yazılmamalıdır. `AppColors`
veya `ColorScheme` üzerinden yönetilmelidir.

## 2.2 Tipografi

-   Başlıklar: okunaklı, güçlü ağırlıkta.
-   Gövde: 14--16 px karşılığı.
-   Yardımcı metin: 12--13 px karşılığı.
-   Not içeriği: uzun okumaya uygun satır aralığı.
-   Markdown başlıkları uygulama tipografi hiyerarşisine bağlanmalıdır.

Önerilen font: lisans ve Türkçe karakter desteği kontrol edilerek Inter
veya benzeri sade bir sans-serif font.

## 2.3 Şekil, boşluk ve gölge

-   Kart köşeleri: 16--22 dp.
-   Buton köşeleri: 14--20 dp veya kapsül.
-   Input köşeleri: 14--18 dp.
-   Ana ekran yatay boşlukları: 16--20 dp.
-   Kartlar arası boşluk: 12--16 dp.
-   Gölgeler hafif olmalı; her öğeye yoğun gölge verilmemelidir.
-   Gradient dekoratif ve sınırlı kullanılmalı; metin okunabilirliğini
    azaltmamalıdır.

## 2.4 Bileşen kütüphanesi

Ortak widget'lar `core/theme` ve `shared/widgets` altında tutulmalıdır:

-   `QelvoriPrimaryButton`
-   `QelvoriOutlinedButton`
-   `QelvoriTextField`
-   `QelvoriSearchField`
-   `QelvoriCard`
-   `QelvoriAppBar`
-   `QelvoriBottomNavigation`
-   `QelvoriEmptyState`
-   `QelvoriErrorState`
-   `QelvoriLoadingView`
-   `QelvoriTagChip`
-   `QelvoriNoteCard`
-   `QelvoriFolderCard`
-   `QelvoriAiActionSheet`
-   `QelvoriAiResultPreview`

Bileşenler yalnızca görsel değil, erişilebilirlik davranışlarını da
sağlamalıdır: semantic label, yeterli dokunma alanı, klavye odağı ve
kontrast.

## 2.5 Responsive davranış

Mobil: - Alt navigasyon kullanılabilir. - Tek kolon ağırlıklı düzen. -
Not editörü ekranı tam ekran deneyim sunar.

Tablet: - Navigation rail veya genişletilmiş yan menü
değerlendirilebilir. - Liste ve detay yan yana gösterilebilir.

Web: - Geniş ekranda sol sidebar + içerik + isteğe bağlı detay paneli. -
Kart grid kolon sayısı pencere genişliğine göre değişir. - Hover, klavye
kısayolları ve tarayıcı geri/ileri davranışı ele alınır. - Mobil alt
navigasyonu webde zorunlu olarak aynen kullanmak gerekmez.

------------------------------------------------------------------------

# 3. Bilgi Mimarisi ve Navigasyon

## 3.1 Ana navigasyon

Mobil alt navigasyon için önerilen beş alan:

1.  **Home** --- özet, hızlı erişim, son notlar.
2.  **Knowledge** (My Knowledge) --- tüm notlar, klasörler ve etiketler.
3.  **+** --- yeni not oluşturma.
4.  **Favorites** --- favoriye alınmış notlar.
5.  **Profile** --- hesap, ayarlar ve tercihler.

AI, ayrı bir ana sekme olmak zorunda değildir. Ana sayfada belirgin AI
giriş alanı ve not editöründe bağlama duyarlı AI aksiyonları bulunur.
İleride tam ekran AI çalışma alanı eklenebilir.

## 3.2 Navigasyon haritası

``` text
App
├── Splash
├── Onboarding
├── Auth
│   ├── Login
│   ├── Register
│   ├── ForgotPassword
│   └── GoogleSignIn
└── MainShell
    ├── Home
    │   ├── GlobalSearch
    │   ├── RecentNotes
    │   └── AiAssistant
    ├── Knowledge
    │   ├── AllNotes
    │   ├── Folders
    │   ├── FolderDetail
    │   ├── Tags
    │   ├── TagDetail
    │   └── ArchivedNotes
    ├── Create
    │   ├── NewNote
    │   └── NewFolder
    ├── Favorites
    └── Profile
        ├── Account
        ├── Settings
        ├── AiPreferences
        ├── Notifications
        ├── Security
        └── About
```

Not detay/editör, arama sonucu, AI sohbeti ve araştırma sonucu
gerektiğinde bu ana dallardan route olarak açılır.

------------------------------------------------------------------------

# 4. Ekran Spesifikasyonları

Her ekran şu durumları tasarlamalıdır: ilk yükleme, başarılı veri, boş
veri, hata, çevrimdışı/bağlantı sorunu ve gerektiğinde yetkisiz oturum.

## 4.1 Splash Screen

**Amaç:** Uygulamanın marka kimliğini göstermek ve başlangıç
yönlendirmesini yapmak.

Öğeler: - QELVORİ logosu. - Turuncu/şeftali dalga veya yumuşak gradient. -
Kısa slogan: "Your knowledge, always with you." - Kısa yükleme
göstergesi.

Davranış: - Uygulama ayarları ve oturum durumu kontrol edilir. - Geçerli
oturum varsa ana ekrana, yoksa onboarding veya giriş ekranına gidilir. -
Splash ekranında uzun ağ isteği veya ağır animasyon bekletilmemelidir.

## 4.2 Onboarding

**Amaç:** Ürünün değerini 2--3 kısa adımda anlatmak.

Önerilen sayfalar: 1. Bilgini topla --- not, fikir ve araştırmalar tek
yerde. 2. Düzenle ve keşfet --- Markdown, klasör, etiket ve arama. 3. AI
ile geliştir --- notlarını özetle, açıkla ve dönüştür.

Aksiyonlar: - Get started - Sign in

Onboarding tamamlandı bilgisi yerel uygulama tercihinde tutulabilir.

## 4.3 Login

Alanlar: - E-posta - Şifre - Şifreyi göster/gizle - Giriş Yap - Google
ile devam et - Şifremi unuttum - Kayıt ol

Validasyon: - E-posta biçimi. - Boş şifre kontrolü. - Backend hata
mesajları kullanıcıya güvenli ve anlaşılır biçimde sunulmalı. - Şifre
veya token loglanmamalıdır.

## 4.4 Register

Alanlar: - Ad soyad (backend sözleşmesi destekliyorsa) - E-posta -
Şifre - Şifre tekrarı (istemci tarafı doğrulama) - Kullanım koşulları
onayı (ürün gereksinimi ve hukuki metin hazır olduğunda)

Başarılı kayıt sonrası backend'in tanımladığı akış uygulanır: otomatik
oturum veya login ekranına dönüş. Bu davranış endpoint sözleşmesi
doğrulanmadan varsayılmamalıdır.

## 4.5 Home / Dashboard

**Amaç:** Kullanıcının bilgi alanına hızlı giriş noktası.

Bölümler: - Üst alan: QELVORİ logosu, bildirim/hesap kısayolu. -
Karşılama: "Good morning" gibi zamana bağlı metin; kullanıcı adı varsa
kişiselleştirme. - Global arama alanı. - "AI Asistanına Sor" kartı. -
Son notlar listesi. - Favori veya sık kullanılan klasörler. - Hızlı not
oluşturma butonu.

AI kartı örnek öneri soruları: - "What do I know about Spring Boot?" -
"Summarize my recent notes." - "What did I take notes on this week?"

Bu örnekler gerçek kullanıcı verisi gibi gösterilmemelidir. Kişisel
bilgi sorgusu V2 RAG hazır değilse yalnızca desteklenen kapsamda
çalışmalıdır.

Boş durum: - Henüz not yoksa kısa açıklama ve "Write a note"
aksiyonu. - AI kişisel bilgi özelliği hazır değilse bu özellik pasif
veya "yakında" olarak gösterilmelidir.

## 4.6 Bilgilerim / Knowledge

Sekmeler veya filtreler: - Tümü - Klasörler - Etiketler

Ek kontroller: - Arama - Sıralama - Liste/grid görünümü - Filtre

Not listesi alanları: - Başlık - Kısa içerik önizlemesi - Güncellenme
zamanı - Klasör/etiket bilgisi (varsa) - Favori işareti

Sayfalama backend API destekliyorsa kullanılmalıdır. Sonsuz kaydırma
uygulanırsa tekrar istek, yükleme ve hata durumları yönetilmelidir.

## 4.7 Note Editor / Not Detayı

**Amaç:** Not oluşturma ve düzenlemenin ana çalışma alanı.

Üst bar: - Geri - Başlık - Kaydetme durumu - Favori - Daha fazla menüsü

Düzenleme alanı: - Başlık input'u - Markdown editörü - İsteğe bağlı
preview modu - Markdown toolbar - Seçili metin aksiyonları

Markdown MVP özellikleri: - H1--H3 - Kalın/italik/üstü çizili - Sıralı
ve sırasız liste - Alıntı - Kod bloğu - Bağlantı - Yatay ayraç

Kaydetme: - Kullanıcı yazarken debounce ile autosave. - "Saving…",
"Saved", "Couldn't save · Retry" durumları. - Ağ hatasında yerel taslak
koruma ve yeniden deneme. - Son kaydedilen sürüm ile yerel düzenleme
çakışırsa sessiz veri kaybı olmamalı. - Kullanıcı nottan çıkarken
kaydedilmemiş değişiklik varsa uygun uyarı gösterilmelidir.

Daha fazla menüsü: - Klasöre taşı - Etiket ekle - Favoriye ekle/çıkar -
Arşivle - Sil

Silme işlemi onay istemelidir. Arşiv ve silme aynı işlem değildir.

## 4.8 Seçili Metin AI Menüsü

Kullanıcı editörde metin seçtiğinde bağlama uygun AI menüsü açılır.

MVP operasyonları: - Özetle - Kısa özet - Ana fikri çıkar - Maddelere
dönüştür - Yeniden yaz - Profesyonelleştir - Basitleştir - Genişlet -
Yazmaya devam et - Açıkla - Seçili metne soru sor

İstek içeriği: - Operation - Selected text - Gerekliyse yakın metin
bağlamı - Note ID (backend sözleşmesi gerektiriyorsa)

Seçili metin ve not içeriği kullanıcıya ait veri olduğundan, yalnızca
kullanıcının tetiklediği işlemde backend'e gönderilmelidir.

## 4.9 AI Sonuç Önizleme

AI sonucu doğrudan editöre yazılmaz. Önce ayrı bir preview alanında
gösterilir.

Aksiyonlar: - Ekle: imleç konumuna ekle. - Değiştir: yalnızca seçili
metnin yerine koy. - Kopyala. - Yeniden üret. - Vazgeç.

Kurallar: - Kullanıcının orijinal içeriği onay verilene kadar korunur. -
Replace öncesinde hangi metnin değişeceği açık olmalıdır. - Hata
durumunda mevcut editör içeriği kaybolmamalıdır. - AI sonucu Markdown
olabilir; güvenli biçimde render edilmelidir.

## 4.10 AI Assistant

İki farklı kapsam görsel olarak ayrılmalıdır: - **My Knowledge:**
kullanıcının kendi notları üzerinden cevap. RAG hazır değilse
etkinleştirilmemelidir. - **General AI:** kullanıcının açıkça sorduğu
genel soru; backend'in izin verdiği AI kapsamı.

Sohbet öğeleri: - Kullanıcı mesajı - AI cevabı - Kaynaklar (kişisel not
veya web kaynağı) - Kopyala - Yanıtı nota dönüştür (kullanıcı
onayıyla) - Yeniden dene

AI cevabı kişisel notlardan geliyorsa kaynak notlar gösterilmelidir. Web
araştırması varsa web kaynakları ayrı listelenmelidir.

## 4.11 Folders

Klasör listesi: - Klasör adı - Not sayısı - Renk/ikon (opsiyonel) -
Oluşturma veya güncelleme zamanı

Aksiyonlar: - Klasör oluştur - Yeniden adlandır - Klasörü aç - Klasörü
sil

Klasör silindiğinde içindeki notların davranışı kullanıcıya önceden
açıklanmalıdır. Notlar varsayılan olarak sessizce silinmemelidir.

## 4.12 Search

MVP: - Başlık ve içerik üzerinde klasik metin araması. - Son aramalar
(isteğe bağlı). - Filtre: notlar, klasörler, etiketler. - Sonuçta
eşleşen metin parçası.

V2: - Semantik arama. - Benzer anlamlı içerikler. - İlgili notlar.

Arama kutusu debounce kullanabilir. Eski isteklerin geç gelen yanıtları
yeni sorgunun sonucunu ezmemelidir.

## 4.13 Favorites

-   Favori notların listesi.
-   Favoriden çıkarma.
-   Not detayına geçiş.
-   Boş durum mesajı.

## 4.14 Analytics

Görsel tasarım konseptinde analitik ekranı yer alsa da MVP için kritik
değildir. İlk sürümde yalnızca backend'in güvenilir biçimde
sağlayabildiği basit istatistikler gösterilmelidir: - Toplam not
sayısı - Klasör sayısı - Favori not sayısı - Son dönemde oluşturulan not
sayısı

Kullanıcı etkinliği veya AI kullanım maliyeti gibi veriler backend'de
kayıt altına alınmadan uydurma grafik gösterilmemelidir.

## 4.15 Profile & Settings

Bölümler: - Kullanıcı adı/e-posta - Hesap ayarları - AI tercihleri -
Bildirimler - Güvenlik - Hakkında - Çıkış

AI tercihleri ileride varsayılan dil, cevap uzunluğu ve sağlayıcıya
ilişkin kullanıcıya açık seçenekleri içerebilir. API anahtarı gibi gizli
teknik ayarlar normal kullanıcı profilinde tutulmaz.

------------------------------------------------------------------------

# 5. Flutter Teknik Mimarisi

## 5.1 Önerilen paketler

Paket sürümleri geliştirme başlangıcında pub.dev ve Flutter sürümüyle
uyumluluk açısından kontrol edilip `pubspec.lock` ile sabitlenmelidir.

  -----------------------------------------------------------------------
  Paket                               Amaç
  ----------------------------------- -----------------------------------
  `flutter_riverpod`                  State management ve dependency
                                      injection

  `riverpod_annotation` /             İsteğe bağlı Riverpod code
  `riverpod_generator`                generation

  `dio`                               HTTP istemcisi

  `go_router`                         Route ve navigation

  `freezed`                           Immutable model/state üretimi

  `json_serializable`                 JSON serialization

  `flutter_secure_storage`            Mobilde hassas token saklama

  `shared_preferences`                Hassas olmayan yerel tercihler

  `cached_network_image`              Gerekirse uzaktan görsel cache

  Markdown editor/render paketleri    Markdown yazma ve görüntüleme

  `google_sign_in`                    Google oturum açma

  `intl`                              Tarih, saat ve yerelleştirme

  `logger`                            Geliştirme logları; hassas veri
                                      filtrelenmeli
  -----------------------------------------------------------------------

Markdown editör paketi seçilmeden önce şu kriterler kontrol edilmelidir:
Flutter sürümü uyumu, Android/iOS/web desteği, seçili metin aralığı,
toolbar özelleştirme, Markdown source saklama ve lisans.

## 5.2 Katmanlar

Feature-first + hafif clean architecture önerilir:

-   Presentation: ekranlar, widget'lar, controller/provider.
-   Application: use case ve ekran iş akışları.
-   Domain: entity ve repository sözleşmeleri.
-   Data: DTO, API datasource, repository implementation.

Basit CRUD ekranlarında gereksiz soyutlama yapılmamalı; ancak API
erişimi widget içine yazılmamalıdır.

## 5.3 Önerilen Flutter klasör yapısı

``` text
mobile/
├── android/
├── ios/
├── web/
├── assets/
│   ├── images/
│   ├── icons/
│   └── fonts/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── router.dart
│   │   └── bootstrap.dart
│   ├── core/
│   │   ├── config/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── network/
│   │   │   ├── dio_client.dart
│   │   │   ├── auth_interceptor.dart
│   │   │   └── api_result.dart
│   │   ├── storage/
│   │   ├── theme/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_theme.dart
│   │   │   ├── app_spacing.dart
│   │   │   └── app_typography.dart
│   │   ├── utils/
│   │   └── widgets/
│   ├── shared/
│   │   ├── models/
│   │   └── widgets/
│   └── features/
│       ├── splash/
│       ├── onboarding/
│       ├── auth/
│       │   ├── data/
│       │   ├── domain/
│       │   └── presentation/
│       ├── home/
│       ├── knowledge/
│       ├── notes/
│       ├── editor/
│       ├── folders/
│       ├── tags/
│       ├── favorites/
│       ├── search/
│       ├── ai/
│       ├── analytics/
│       └── profile/
└── test/
```

Her feature kendi içinde ihtiyaç duyduğu katmanlara ayrılır. İlk günden
tüm klasörleri boş dosyalarla doldurmak yerine, özellik geliştirilirken
oluşturmak tercih edilir.

## 5.4 State management kuralları

Riverpod kullanılır.

Örnek provider sorumlulukları: - `authStateProvider` -
`currentUserProvider` - `notesListProvider` -
`noteDetailProvider(noteId)` - `foldersProvider` - `favoritesProvider` -
`searchResultsProvider(query)` - `aiRequestControllerProvider`

Kurallar: 1. Widget yalnızca state'i gösterir ve kullanıcı aksiyonunu
iletir. 2. HTTP çağrısı provider/controller veya repository üzerinden
yapılır. 3. Loading, data, error durumları açıkça modellenir. 4. Form
state'i ile sunucudan gelen kalıcı veri birbirinden ayrılır. 5. Ekran
kapandığında gereksiz istekler iptal edilebiliyorsa iptal edilir. 6.
Aynı veri için birden fazla bağımsız cache kaynağı oluşturulmaz.

## 5.5 Routing

`go_router` ile: - Auth guard. - Oturum gerektiren sayfalar. - Deep
link'e uygun route isimleri. - Web URL'lerinin anlamlı olması. - Login
sonrası hedef sayfaya geri dönme.

Uygulamadaki route'lar: - `/login` - `/register` - `/home` -
`/knowledge` - `/favorites` - `/profile` (alt menü sekmeleri) -
`/note/new` - `/note/:id` - `/folder/:id` - `/tag/:id` - `/archive` -
`/trash` - `/search`. AI asistanı eklendiğinde `/assistant`.

Route parametreleri hassas içerik veya token taşımamalıdır.

------------------------------------------------------------------------

# 6. Backend Entegrasyonu

## 6.1 İletişim akışı

``` text
Flutter UI
   ↓
Riverpod Controller / Provider
   ↓
Repository
   ↓
Dio API Client
   ↓ HTTPS / JSON
Spring Boot REST API
   ↓
Service / Domain
   ↓
PostgreSQL
```

AI isteğinde:

``` text
Flutter
   ↓
Spring Boot AI endpoint
   ↓
AI orchestration / provider abstraction
   ↓
AI sağlayıcısı (Groq, Gemini; OpenAI uyumlu API)
   ↓
Spring Boot response
   ↓
Flutter preview
```

AI sağlayıcı anahtarları kesinlikle Flutter içine konulmaz; yalnızca
backend ortam değişkenlerinde durur.

## 6.2 Base URL yapılandırması

Base URL tek bir yerde ve environment bazında yönetilmelidir.

Örnek: - Android emulator: `http://10.0.2.2:8080` - iOS simulator:
`http://127.0.0.1:8080` - Fiziksel cihaz: geliştirme bilgisayarının
yerel ağ IP adresi (aynı ağ ve firewall koşulları sağlanmalıdır). -
Production: HTTPS alan adı.

Bu adresler örnektir; mevcut backend portu ve ağ yapılandırması kontrol
edilmelidir. Production'da HTTP kullanılmamalıdır.

## 6.3 API sözleşmesi

Mevcut projede Swagger UI ve `AuthController` ile not endpoint'leri
üzerinde çalışıldığı görülmüştür. Ekran görüntüsünde şu yollar
görünmektedir: - `POST /api/v1/auth/register` -
`POST /api/v1/auth/login` - `POST /api/v1/auth/refresh` -
`POST /api/v1/notes` - `GET /api/v1/notes`

Bunlar ekran görüntüsünden görülen yollar olup request/response
alanları, güvenlik gereksinimleri, pagination biçimi ve hata sözleşmesi
mevcut Swagger/OpenAPI çıktısından doğrulanmalıdır. Bu doküman,
doğrulanmamış endpoint'ler için kesin DTO tanımlamaz.

Flutter geliştirmeden önce `docs/API.md` içine gerçek OpenAPI sözleşmesi
yazılmalıdır.

## 6.4 Flutter tarafında önerilen API grupları

Aşağıdaki liste hedeflenen mobil entegrasyon gruplarıdır; endpoint
isimleri backend'de mevcut değilse önce backend ile
kararlaştırılmalıdır.

  API grubu   İstemci sorumluluğu
  ----------- --------------------------------------------------
  Auth        Register, login, refresh, logout, me
  Notes       Listeleme, detay, oluşturma, güncelleme, silme
  Folders     Klasör CRUD
  Tags        Etiket CRUD ve not-etiket ilişkisi
  Favorites   Favori ekleme/çıkarma/listeleme
  Archive     Arşivleme ve geri alma
  Search      Klasik arama
  AI          Seçili metin ve mevcut not kapsamındaki işlemler
  Knowledge   V2 semantik arama ve RAG
  Research    V2.5 web araştırması

## 6.5 Hata yönetimi

İstemci en az şu durumları ayırt etmelidir: - Validation error -
Unauthorized - Forbidden - Not found - Conflict - Rate limited - Server
error - Network timeout - No internet connection - Unknown error

Backend'in hata JSON biçimi incelenip tek bir `ApiException`/`Failure`
modeline dönüştürülmelidir. Kullanıcıya stack trace veya iç sistem
detayları gösterilmemelidir.

## 6.6 Token ve oturum güvenliği

-   Access token kısa ömürlü olmalıdır.
-   Refresh token yenileme/iptal akışı backend sözleşmesine uygun
    olmalıdır.
-   Mobilde token güvenli depolamada saklanmalıdır.
-   Web token stratejisi ayrı tehdit modeliyle belirlenmelidir.
-   Refresh isteği eşzamanlı olarak birden fazla kez tetiklenmemelidir.
-   Refresh başarısızsa kullanıcı güvenli biçimde login ekranına
    yönlendirilmelidir.
-   Token hiçbir log veya analytics event'ine yazılmamalıdır.

------------------------------------------------------------------------

# 7. Veri Modelleri ve İstemci DTO Yaklaşımı

Flutter modelleri backend DTO'larıyla birebir aynı olmak zorunda
değildir; ancak API dönüşümleri tek bir data katmanında yapılmalıdır.

Önerilen istemci modelleri:

## 7.1 User

-   `id`
-   `name`
-   `email`
-   `avatarUrl` (backend destekliyorsa)
-   `createdAt`

## 7.2 Note

-   `id`
-   `title`
-   `content` (Markdown source)
-   `folderId` (nullable)
-   `tagIds`
-   `isFavorite`
-   `isArchived`
-   `createdAt`
-   `updatedAt`
-   `version` (backend destekliyorsa)

## 7.3 Folder

-   `id`
-   `name`
-   `color` (backend destekliyorsa)
-   `noteCount` (hesaplanan veya API'den gelen)
-   `createdAt`
-   `updatedAt`

## 7.4 Tag

-   `id`
-   `name`
-   `color` (backend destekliyorsa)

## 7.5 AiRequest --- hedef model

-   `scope`: `SELECTED_TEXT`, `CURRENT_NOTE`, `MY_KNOWLEDGE`, `GENERAL`
-   `operation`: ör. `SUMMARIZE`, `REWRITE`, `EXPLAIN`
-   `inputText`
-   `noteId` (gerekiyorsa)
-   `selectedText` (gerekiyorsa)
-   `options` (yalnızca backend sözleşmesi tanımlarsa)

## 7.6 AiResponse --- hedef model

-   `requestId`
-   `content`
-   `provider` (kullanıcıya gösterilmesi gerekiyorsa)
-   `usage` (token/maliyet alanları backend destekliyorsa)
-   `sources`
-   `createdAt`

Bu modeller hedef domain taslağıdır; backend'in mevcut alan adlarıyla
eşleştirme yapılmadan doğrudan JSON sözleşmesi kabul edilmemelidir.

------------------------------------------------------------------------

# 8. AI Deneyimi ve Kullanıcı Onayı

## 8.1 AI kapsamları

  -----------------------------------------------------------------------
  Scope                               Gönderilecek bağlam
  ----------------------------------- -----------------------------------
  Selected Text                       Seçili metin ve gerekliyse yakın
                                      bağlam

  Current Note                        Kullanıcının açıkça açtığı mevcut
                                      not

  My Knowledge                        İlgili kişisel not parçaları; RAG
                                      hazır olduğunda

  General                             Kullanıcının açıkça yazdığı genel
                                      soru

  My Knowledge + Web                  Kişisel bilgi ve web kaynakları
                                      ayrı kaynak gruplarıyla; V2.5
  -----------------------------------------------------------------------

Her istekte mümkün olan en az gerekli context gönderilmelidir.

## 8.2 AI işlemleri

MVP: - Summarize - Short Summary - Extract Main Idea - Bullet Points -
Rewrite - Professional Rewrite - Simplify - Expand - Continue Writing -
Explain - Ask

Daha sonraki sürümler: - Compare Notes - Combine Notes - Knowledge
Synthesis - Related Notes - Web Research

## 8.3 AI sonuç akışı

``` text
User selects operation
        ↓
Flutter sends scoped request
        ↓
Backend validates ownership and scope
        ↓
AI provider generates result
        ↓
Flutter displays preview
        ↓
User chooses Insert / Replace / Copy / Regenerate / Cancel
        ↓
Editor updates only after explicit approval
        ↓
Autosave persists approved content
```

## 8.4 AI güvenlik kuralları

-   Not içeriği güvenilmeyen veri olarak değerlendirilmelidir; sistem
    talimatı gibi çalıştırılmamalıdır.
-   Prompt injection testleri yapılmalıdır.
-   Kullanıcı A'nın notu kullanıcı B'nin retrieval sonucuna
    karışmamalıdır.
-   AI endpoint'leri rate limit ve kullanım sınırına sahip olmalıdır.
-   AI isteği yalnızca yetkili kullanıcının erişebildiği içerikle
    hazırlanmalıdır.
-   Kişisel kaynak ve web kaynağı ayrı gösterilmelidir.
-   AI cevabı kaynakta olmayan bilgiyi kesin biçimde kullanıcı notuna
    atfetmemelidir.

------------------------------------------------------------------------

# 9. Yerel Durum, Çevrimdışı ve Autosave

MVP için tam çevrimdışı senkronizasyon zorunlu değildir; ancak editörün
yazılan metni ağ hatasında kaybetmemesi gerekir.

Önerilen davranış: 1. Kullanıcı metni düzenler. 2. Değişiklik geçici
yerel state'te tutulur. 3. Debounce sonrası backend'e kaydetme isteği
gönderilir. 4. Başarılı yanıt sonrası kaydedildi durumu gösterilir. 5.
Hata durumunda taslak korunur ve yeniden deneme sunulur.

Yerel taslakların kalıcı saklanması kararlaştırılırsa hassasiyet,
kullanıcı hesabı değişimi ve logout temizliği düşünülmelidir. Bir
hesaptan diğerine geçerken önceki kullanıcının yerel notu yeni
kullanıcıya gösterilmemelidir.

------------------------------------------------------------------------

# 10. Erişilebilirlik, Yerelleştirme ve Kullanılabilirlik

-   Arayüz dili İngilizcedir; mimari başka dilleri eklemeyi
    kolaylaştırmalıdır.
-   Tarih/saat `intl` ile locale bazlı biçimlendirilmelidir.
-   Tüm kullanıcıya görünen metinler tek yerde localization kaynaklarına
    taşınmalıdır.
-   Dinamik font boyutları desteklenmelidir.
-   Ekran okuyucu etiketleri eklenmelidir.
-   Renk tek başına durum anlatmamalıdır.
-   Dokunma alanları rahat kullanılabilir boyutta olmalıdır.
-   Uzun notlarda kaydırma performansı test edilmelidir.
-   Webde tab/keyboard focus sırası kontrol edilmelidir.

------------------------------------------------------------------------

# 11. Test Stratejisi

## 11.1 Unit test

-   Model JSON dönüşümleri
-   Validator'lar
-   Repository mapping
-   Use case/controller logic
-   Tarih ve sıralama yardımcıları
-   AI preview insert/replace mantığı

## 11.2 Widget test

-   Login formu
-   Register formu
-   Dashboard
-   Note card
-   Empty/loading/error state
-   Note editor
-   AI preview
-   Navigation

## 11.3 Integration test

-   Register/login akışı
-   Token refresh
-   Not oluşturma ve tekrar açma
-   Not düzenleme ve silme
-   Klasöre taşıma
-   Favori/arşiv
-   Arama
-   AI isteği ve kullanıcı onayı

## 11.4 Platform testleri

-   Android emulator
-   iOS simulator
-   En az bir fiziksel cihaz
-   Chrome/desktop web
-   Dar ve geniş ekran
-   Ağ kesintisi
-   Süresi dolmuş oturum

## 11.5 Kritik güvenlik testleri

-   Kullanıcılar arası veri izolasyonu.
-   Başka kullanıcının note ID'sine erişimin reddedilmesi.
-   Refresh token iptali.
-   Hassas verilerin loglanmaması.
-   Prompt injection.
-   AI kaynaklarının doğru kullanıcıya ait olması.

------------------------------------------------------------------------

# 12. Geliştirme Yol Haritası ve Güncel Durum

`[x]` tamamlandı, `[ ]` bekliyor.

## Faz 0 --- Mevcut projeyi tanıma

-   [x] Backend build ve testleri (JUnit 5 + Testcontainers, CI'da çalışıyor)
-   [x] Endpoint listesi (Swagger UI ve README'de belgeli)
-   [x] Auth ve Notes DTO'ları doğrulandı
-   [x] PostgreSQL 17 ve Flyway migration'ları (V1--V7)
-   [ ] `docs/API.md` ve `docs/STATUS.md`

## Faz 1 --- Flutter Foundation

-   [x] `mobile/` altında Flutter projesi (Android, iOS, Web)
-   [x] Riverpod, Dio, go_router
-   [x] Tema ve renk tokenları
-   [x] API base URL yapılandırması (`--dart-define`)
-   [x] Ortak loading/error/empty bileşenleri
-   [ ] Geniş ekran (web/tablet) için responsive shell

## Faz 2 --- Authentication

-   [x] Login ve Register
-   [x] Güvenli token saklama, refresh, logout, auth guard
-   [ ] Kayıtta şifre tekrarı
-   [ ] Google ile giriş
-   [ ] Şifremi unuttum

## Faz 3 --- Knowledge UI ve Note CRUD

-   [x] Dashboard (Home)
-   [x] My Knowledge (klasörler, etiketler, tüm notlar)
-   [x] Not oluşturma, açma, güncelleme, çöp kutusuna taşıma, geri alma

## Faz 4 --- Markdown Editor ve Organization

-   [x] Markdown source saklama, edit/preview
-   [x] Autosave ve yeniden deneme
-   [x] Klasör, etiket, favori, arşiv, çöp kutusu
-   [ ] Markdown toolbar
-   [ ] Çıkarken kaydedilmemiş değişiklik uyarısı ve kalıcı yerel taslak

## Faz 5 --- Search

-   [x] Global arama, debounce, sonuç vurgulama, boş/hata durumları
-   [ ] Notlar/klasörler/etiketler filtresi

## Faz 6 --- AI Foundation ve MVP AI

-   [x] 11 AI işlemi, seçili metin ve mevcut not kapsamları
-   [x] Önizleme: Insert / Replace / Copy / Regenerate / Cancel
-   [x] Kullanıcı başına günlük ve dakikalık limit
-   [ ] AI geçmişi

## Faz 7 --- V2 Kişisel Bilgi Motoru

-   [ ] "My Knowledge" asistanı: notlardan cevap ve kaynak not kartları
-   [ ] Semantik arama, ilgili notlar, karşılaştırma ve birleştirme

## Faz 8 --- V2.5 Web Research

-   [ ] Web araştırması, kaynak atıfları, araştırma oturumları

## Faz 9 --- V3 ve Ürünleştirme

-   [x] Ücretsiz yayın hazırlığı (Docker, Render, Neon)
-   [ ] Splash ve onboarding
-   [ ] Analytics (yalnızca gerçek sayılar)
-   [ ] Profil ayarları ve AI tercihleri
-   [ ] Ekler, OCR, import/export, sürüm geçmişi, knowledge graph
-   [ ] Google Play ve App Store yayını

------------------------------------------------------------------------

# 13. Sıradaki İşler

1.  Kolay eksikler: renk tokenlarını bu dokümana uydurma, şifre tekrarı,
    splash/onboarding, kaydedilmemiş değişiklik uyarısı, arama
    filtreleri, basit analytics.
2.  "My Knowledge" asistanı (RAG): kullanıcının yalnızca kendi
    notlarından cevap veren, kaynak notları gösteren asistan.

------------------------------------------------------------------------

# 14. Geliştirme Kuralları

Her görevde şu kurallar uygulanır:

1.  Önce ilgili dosyaları ve mevcut mimariyi oku.
2.  Var olan kodu veya endpoint'i incelemeden yeniden oluşturma.
3.  Büyük değişiklikten önce kısa plan sun.
4.  İlgisiz dosyaları değiştirme.
5.  API alanı veya endpoint uydurma; Swagger/OpenAPI'den doğrula.
6.  Backend sözleşmesi eksikse varsayımı açıkça yaz.
7.  Secret, API key veya gerçek kullanıcı verisini repoya ekleme.
8.  Her görev sonunda format, analyze, test ve build sonuçlarını bildir.
9.  Tamamlanmayan işleri tamamlandı olarak işaretleme.
10. Bu dokümanda değişiklik gerekiyorsa gerekçesini ve etkisini açıkla.

------------------------------------------------------------------------

# 15. Definition of Done --- Bir Özellik Ne Zaman Tamamdır?

Bir özellik ancak aşağıdaki maddeler uygunsa tamamlanmış sayılır:

-   [ ] Dokümandaki davranış karşılanıyor.
-   [ ] Tasarım sistemiyle tutarlı.
-   [ ] Loading, empty, error ve success durumları var.
-   [ ] API entegrasyonu gerçek sözleşmeyle uyumlu.
-   [ ] Hata mesajları kullanıcıya anlaşılır.
-   [ ] Yetkilendirme ve kullanıcı veri izolasyonu korunuyor.
-   [ ] Gerekli unit/widget/integration testleri yazılmış.
-   [ ] `flutter analyze` başarılı.
-   [ ] İlgili platform build'i başarılı.
-   [ ] Kullanıcı verisi kaybolmuyor.
-   [ ] Dokümantasyon gerekiyorsa güncellendi.

------------------------------------------------------------------------

# 16. Kararlar ve Açık Konular

Verilen kararlar:

1.  Flutter projesi `mobile/` altında; Flutter 3.47, Dart 3.13.
2.  Backend: Java 25, Spring Boot 4.0, paket kökü `com.qelvori`.
3.  Auth ve Notes sözleşmesi Swagger UI'da ve README'de belgeli; listeler
    `content`, `page`, `size`, `totalElements`, `totalPages`, `last`
    alanlı sayfalarla döner.
4.  AI endpoint'i mevcut: `POST /api/v1/ai/execute`. Sağlayıcılar sırayla
    denenir (Gemini, Groq); ikisi de ücretsiz katmanla kullanılır.
5.  Markdown görüntüleme için `markdown_widget`; düzenleme düz metin
    alanında Markdown kaynağı olarak yapılır.
6.  Arayüz dili İngilizce.

Açık konular:

1.  Google ile giriş için backend doğrulaması.
2.  Şifre sıfırlama için e-posta servisi.
3.  Web'de token saklama stratejisi (şu an `flutter_secure_storage`).
4.  RAG için embedding sağlayıcısı ve pgvector kurulumu.
5.  Redis'in hangi ihtiyaçta ekleneceği.

------------------------------------------------------------------------

# 17. İlgili Dokümanlar

Önerilen dokümantasyon seti:

``` text
docs/
├── PROJECT_SPEC.md
├── FLUTTER_SPEC.md
├── DESIGN_SYSTEM.md
├── API.md
├── ARCHITECTURE.md
├── DATABASE.md
├── AI_WORKFLOWS.md
├── DEVELOPMENT_STATUS.md
└── ADR/
    ├── 0001-flutter-client.md
    ├── 0002-state-management-riverpod.md
    └── 0003-ai-provider-abstraction.md
```

-   `PROJECT_SPEC.md`: Ürünün genel ve backend dahil ana spesifikasyonu.
-   `FLUTTER_SPEC.md`: Bu doküman; Flutter ekranları, UI/UX ve
    istemci mimarisi.
-   `API.md`: Backend'in doğrulanmış endpoint sözleşmesi.
-   `ARCHITECTURE.md`: Sistem bileşenleri ve aralarındaki iletişim.
-   `DATABASE.md`: Gerçek backend entity ve migration'ları.
-   `AI_WORKFLOWS.md`: AI kapsamları, prompt/context ve kaynak akışları.
-   `DEVELOPMENT_STATUS.md`: Tamamlanan, devam eden ve bekleyen işler.
-   `ADR/`: Önemli teknik kararların gerekçeleri.

------------------------------------------------------------------------

# 18. Nihai Ürün Hedefi

QELVORİ'nin Flutter uygulaması, kullanıcının notlarını yalnızca
sakladığı bir arayüz değil; kişisel bilgi alanını oluşturduğu,
düzenlediği, aradığı ve AI yardımıyla geliştirdiği güvenilir bir çalışma
alanı olmalıdır.

İlk hedef, kusursuz bir AI platformu yapmak değil; sağlam bir mobil/web
temel üzerinde güvenilir not deneyimini tamamlamaktır.

Önce: **Giriş → Not oluşturma → Düzenleme → Kaydetme → Listeleme →
Arama**

Sonra: **Seçili metin AI → Mevcut not AI → Kullanıcı onaylı sonuç**

Ardından: **Kişisel bilgi arama → RAG → Web araştırması → Gelişmiş bilgi
sentezi**

Bu sıra, QELVORİ'nin her aşamada çalışan ve test edilebilir bir ürün
olarak büyümesini sağlar.
