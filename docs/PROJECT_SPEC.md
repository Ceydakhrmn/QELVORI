# QELVORİ
## AI Destekli Kişisel Bilgi Yönetimi, Not ve Araştırma Asistanı

Doküman sürümü: 2.0
Durum: Geliştirme öncesi teknik şartname
Platformlar: Mobil + Web

---

# 1. Proje Tanımı

QELVORİ, kullanıcının kişisel bilgilerini, notlarını, araştırmalarını ve belgelerini tek bir yerde toplamasını; bu içerikleri yapay zekâ yardımıyla düzenlemesini, özetlemesini, analiz etmesini ve içeriklerinden sorularına yanıt almasını sağlayan bir bilgi yönetimi uygulamasıdır.

Uygulama yalnızca bir not defteri olmayacaktır. Notlar ve belgeler arasında bağlantı kurabilen, kaynak göstererek web araştırması yapabilen ve kullanıcının kendi bilgi arşivinden yanıt üretebilen bir kişisel bilgi asistanı olacaktır.

## 1.1. Temel ilkeler

- Kullanıcı verilerinin güvenliği ve gizliliği.
- Mobil ve web deneyimlerinin tutarlı olması.
- Yapay zekâ sağlayıcısından bağımsız bir mimari.
- Kaynaklandırılmış ve doğrulanabilir araştırma sonuçları.
- Aşamalı geliştirme ve test edilebilir kod.
- Yeni özelliklerin mevcut sistemi bozmadan eklenebilmesi.
- İlk sürümde gereksiz mikroservis karmaşıklığından kaçınılması.

# 2. Teknoloji Yığını

## 2.1. Mobil ve web istemcisi

- Flutter
- Dart
- Material 3 tabanlı, özelleştirilebilir tasarım sistemi
- Responsive web arayüzü
- Mobil ve web için ortak iş mantığı
- REST API üzerinden backend iletişimi
- Güvenli oturum yönetimi
- Türkçe ve İngilizce dil desteğine uygun yapı

Flutter Web, masaüstü tarayıcılarındaki kullanım için de optimize edilecektir. İleride ihtiyaç oluşursa ayrı bir web istemcisi değerlendirilebilir.

## 2.2. Backend

- Java
- Spring Boot
- Spring Web
- Spring Security
- Spring Data JPA
- Jakarta Bean Validation
- PostgreSQL
- Flyway veritabanı migrasyonları
- OpenAPI/Swagger
- Maven
- JUnit 5 ve Mockito
- Testcontainers ile entegrasyon testleri

Java sürümü, geliştirme başlangıcında seçilecek kararlı LTS sürümüyle sabitlenecektir. Spring Boot ve Java sürümleri birbiriyle uyumlu seçilecektir.

## 2.3. Altyapı

- Docker
- Docker Compose
- PostgreSQL
- Ortam değişkenleriyle yapılandırma
- Git ve GitHub
- CI/CD için GitHub Actions
- Merkezi uygulama logları ve sağlık kontrolleri

Redis ilk sürüm için zorunlu değildir. Önbellek, rate limiting veya asenkron işler gerçekten ihtiyaç hâline geldiğinde eklenebilir.

# 3. Mimari

Başlangıçta modüler monolit mimarisi kullanılacaktır. Backend tek bir Spring Boot uygulaması olarak çalışacak ancak işlevler mantıksal modüllere ayrılacaktır.

## 3.1. Ana bileşenler

1. Flutter mobil uygulaması
2. Flutter Web uygulaması
3. Spring Boot REST API
4. PostgreSQL veritabanı
5. Kimlik doğrulama ve yetkilendirme katmanı
6. Yapay zekâ sağlayıcı katmanı
7. Doküman işleme ve arama katmanı
8. Web araştırma entegrasyonu
9. Dosya depolama katmanı
10. Loglama, izleme ve hata yönetimi

## 3.2. Katmanlar

- Presentation: REST controller sınıfları
- Application: servisler ve kullanım senaryoları
- Domain: temel iş kuralları ve modeller
- Infrastructure: JPA, dış servisler, AI sağlayıcıları ve depolama
- Security: kimlik doğrulama, yetkilendirme ve güvenlik politikaları

Controller sınıfları iş mantığını doğrudan içermeyecektir. DTO ile Entity ayrımı korunacaktır.

# 4. Kimlik Doğrulama ve Kullanıcı Yönetimi

## 4.1. Giriş yöntemleri

- E-posta ve parola ile kayıt
- E-posta ve parola ile giriş
- Google ile giriş
- E-posta doğrulama
- Parola sıfırlama
- Güvenli çıkış
- Kullanıcı hesabını silme
- Kullanıcı profilini düzenleme

Google girişi backend tarafından doğrulanacaktır. İstemciden gelen kullanıcı bilgileri tek başına güvenilir kabul edilmeyecektir.

## 4.2. Güvenlik kuralları

- Parolalar açık metin olarak saklanmayacaktır.
- Parolalar güvenli bir parola hash algoritmasıyla saklanacaktır.
- Token ve oturum yönetimi güvenli şekilde tasarlanacaktır.
- Gizli anahtarlar kaynak koduna yazılmayacaktır.
- Kullanıcılar yalnızca yetkili oldukları kayıtlara erişebilecektir.
- Erişim kontrolü her ilgili API isteğinde backend tarafından yapılacaktır.
- Giriş ve parola sıfırlama uç noktalarında rate limiting uygulanacaktır.
- Hata mesajları kullanıcı veya sistem bilgilerini gereksiz yere açığa çıkarmayacaktır.

# 5. Not Yönetimi

## 5.1. Temel özellikler

- Not oluşturma, görüntüleme, düzenleme ve silme
- Markdown içerik desteği
- Başlık ve içerik araması
- Etiket ekleme ve kaldırma
- Notları favorilere ekleme
- Arşivleme
- Çöp kutusu ve geri yükleme
- Oluşturulma ve güncellenme tarihleri
- Son düzenlenen notlar
- Sayfalama ve sıralama
- Otomatik kaydetme
- Düzenleme sırasında kaydedilmemiş değişiklik uyarısı

## 5.2. Not içeriği

Notlar başlık, Markdown içerik, sahip, etiketler, durum ve zaman damgalarıyla tutulacaktır.

İlk sürümde Markdown metni esas alınacaktır. Akıllı zaman blokları (`:::context[morning]` … `:::`) bu metnin içinde durur; uygulama okuma modunda yalnızca o anki saate ve güne uyan blokları açar (ayrıntı: `DESIGN_SYSTEM.md` 5.7). Yazma Röntgeni ise yalnızca cihazda tutulan satır bazlı yazma ölçüleridir (duraksama, silme, yeniden yazma); sunucuya gönderilmez, not kalıcı silinince silinir. Zengin metin editörü ve gerçek zamanlı ortak düzenleme sonraki aşamalara bırakılabilir.

# 6. Klasörler, Etiketler ve Bilgi Organizasyonu

- Kullanıcıya ait klasörler
- İç içe klasör yapısı için uygun tasarım
- Bir nota birden fazla etiket ekleyebilme
- Etikete göre filtreleme
- Klasör taşıma
- Notları klasörler arasında taşıma
- Favoriler ve arşiv görünümleri

Klasör ve etiketlerin kullanıcılar arasında yanlışlıkla paylaşılmaması sağlanacaktır.

# 7. Yapay Zekâ Özellikleri

## 7.1. İlk sürüm özellikleri

- Uzun metni özetleme
- Notlardan önemli maddeleri çıkarma
- Metni yeniden yazma
- Yazım ve anlatım iyileştirme
- Başlık önerileri
- Soru-cevap
- İçerik taslağı oluşturma
- Notları temel alarak yanıt üretme
- Araştırma sonuçlarını özetleme
- Kaynakları ve belirsizlikleri belirtme

Yapay zekâ yanıtları kesin gerçek olarak sunulmayacaktır. Gerektiğinde kullanıcıya doğrulama yapması gerektiği bildirilecektir.

## 7.2. Sağlayıcıdan bağımsız AI mimarisi

AI ücretsiz katmanı olan sağlayıcılarla çalışır: önce Gemini, ulaşılamazsa Groq denenir. İkisi de OpenAI uyumlu API sunduğu için uygulama kodu tek bir sağlayıcının SDK'sına bağımlı değildir; aynı biçimdeki başka bir servis (OpenAI, Ollama vb.) yalnızca ayarla eklenebilir.

Önerilen arayüz:

- AiProvider
- AiChatService
- AiSummaryService
- AiEmbeddingService
- AiProviderFactory
- OpenAiProvider
- MockAiProvider

Gelecekte başka sağlayıcılar aynı arayüzleri uygulayarak sisteme eklenebilecektir.

Model adı, token sınırları ve sağlayıcı ayarları konfigürasyondan yönetilecektir. API anahtarları yalnızca backend tarafında tutulacaktır.

## 7.3. AI istek akışı

1. Kullanıcı istemciden bir işlem başlatır.
2. Backend kimlik doğrulama ve yetki kontrolü yapar.
3. Girdi doğrulanır ve kullanım limitleri kontrol edilir.
4. Gerekli notlar veya belgeler seçilir.
5. İstek uygun AI servisine aktarılır.
6. Sağlayıcı yanıtı alınır ve hata durumları yönetilir.
7. Kaynak bilgileriyle birlikte sonuç istemciye döndürülür.
8. İsteğe bağlı kullanım kaydı ve maliyet metrikleri saklanır.

# 8. Kişisel Bilgi Arşivinde Soru-Cevap (RAG)

RAG, kullanıcının kendi not ve belgelerinden ilgili parçaları bulup yapay zekâya bağlam olarak sunma yaklaşımıdır.

## 8.1. İş akışı

1. Not veya belge kaydedilir.
2. İçerik uygun parçalara ayrılır.
3. Parçalar için embedding oluşturulur.
4. Parçalar kullanıcı ve kaynak kayıtlarıyla ilişkilendirilir.
5. Soru geldiğinde ilgili içerikler aranır.
6. Erişim kontrolünden geçmiş ilgili parçalar modele bağlam olarak verilir.
7. Yanıt, mümkünse ilgili not veya belge referanslarıyla döndürülür.

## 8.2. Aşamalı uygulama

İlk sürümde PostgreSQL tam metin araması kullanılabilir. Semantik arama için pgvector gibi bir eklenti daha sonra eklenebilir.

Vektör araması eklendiğinde kullanıcı izolasyonu, silinen içeriklerin indekslerden kaldırılması ve kaynak güncellemelerinin yeniden indekslenmesi test edilmelidir.

# 9. Web Araştırması

Web araştırması ürün kapsamına dahildir.

## 9.1. Özellikler

- Kullanıcının araştırma sorusunu alma
- Web arama servisi üzerinden sonuçları bulma
- İlgili sayfaları analiz etme
- Birden fazla kaynaktan bilgi derleme
- Kaynak başlığı, URL ve erişim tarihini saklama
- Sonuçları kaynak bağlantılarıyla sunma
- Araştırmayı not olarak kaydetme
- Araştırma sonuçlarını yeniden açabilme

## 9.2. Araştırma iş akışı

1. Kullanıcı bir araştırma sorusu girer.
2. Backend isteği doğrular.
3. Yapılandırılmış web arama sağlayıcısı sonuçları döndürür.
4. İzin verilen sayfalardan içerik alınır.
5. İlgili içerikler temizlenir ve sınırlandırılır.
6. AI servisi kaynaklara dayalı bir özet üretir.
7. Yanıt kaynak URL'leriyle birlikte kullanıcıya sunulur.
8. Kullanıcı isterse araştırmayı not olarak kaydeder.

## 9.3. Web araştırması güvenliği

- Web sayfalarının içeriği güvenilmeyen veri kabul edilecektir.
- Sayfalardaki prompt injection talimatları sistem talimatı olarak uygulanmayacaktır.
- SSRF, iç ağ adreslerine erişim ve tehlikeli URL yönlendirmelerine karşı koruma uygulanacaktır.
- İstek süreleri, içerik boyutları ve kaynak sayısı sınırlandırılacaktır.
- Telif ve kullanım koşulları gözetilecektir.
- Arama sağlayıcısı bir arayüz arkasında tutulacaktır.
- Web araştırması için kullanılacak arama API'si geliştirme aşamasında seçilecektir.

# 10. Dosya ve Belge Yönetimi

İleri aşamada aşağıdaki özellikler eklenebilir:

- PDF ve metin dosyası yükleme
- Dosya boyutu ve tür kontrolü
- Belge metnini çıkarma
- Belgeleri arşivleme
- Belge içeriğinde arama
- Belgeden özet oluşturma
- Belgeyi RAG indeksine dahil etme

Dosyalar için depolama sağlayıcısı arayüzü kullanılacaktır. İlk geliştirme ortamında yerel veya Docker volume depolaması, üretimde ise uygun nesne depolama hizmeti değerlendirilebilir.

Dosya yüklemeleri zararlı içerik, boyut ve tür kontrollerinden geçirilecektir.

# 11. Ekranlar

## 11.1. Kimlik doğrulama

- Açılış ekranı
- Kayıt
- Giriş
- Google ile giriş
- E-posta doğrulama
- Parola sıfırlama

## 11.2. Ana uygulama

- Ana sayfa / dashboard
- Tüm notlar
- Not oluşturma ve düzenleme
- Not detay sayfası
- Klasörler
- Etiketler
- Favoriler
- Arşiv
- Çöp kutusu
- Arama sonuçları
- AI sohbeti
- AI özetleme ekranı
- Web araştırması
- Araştırma detayları ve kaynaklar
- Profil ve ayarlar
- Dil ve tema ayarları
- Hesap güvenliği
- Kullanım ve AI limitleri

## 11.3. Tasarım ilkeleri

- Sade, modern ve okunabilir arayüz
- Mobil öncelikli kullanım
- Web ekranlarında verimli geniş alan kullanımı
- Erişilebilir renk kontrastları
- Açık ve koyu tema için uygun altyapı
- Yükleme, boş durum, hata ve başarı durumlarının tasarlanması
- Kritik işlemlerde onay ekranları

# 12. Temel Veri Modeli

Tüm ana tablolarda uygun birincil anahtarlar, oluşturulma ve güncellenme tarihleri kullanılacaktır. Zaman bilgileri UTC olarak saklanıp kullanıcıya yerel saat diliminde gösterilebilir.

## 12.1. User

- id
- email
- passwordHash (Google ile kayıtlı kullanıcılarda boş olabilir)
- displayName
- avatarUrl
- authProvider
- emailVerified
- preferredLanguage
- createdAt
- updatedAt
- deletedAt (gerekiyorsa)

## 12.2. Note

- id
- userId
- folderId (nullable)
- title
- contentMarkdown
- isFavorite
- isArchived
- createdAt
- updatedAt
- deletedAt

## 12.3. Folder

- id
- userId
- parentFolderId (nullable)
- name
- createdAt
- updatedAt

## 12.4. Tag

- id
- userId
- name
- createdAt

## 12.5. NoteTag

- noteId
- tagId

NoteTag için bileşik birincil anahtar veya uygun benzersiz kısıt kullanılacaktır.

## 12.6. AiConversation

- id
- userId
- title
- createdAt
- updatedAt

## 12.7. AiMessage

- id
- conversationId
- role
- content
- provider
- model
- tokenUsage
- createdAt

## 12.8. Research

- id
- userId
- query
- summary
- status
- createdAt
- updatedAt

## 12.9. ResearchSource

- id
- researchId
- title
- url
- snippet
- publishedAt (nullable)
- accessedAt

## 12.10. Document

- id
- userId
- noteId (nullable)
- filename
- mimeType
- sizeBytes
- storageKey
- processingStatus
- createdAt
- updatedAt

## 12.11. AiUsage

- id
- userId
- provider
- model
- operation
- inputTokens
- outputTokens
- estimatedCost
- createdAt

## 12.12. GhostNote ve GhostScan

- GhostNote: id, userId, folderId, topic, topicKey (normalize edilmiş konu), reason, questions, basedOn (dayandığı not kimlikleri), status (OPEN / DISMISSED / FILLED), filledNoteId, createdAt
- GhostScan: folderId, userId, fingerprint (klasör notlarının kimlik ve güncellenme zamanından SHA-256), scannedAt
- Klasör ya da kullanıcı silinince ikisi de silinir (`V12__create_ghost_notes.sql`).

Bu model başlangıç taslağıdır. Entity ilişkileri, indeksler, silme politikaları ve veritabanı kısıtları uygulama aşamasında migration dosyalarıyla kesinleştirilecektir.

# 13. REST API Taslağı

Temel API yolu: /api/v1

Başarılı ve başarısız yanıtlar tutarlı bir JSON biçiminde döndürülecektir. Liste uç noktalarında sayfalama ve doğrulama uygulanacaktır.

## 13.1. Kimlik doğrulama

- POST /api/v1/auth/register
- POST /api/v1/auth/login
- POST /api/v1/auth/google
- POST /api/v1/auth/refresh
- POST /api/v1/auth/logout
- PUT /api/v1/auth/password (mevcut şifre + yeni şifre; diğer cihazlardan çıkış yapar)
- POST /api/v1/auth/forgot-password (e-postaya 6 haneli kod; 10 dakika geçerli, en fazla 5 deneme)
- POST /api/v1/auth/verify-reset-code
- POST /api/v1/auth/reset-password (yeni şifre; bütün cihazlardan çıkış yapar, bu cihaza yeni oturum verir)
- POST /api/v1/auth/verify-email
- POST /api/v1/auth/guest (7 günlük anonim misafir; yalnızca AI uçlarında geçen `guestToken`, günde 3 AI isteği; aynı ağdan günde en fazla 3 yeni misafir, aşılınca 429 `GUEST_CREATION_LIMIT_EXCEEDED`; misafirin AI limiti dolunca 429 `GUEST_AI_LIMIT_EXCEEDED`, süre bitince 403 `GUEST_EXPIRED`)

## 13.2. Kullanıcı

- GET /api/v1/users/me
- PATCH /api/v1/users/me
- DELETE /api/v1/users/me

## 13.3. Notlar

- GET /api/v1/notes
- POST /api/v1/notes
- GET /api/v1/notes/{id}
- PUT /api/v1/notes/{id}
- PATCH /api/v1/notes/{id}
- DELETE /api/v1/notes/{id}
- POST /api/v1/notes/{id}/restore
- POST /api/v1/notes/{id}/favorite
- DELETE /api/v1/notes/{id}/favorite
- POST /api/v1/notes/{id}/archive
- POST /api/v1/notes/{id}/unarchive
- POST /api/v1/notes/{id}/incubation — Fikir Kuluçkası'nı başlatır ve ilk katmanı (Day 1 · Problem & audience) hemen ekler; not zaten kuluçkadaysa ya da tamamlandıysa, veya 5 not kuluçkadaysa 409, not boşsa 400
- DELETE /api/v1/notes/{id}/incubation — kuluçkayı durdurur; eklenen katmanlar kalır
- Not yanıtlarında yeni alanlar: `incubationStage` (null: kuluçkada değil, 0–3), `lastIncubatedAt`, `nextIncubationAt` (sıradaki katmanın zamanı; tamamlanınca null)

## 13.4. Klasörler

- GET /api/v1/folders
- POST /api/v1/folders
- GET /api/v1/folders/{id}
- PATCH /api/v1/folders/{id}
- DELETE /api/v1/folders/{id} (klasörün hayalet notları da silinir)
- GET /api/v1/folders/{id}/ghosts — Hayalet Notlar: klasörün açık hayaletleri, AI çağrılmaz. `{ghosts: [{id, folderId, topic, reason, questions (3), basedOn: [{id, title}], status: "open", createdAt}], scannedAt, changedSinceScan}`; `scannedAt` hiç taranmamışsa null, `changedSinceScan` klasörün notları son taramadan beri eklendi, düzenlendi, taşındı ya da silindiyse true. Başkasının klasörü 404
- DELETE /api/v1/folders/{folderId}/ghosts/{id} — "Not relevant": hayalet kapatılır (204); konusu o klasörde bir daha önerilmez. Açık olmayan ya da başka klasörün hayaleti 404

## 13.5. Etiketler

- GET /api/v1/tags
- POST /api/v1/tags
- PATCH /api/v1/tags/{id}
- DELETE /api/v1/tags/{id}
- PUT /api/v1/notes/{id}/tags

## 13.6. Arama

- GET /api/v1/search?q={query}
- GET /api/v1/search/notes?q={query}

## 13.7. Yapay zekâ

- POST /api/v1/ai/chat
- POST /api/v1/ai/summarize
- POST /api/v1/ai/rewrite
- POST /api/v1/ai/extract-key-points
- POST /api/v1/ai/ask-notes
- POST /api/v1/ai/notes/debate — Idea Arena: her not için hesapta ya kimliği (`noteAId`, `noteBId`) ya da sunucuda kayıtlı değilse başlık ve metni (`noteA`, `noteB`: `{title, content}`) gönderilir, ikisi birden gelirse kimlik kullanılır; misafir her zaman metin gönderir. Temel çatışma (`coreConflict`), en az 4 tur (`rounds`: `roundTitle`, `speaker` A/B, `argument`, `weaknessExposed`), Vori'nin kararı (`voriVerdict`), 3 takip sorusu (`suggestedQuestions`) ve Markdown sentez (`synthesizedMarkdown`) döner
- POST /api/v1/ai/notes/{id}/incubate-step — Fikir Kuluçkası: sıradaki katman zamanı geldiyse ve not son 15 dakikada düzenlenmediyse ekler (24 saat arayla Day 2 · Technical & operational challenges, Day 3 · First 3 steps); değilse notu değiştirmeden döndürür. Uygulama sunucu kapalıyken kaçan katmanlar için not listesi yüklenince çağırır; ayrıca sunucuda saatlik bir iş aynı işi yapar. Her katman bir AI hakkı sayılır; aralık `INCUBATION_INTERVAL` ile ayarlanır (varsayılan 24h)
- POST /api/v1/ai/notes/debate/ask — Idea Arena'ya tartışmanın herhangi bir anında moderatör sorusu: `noteATitle`, `noteAContent`, `noteBTitle`, `noteBContent`, `history` (o ana kadarki turlar ve cevaplar), isteğe bağlı `currentSynthesizedMarkdown` ve `question` (en fazla 500 karakter) gönderilir; eski adlar `previousRounds` ve `userQuestion` de kabul edilir. `noteAResponse` (A'nın doğrudan savunması), `noteBResponse` (B'nin karşı argümanı), `voriComment` (hangi taraf net cevap verdi, hangisi kaçamak yaptı) ve `updatedSynthesizedMarkdown` (sorudan çıkan yeni içgörüyle güncellenmiş sentez) döner. Sunucuda bir şey saklanmaz; her soru bir AI hakkı sayılır (misafirde günde 3)
- POST /api/v1/ai/notes/{id}/invert — Karşıt Evren: notun bütün varsayımlarını, tezlerini ve neden-sonuç ilişkilerini özetlemeden ve yumuşatmadan mantıksal olarak tersine çevirir (başarı planı → başarısızlık otopsisi, tek taraflı argüman → karşı tarafın en güçlü savunması). Hesapta not kimliğiyle okunur (başkasının ya da çöpteki not 404, boş not 400), gövde gerekmez; misafir gövdede `{title, content}` gönderir. `sourceTitle`, `title` (ilk `# ` satırı) ve `invertedMarkdown` (`# ` başlık satırıyla başlayan Markdown) döner. Sunucuda bir şey saklanmaz; bir AI hakkı sayılır (misafirde günde 3)
- POST /api/v1/ai/notes/{id}/stress-test — Stress Test (Şeytanın Avukatı): gövde `{persona, title?, content?}`; `persona` `tough_investor`, `picky_customer` ya da `senior_architect` (başkası 400). Hesapta not kimliğiyle okunur (başkasının ya da çöpteki not 404, boş not 400); misafir `title` ve `content` gönderir. 3–6 eleştiri döner: `{id, quote, start, end, comment}`. Alıntısı notta bulunmayan eleştiri atılır (boşluk/satır sonu farkı yok sayılır), `start`/`end` sunucuda notun metnine göre hesaplanır, çakışanlar atılır, sıra notun sırasıdır. `score` başta 0'dır. Hiç eleştiri kalmazsa 503 döner ve hak sayılmaz. Bir AI hakkı sayılır (`STRESS_TEST`).
- POST /api/v1/ai/folders/{id}/gaps — Hayalet Notlar taraması: klasörün arşivlenmemiş notları (en yeni 30, not başına 1500, toplam 12000 karakter) okunur, notların hiç değinmediği en fazla 5 konu döner (yanıt `GET /folders/{id}/ghosts` ile aynı). Her konunun 3 başlangıç sorusu vardır ve dayandığı notlara bağlıdır; klasörde olmayan nota dayanan konu atılır. Çakışma kontrolü büyük/küçük harf, aksan, noktalama, sözcük sırası, küçük bağlaçlar ve çoğul/-ing ekleri yok sayılarak yapılır: bir not başlığının karşıladığı, kapatılmış bir konuyla ya da aynı taramadaki başka konuyla aynı olan öneri atılır. Yeni tarama açık hayaletlerin yerini alır. 2'den az metinli not varsa 400 (AI çağrılmaz), okunamayan cevap 503 (hak sayılmaz). Bir AI hakkı sayılır (`GAP_SCAN`)
- POST /api/v1/ai/ghosts/{id}/draft — Hayalet nottan taslak: isteğe bağlı gövde `{answers: [en fazla 3 cevap]}`. Cevaplardan ve dayandığı notlardan (en fazla 3) klasöre yeni not yazılır, 201 ile not döner; içerik "> **Draft** · Vori wrote this from your answers. Check it and make it yours." satırıyla başlar. Hayalet `filled` olur (bir daha taslak ya da kapatma 404); taslak klasörü "değişti" saymaz. Bir AI hakkı sayılır (`GHOST_DRAFT`)
- POST /api/v1/ai/folders/gaps ve POST /api/v1/ai/ghosts/draft — misafir sürümleri: misafirin notları sunucuda olmadığından tarama `{folderName, notes: [{id, title, content}] (en fazla 200), dismissedTopics}`, taslak `{folderName, topic, reason, questions, answers, notes}` gönderir. Hiçbir şey sunucuda saklanmaz, hayaletler cihazda tutulur; her istek misafirin günlük 3 AI hakkından düşer. Hesap jetonuyla 400 döner (hesap kimlikli uçları kullanır); misafir jetonu kimlikli uçlarda 403 alır
- POST /api/v1/ai/notes/{id}/stress-test/judge — Stress Test değerlendirmesi: gövde `{persona, title?, content?, critiques: [{id, quote, comment}], answers: {id: cevap}}`; en az bir cevap gerekir (yoksa 400, AI çağrılmaz). Her eleştiri için `{id, verdict: resolved | partly | open, note}` döner; cevapsız eleştiri modele sorulmadan `open` olur, modelin atladığı da `open` sayılır. `score` modelden alınmaz, sunucuda kararlardan hesaplanır: resolved 1, partly 0,5, open 0; ortalamanın 100 üzerinden yuvarlanmış değeri. Bir AI hakkı sayılır (`STRESS_JUDGE`).
- POST /api/v1/ai/cv/tailor — CV Tailor: CV'yi bir iş ilanına göre cerrahi düzenlemelerle uyarlar (baştan yazmaz, uydurmaz). `multipart/form-data`: ilan `jobPostingText` ve/veya `jobPostingImage` (PNG/JPEG/WebP ekran görüntüsü ya da fotoğraf; Gemini veya Groq'un resim okuyan modeli okur), en az biri gerekli; CV `cvMarkdown`, `cvFile` (PDF/DOCX/Markdown; temiz Markdown'a çevrilir) ya da `cvNoteId` (yalnızca hesapta, kendi notu). Dosyalar en fazla 5 MB (413). Yanıt: `extractedJobSummary` (`role`, `keywords`), `matchScoreBefore` / `matchScoreAfter` (anahtar kelimelerin CV'de geçme yüzdesi; harf, noktalama ve aksan duyarsız), `missingKeywords`, `edits` (her biri `id`, `section`, `originalText`, `suggestedText`, `reason`, `start`, `end`), `originalCvMarkdown`, `tailoredFullMarkdown` (yalnızca önerilen yerler değişmiş CV). Orijinal metni CV'de bulunamayan öneriler atılır (boşluk ve satır sonu farkları önemsiz). Sunucuda bir şey saklanmaz; bir AI hakkı sayılır (misafirde günde 3). Resimli ilan için ayrı, hafif modeller kullanılır: Gemini'de `GEMINI_VISION_MODEL` (varsayılan `gemini-flash-lite-latest`), Groq'ta `GROQ_VISION_MODEL` (varsayılan `qwen/qwen3.8-27b`); metin istekleri ana modellerde kalır

## 13.8. Araştırma

- POST /api/v1/research
- GET /api/v1/research
- GET /api/v1/research/{id}
- DELETE /api/v1/research/{id}
- POST /api/v1/research/{id}/save-as-note

## 13.9. Belgeler

- POST /api/v1/documents
- GET /api/v1/documents
- GET /api/v1/documents/{id}
- DELETE /api/v1/documents/{id}

## 13.10. Sistem

- GET /actuator/health
- GET /v3/api-docs
- GET /swagger-ui/index.html

API dokümantasyonu (`/v3/api-docs`, Swagger UI) yerel geliştirmede açıktır. `prod` profilinde (sunucuda ortam değişkeni olarak `SPRING_PROFILES_ACTIVE=prod`; `.env` dosyasına yazmak profili değiştirmez) varsayılan olarak kapalıdır ve 404 döner; gerekirse `API_DOCS_ENABLED=true` ile geçici olarak açılır.

Tüm kimliği doğrulanmış kaynak uç noktalarında sahiplik kontrolü zorunludur. Uygulamada kullanılmayan endpointler erken aşamada gereksiz yere oluşturulmayacaktır.

# 14. DTO ve Hata Yönetimi

Request ve response DTO'ları Entity sınıflarından ayrı olacaktır.

Örnek DTO grupları:

- RegisterRequest / LoginRequest
- AuthResponse / UserResponse
- NoteCreateRequest / NoteUpdateRequest / NoteResponse
- FolderCreateRequest / FolderResponse
- TagRequest / TagResponse
- AiChatRequest / AiChatResponse
- AiSummaryRequest / AiSummaryResponse
- ResearchCreateRequest / ResearchResponse
- ApiErrorResponse

DTO alanları Bean Validation ile doğrulanacaktır. Global exception handler ile tutarlı hata yanıtları üretilecektir.

Hatalar en azından validation, authentication, authorization, not found, conflict, rate limit ve external service error sınıflarını kapsayacaktır.

# 15. Backend Klasör Yapısı

Önerilen yapı:

backend/
  pom.xml
  Dockerfile
  src/
    main/
      java/
        .../qelvori/
          QelvoriApplication.java
          config/
          security/
          common/
            exception/
            response/
            validation/
          auth/
            controller/
            service/
            dto/
          user/
            controller/
            service/
            repository/
            entity/
            dto/
          note/
            controller/
            service/
            repository/
            entity/
            dto/
          folder/
          tag/
          search/
          ai/
            api/
            service/
            provider/
            dto/
          research/
          document/
          usage/
      resources/
        application.yml
        application-local.yml
        db/
          migration/
    test/
      java/
  .env.example

Paket adı ve Java package path'i gerçek grup kimliğine göre belirlenecektir. Gizli bilgiler application.yml dosyasına sabit yazılmayacaktır.

# 16. Flutter Klasör Yapısı

mobile/
  pubspec.yaml
  lib/
    main.dart
    app/
      app.dart
      router.dart
      theme/
      localization/
    core/
      config/
      network/
      errors/
      storage/
      utils/
      widgets/
    features/
      auth/
        data/
        domain/
        presentation/
      home/
      notes/
      folders/
      tags/
      search/
      ai_chat/
      research/
      documents/
      profile/
      settings/
  test/
  integration_test/

Her özellik kendi data, domain ve presentation katmanlarına ayrılabilir. Proje büyüdükçe ortak kod core altında tutulacaktır.

# 17. Test Stratejisi

## Backend

- Servis birim testleri
- Controller/API testleri
- DTO doğrulama testleri
- Repository testleri
- PostgreSQL entegrasyon testleri
- Kimlik doğrulama ve yetkilendirme testleri
- Kullanıcılar arası veri izolasyonu testleri
- AI sağlayıcısı hata senaryoları
- Web araştırması güvenlik testleri

## Flutter

- Widget testleri
- State management testleri
- API hata durumu testleri
- Giriş ve kayıt akışı testleri
- Not oluşturma ve düzenleme testleri
- Mobil ekran boyutları testleri
- Web responsive testleri
- Kritik kullanıcı akışları için integration testleri

Gerçek AI API çağrıları normal birim testlerinde kullanılmayacaktır. Mock sağlayıcılarla deterministik testler yazılacaktır.

# 18. Güvenlik ve Gizlilik

- HTTPS zorunluluğu
- Backend tarafında kimlik ve yetki doğrulaması
- Kullanıcı bazlı veri izolasyonu
- Güvenli CORS yapılandırması
- SQL injection ve XSS risklerine karşı uygun korumalar
- Rate limiting
- Dosya yükleme kontrolleri
- AI girdileri için boyut ve kullanım limitleri
- Hassas verilerin loglara yazılmaması
- API anahtarlarının secret/environment yönetimiyle korunması
- Hesap silme ve veri saklama politikasının tanımlanması
- Yedekleme ve geri yükleme prosedürü
- KVKK ve ilgili gizlilik yükümlülüklerinin değerlendirilmesi

AI sağlayıcısına gönderilen kullanıcı içeriği, ürünün gizlilik politikasında açıkça açıklanacaktır. Kullanıcı verilerinin modele gönderilmesi yalnızca ilgili özellik çalıştırıldığında ve belirlenen veri politikaları çerçevesinde yapılacaktır.

# 19. Docker ve Yerel Geliştirme

Geliştirme ortamında Docker Compose ile PostgreSQL ve gerektiğinde backend çalıştırılabilecektir.

Beklenen dosyalar:

- docker-compose.yml
- backend/Dockerfile
- .env.example
- .gitignore
- README.md

Gerçek .env dosyaları Git'e eklenmeyecektir. Başlangıç talimatları README dosyasında bulunacaktır.

Örnek servisler:

- postgres
- backend

Flutter istemcisi geliştirme sırasında yerel ortamda çalıştırılabilir. Üretim dağıtımı geliştirme aşamasında seçilecektir.

# 20. Gözlemlenebilirlik ve Operasyon

- Yapılandırılmış loglama
- Health check
- Hata izleme altyapısına uygun tasarım
- AI kullanım ölçümleri
- İstek süreleri ve hata oranları
- Veritabanı yedekleri
- Uygulama ve bağımlılık güncellemeleri
- Üretim ve geliştirme ortamlarının ayrılması

Kullanıcı içerikleri ve hassas veriler loglara yazılmayacaktır.

# 21. Aşamalı Geliştirme Planı

## Aşama 1 — Proje iskeleti

- Git deposu ve README
- Spring Boot başlangıç projesi
- Flutter başlangıç projesi
- Docker Compose ve PostgreSQL
- Ortam değişkenleri
- İlk CI kontrolü

## Aşama 2 — Kimlik doğrulama

- User entity ve migration
- E-posta kayıt ve giriş
- Google kimlik doğrulaması
- Güvenli oturum yönetimi
- Profil endpointleri
- Güvenlik testleri

## Aşama 3 — Not yönetimi

- Note entity ve migration
- Not CRUD endpointleri
- Markdown editörü
- Not listesi ve detay ekranı
- Favori, arşiv ve silme
- Otomatik kaydetme

## Aşama 4 — Organizasyon ve arama

- Klasörler
- Etiketler
- Not filtreleme
- PostgreSQL tam metin araması
- Sayfalama ve sıralama

## Aşama 5 — İlk AI özellikleri

- AiProvider arayüzü
- Gemini ve Groq entegrasyonu (OpenAI uyumlu API)
- Özetleme ve yeniden yazma
- AI sohbeti
- Kullanım ve maliyet takibi
- Hata, timeout ve limit yönetimi

## Aşama 6 — Kişisel arşivde soru-cevap

- Not parçalama
- İlgili içerikleri bulma
- Kaynak referansları
- Önce tam metin araması, gerekirse pgvector
- Kullanıcı izolasyonu testleri

## Aşama 7 — Web araştırması

- Arama sağlayıcısı seçimi
- Sonuç toplama
- Kaynak URL'lerini koruma
- Kaynaklandırılmış özet
- Araştırmayı not olarak kaydetme
- Güvenlik ve kötü niyetli sayfa testleri

## Aşama 8 — Belge yönetimi

- Dosya yükleme
- Metin çıkarımı
- Belge arama
- Belge özetleme
- Arşive bağlama

## Aşama 9 — Ürün kalitesi

- Mobil ve web responsive iyileştirmeleri
- Erişilebilirlik
- Türkçe ve İngilizce dil desteği
- Hata izleme
- Performans testi
- Güvenlik kontrolü
- Yedekleme ve geri yükleme testi

## Aşama 10 — Dağıtım

- Üretim veritabanı
- Backend dağıtımı
- Web dağıtımı
- Mobil paketleme
- Alan adı ve HTTPS
- Secret yönetimi
- CI/CD
- İlk sürüm kontrol listesi

Her aşama tamamlandığında testler çalıştırılmalı ve Git'e anlamlı bir commit atılmalıdır.

# 22. Tamamlanma Kriterleri

Bir özellik tamamlanmış sayılmadan önce:

- Gereksinimi karşılamalı.
- Backend testleri geçmeli.
- İlgili Flutter testleri geçmeli.
- Kimlik doğrulama ve sahiplik kontrolleri doğrulanmalı.
- Hata ve boş durumları ele alınmalı.
- Gizli bilgiler kaynak koduna eklenmemeli.
- API dokümantasyonu güncellenmeli.
- README veya ilgili teknik doküman güncellenmeli.
- Değişiklik Git üzerinde incelenebilir olmalı.

# 23. Açık Teknik Kararlar

Kodlamadan önce veya ilgili aşamaya gelindiğinde şu kararlar kesinleştirilecektir:

- Üretim hosting sağlayıcısı
- E-posta gönderim servisi
- Google OAuth istemci ayarları
- Web arama API sağlayıcısı
- Dosya depolama sağlayıcısı
- AI model ve bütçe limitleri
- Oturum/token saklama stratejisi
- Gizlilik, veri silme ve yedekleme politikaları
- Abonelik veya ücretlendirme ihtiyacı
- Mobil uygulama yayınlama planı

Bu kararlar alınmadan ücretli hizmetlere veya üretim kaynaklarına gereksiz harcama yapılmayacaktır.

---

## Sonuç

QELVORİ; Flutter mobil ve web istemcisi, Spring Boot backend, PostgreSQL veritabanı ve sağlayıcıdan bağımsız AI katmanı üzerine kurulacaktır. İlk AI sağlayıcıları ücretsiz katmanlı Gemini ve Groq'tur. Kişisel notlardan soru-cevap, kaynaklı web araştırması ve belge yönetimi aşamalı olarak eklenecektir.

Bu belge yaşayan bir teknik şartnamedir. Gerçek uygulama geliştikçe kararlar, API sözleşmeleri, veri modeli ve test gereksinimleri güncellenecektir.
