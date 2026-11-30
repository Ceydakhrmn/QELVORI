# QELVORI

Yapay zekâ destekli kişisel not uygulaması. Tek depo, iki parça:

| Klasör | Ne | Teknoloji |
|---|---|---|
| `backend/` | REST API (`/api/v1/...`) | Java 25, Spring Boot 4, PostgreSQL 17, Flyway, JWT |
| `mobile/` | Uygulama (arayüz İngilizce) | Flutter, Riverpod, go_router, Dio |
| `docs/` | Tasarım ve proje dokümanları (Türkçe) | — |

## Çalıştırma

Komutlar depo kökünden (`QELVORI/`) başlar.

```bash
# 1. Yerel veritabanı (Docker Desktop açık olmalı): PostgreSQL 17, localhost:5433
docker compose up -d

# 2. Backend: http://localhost:8080
cd backend
./mvnw spring-boot:run

# 3. Mobil (ayrı terminalde). Android emülatörünün adı: pixi
flutter emulators --launch pixi
cd mobile
flutter run
```

- Ayarlar `.env` dosyasından okunur (`.env.example` kopyalanır). `.env` git'e girmez; API anahtarları yalnızca orada durur, koda veya dokümana yazılmaz.
- Backend açılmıyorsa ve `Connection to localhost:5433 refused` yazıyorsa veritabanı kapalıdır: `docker compose up -d`.
- Yapay zekâ ücretsiz sağlayıcılarla çalışır (önce Gemini, sonra Groq). Ücretli bir servis eklenmez.

## Testler (zorunlu)

Her değişiklikten sonra iki taraf da yeşil olmalı; bir test silinmez, atlanmaz veya devre dışı bırakılmaz.

```bash
cd backend && ./mvnw test        # en az 112 test (Testcontainers: Docker açık olmalı)
cd mobile && flutter analyze && flutter test   # en az 97 test
```

- Mobilde biçim: `dart format -l 120 lib test`.
- Yeni özellik yeni testle gelir; sayılar yalnızca artar.
- GitHub Actions (`.github/workflows/backend.yml`, `mobile.yml`) aynı testleri her PR'da çalıştırır.

## Tasarım

- Bütün arayüz kuralları `docs/DESIGN_SYSTEM.md` içindedir: renkler (mercan/turuncu `#F26430` ve antrasit), Plus Jakarta Sans, boşluk ve köşe ölçüleri, ekranların widget yapısı.
- Her ekran hem açık hem koyu temada doğru görünmelidir. Yüzeyler temaya uyar: açık temada antrasit, koyu temada beyaz kart/buton kullanılmaz (`inverseSurface` yalnızca snackbar ve tooltip içindir); vurgu için `primary` ya da `primaryLight` kullanılır.
- Renk, boşluk ve köşe değerleri elle yazılmaz; `context.colors`, `AppSpacing`, `AppRadius`, `AppShadows`, `AppTypography` kullanılır.
- Yeni ekran veya bileşen eklenince `docs/DESIGN_SYSTEM.md` de güncellenir.
- Arayüz metinleri İngilizce, dokümanlar Türkçe. Arama Türkçe karakterleri desteklemeye devam eder.
- Tilki maskot Vori giriş ekranlarının imzasıdır; arayüzde ve dokümanlarda "the fox" / "tilki" yerine adıyla, Vori diye anılır; e-postayı takip eder, şifrede gözlerini kapatır, şifre gösterilince yazılan yere bakar.

## Çalışma akışı

- Büyük veya çok dosyalı bir özellikten önce kısa bir plan sunulur (değişecek dosyalar, veritabanı migration'ı, yeni API uçları) ve onay beklenir.
- Çalışan özellikler bozulmaz: notlar, klasör/etiket, çöp kutusu, arama, yapay zekâ limitleri (kişi başı günde 50, dakikada 10) ve mevcut API sözleşmesi geriye uyumlu kalır.
- Yeni bir ortam değişkeni eklenince `.env.example` güncellenir; gerçek anahtarlar ve `.env` asla commit edilmez.

## Kod yapısı

- Backend: `backend/src/main/java/com/qelvori/<alan>/{controller,service,repository,entity,dto,exception}`. Hatalar `GlobalExceptionHandler` ile RFC 9457 `ProblemDetail` olarak döner; veritabanı değişiklikleri yeni bir Flyway dosyasıyla yapılır (`db/migration/V<n>__...sql`), eski migration'lar değiştirilmez.
- Mobil: `mobile/lib/features/<alan>/{data,domain,presentation}`, ortak parçalar `mobile/lib/shared/widgets`, tema `mobile/lib/core/theme`. Testlerde sahte depolar `mobile/test/support/fakes.dart` içindedir.

## Git kuralları

- `main`'e doğrudan yazılmaz. Her iş `feature/...` veya `fix/...` dalında yapılır, PR ile birleştirilir.
- Commit'ler proje sahibinin adıyla atılır; commit mesajları kısa ve İngilizcedir.
- Commit mesajlarında, PR başlık ve açıklamalarında, kod yorumlarında ve dokümanlarda Claude, Anthropic veya bir yapay zekâ aracının adı asla geçmez; `Co-Authored-By` gibi ek satırlar eklenmez.
