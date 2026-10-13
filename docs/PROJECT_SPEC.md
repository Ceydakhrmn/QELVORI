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

İlk sürümde Markdown metni esas alınacaktır. Zengin metin editörü ve gerçek zamanlı ortak düzenleme sonraki aşamalara bırakılabilir.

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

İlk entegrasyon OpenAI API olacaktır. Ancak uygulama kodunun tamamı doğrudan OpenAI SDK'sına bağımlı hâle getirilmeyecektir.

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
- POST /api/v1/auth/forgot-password
- POST /api/v1/auth/reset-password
- POST /api/v1/auth/verify-email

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

## 13.4. Klasörler

- GET /api/v1/folders
- POST /api/v1/folders
- GET /api/v1/folders/{id}
- PATCH /api/v1/folders/{id}
- DELETE /api/v1/folders/{id}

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
- OpenAI entegrasyonu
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

# 22. İlk 10 Claude Code Komutu

Komutları Claude Code'a sırayla ver. Her aşamanın çıktısını ve test sonuçlarını kontrol etmeden sonraki aşamaya geçme.

## Prompt 1 — Mevcut projeyi incele

QELVORİ deposunu incele. Önce mevcut dosyaları, Git durumunu, backend ve mobile klasörlerini analiz et. Hiçbir dosyayı değiştirme. Eksik ve mevcut bileşenleri PROJECT_SPEC.md ile karşılaştırıp kısa bir rapor hazırla.

## Prompt 2 — Geliştirme planını doğrula

PROJECT_SPEC.md dosyasını esas alarak aşamalara bölünmüş teknik bir görev listesi oluştur. Mevcut dosyalarla çelişen noktaları belirt. Henüz kod yazma ve kullanıcı kararlarını varsayma.

## Prompt 3 — Backend iskeletini oluştur

backend/ altında Java ve Spring Boot projesini oluştur veya mevcut projeyi düzenle. Spring Web, Validation, Spring Security, Spring Data JPA, PostgreSQL driver, Flyway ve Actuator bağımlılıklarını uyumlu sürümlerle yapılandır. Maven testlerini çalıştır.

## Prompt 4 — Docker ve PostgreSQL

Geliştirme için docker-compose.yml, PostgreSQL servisi, backend Dockerfile ve .env.example oluştur. Gizli bilgileri commit edilebilir dosyalara yazma. Servislerin yerel çalıştırma adımlarını README'ye ekle.

## Prompt 5 — Veritabanı temelini kur

User, Note, Folder, Tag ve NoteTag modellerini PROJECT_SPEC.md ile uyumlu oluştur. Flyway migration kullan. İlişkileri, indeksleri, benzersiz kısıtları ve silme politikalarını açıkça tanımla. Repository ve migration testlerini yaz.

## Prompt 6 — Kimlik doğrulama

E-posta kayıt, giriş, e-posta doğrulama ve parola sıfırlama akışını tasarla. Parolaları güvenli biçimde hash'le. Kimlik doğrulama ve yetkilendirme testleri ekle. Google girişini güvenilir ID token doğrulamasıyla entegre edilecek şekilde hazırla; sırları kaynak koduna yazma.

## Prompt 7 — Not API'leri

Note CRUD endpointlerini, request/response DTO'larını, Bean Validation ve global exception handling'i oluştur. Her sorguda mevcut kullanıcının sahiplik kontrolünü yap. Sayfalama ekle ve entegrasyon testleri yaz.

## Prompt 8 — Flutter iskeleti

mobile/ altında Flutter uygulamasını oluştur veya mevcut yapıyı analiz ederek düzenle. Router, tema, localization, network client, hata yönetimi ve auth feature iskeletini kur. Projeyi çalıştır ve mevcut testleri geçecek hâle getir.

## Prompt 9 — Not ekranları

Flutter'da not listesi, not detay/editörü, Markdown desteği, oluşturma, düzenleme ve silme akışlarını uygula. Loading, empty, error ve success durumlarını ekle. Mobil ve web düzenlerini test et.

## Prompt 10 — AI sağlayıcı katmanı

Backend'de AiProvider arayüzü, OpenAiProvider ve MockAiProvider oluştur. API anahtarını environment variable üzerinden al. Özetleme ve sohbet endpointlerini DTO, timeout, hata yönetimi, kullanım limitleri ve testlerle tamamla. OpenAI bağımlılığını controller ve domain koduna sızdırma.

# 23. Tamamlanma Kriterleri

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

# 24. Açık Teknik Kararlar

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

QELVORİ; Flutter mobil ve web istemcisi, Spring Boot backend, PostgreSQL veritabanı ve sağlayıcıdan bağımsız AI katmanı üzerine kurulacaktır. OpenAI ilk AI sağlayıcısıdır. Kişisel notlardan soru-cevap, kaynaklı web araştırması ve belge yönetimi aşamalı olarak eklenecektir.

Bu belge yaşayan bir teknik şartnamedir. Gerçek uygulama geliştikçe kararlar, API sözleşmeleri, veri modeli ve test gereksinimleri güncellenecektir.
