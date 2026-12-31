# QELVORİ — Tasarım Sistemi ve Ekran Spesifikasyonu

**Sürüm:** 2.0
**Kapsam:** Flutter istemcisinin görsel dili, bileşenleri ve ekranları (Android, iOS, Web)
**Arayüz dili:** İngilizce. Doküman Türkçe; token, widget ve ekran adları İngilizce.

QELVORİ'nin görsel dili: sıcak **mercan-turuncu** vurgular, temaya uyan sade kartlar,
kırık beyaz zemin, geniş köşe yuvarlatmaları (16–24 dp, haplarda tam yuvarlak), yüzen alt menü,
editoryal çizimler ve sade, nefes alan yerleşim. Açık ve koyu tema `Profile → Appearance` ile seçilir.

**Tema kuralı:** her yüzey içinde bulunduğu temaya uyar: açık temada açık, koyu temada koyu. Açık temada antrasit, koyu temada beyaz kart, buton ya da rozet kullanılmaz; vurgu gerekiyorsa `primary` (dolu mercan) ya da `primaryLight` (açık mercan) kullanılır. Snackbar ve tooltip de buna dahildir: açık temada beyaz, koyu temada koyu kart. Renk paletinde ters renk tokenı (`inverseSurface`) yoktur; Material'ın `colorScheme.inverseSurface` değeri de temaya uyan `snackbar` rengidir. Bunu `test/core/theme_consistency_test.dart` denetler.

Bütün ölçüler **dp**, yazı boyutları **sp** cinsindendir. Değerler widget'lara yazılmaz; `core/theme` altındaki tokenlardan gelir:

| Dosya | İçerik |
|---|---|
| `app_colors.dart` | `AppColors.light` / `AppColors.dark` renk tokenları (`context.colors`) |
| `app_typography.dart` | `TextTheme` ölçeği (Plus Jakarta Sans) |
| `app_spacing.dart` | `AppSpacing`, `AppRadius`, `AppShadows`, `AppSizes` |
| `app_theme.dart` | Tokenlardan `ThemeData.light()` ve `ThemeData.dark()` üretir |

---

## 1. Renk sistemi

### 1.1 Açık tema

| Token | Değer | Kullanım |
|---|---|---|
| `background` | `#F7F7F7` | Ekran zemini (sıcak kırık beyaz) |
| `surface` | `#FFFFFF` | Kart, sheet, dialog, input, alt menü |
| `primaryLight` | `#FCE6DB` | Yumuşak vurgu yüzeyi: seçili olmayan haplar, ikon kutuları, AI önizleme kutusu, not sayısı hapı |
| `primary` | `#F26430` | Mercan-turuncu: ana buton, + düğmesi, seçili hap, AI kartı, aktif öğeler |
| `primaryHover` | `#E85A26` | Ana buton hover |
| `primaryPressed` | `#D9501E` | Ana buton basılıyken |
| `primaryText` | `#B8431A` | Açık zeminde turuncu metin ve küçük ikon (bağlantı, metin buton, seçili sekme, arama vurgusu) |
| `primaryDark` | `#8F3412` | Koyu turuncu vurgu |
| `onPrimary` | `#FFFFFF` | `primary` üzerindeki metin ve ikon |
| `onPrimaryLight` | `#8F3412` | `primaryLight` üzerindeki metin |
| `secondary` | `#F79C6E` | İkincil vurgu, grafik |
| `surfaceMuted` | `#F1F1F2` | Kod bloğu, ikincil yüzey |
| `border` | `#E7E7EA` | İnce kart ve input kenarlığı |
| `divider` | `#EFEFF1` | Liste ayırıcıları |
| `textPrimary` | `#18181B` | Başlık ve ana metin |
| `textSecondary` | `#71717A` | Açıklama, önizleme, zaman bilgisi |
| `textDisabled` | `#A1A1AA` | Pasif metin, "Saved" onay ikonu |
| `disabledSurface` | `#EDEDEF` | Pasif buton zemini |
| `success` / `warning` / `error` | `#23865B` / `#B7791F` / `#C43D55` | Durumlar |
| `errorLight` | `#FBE9EC` | Hata kutusu, kaydırarak silme arka planı, azalan AI hakkı rozeti, CV Tailor'da eski metin |
| `successLight` | `#E4F3EB` | CV Tailor'da önerilen yeni metin ve "Accepted" hapı (metin `success`) |
| `favorite` | `#F5B301` | Dolu favori yıldızı |
| `snackbar` | `#FFFFFF` | Snackbar ve tooltip zemini (metin `textPrimary`, 1 dp `border`) |

**AI gradient'i:** 135°, `#F26430` → `#D9501E` (Home'daki turuncu AI kartı).

**Klasör renkleri** (klasörün kendi rengi yoksa kimliğinden sırayla): `#F26430`, `#3B82F6`, `#EC6A8C`, `#F59E0B`, `#14B8A6`, `#A16207`.

### 1.2 Koyu tema

| Token | Değer |
|---|---|
| `background` | `#121214` (derin kömür) |
| `surface` | `#1E1E22` |
| `primaryLight` | `#2E1D17` (koyu bakır) |
| `primary` | `#FF703D` |
| `primaryHover` / `primaryPressed` | `#FF8457` / `#F05F2C` |
| `primaryText` | `#FF703D` |
| `primaryDark` | `#FFD3C2` |
| `onPrimary` | `#121214` (koyu zeminde turuncu üzerine koyu metin) |
| `onPrimaryLight` | `#FFD3C2` |
| `secondary` | `#FF9A73` |
| `surfaceMuted` | `#26262B` |
| `border` / `divider` | `#2F2F35` / `#26262B` |
| `textPrimary` / `textSecondary` / `textDisabled` | `#F4F4F5` / `#A1A1AA` / `#5E5E66` |
| `disabledSurface` | `#27272A` |
| `success` / `warning` / `error` / `errorLight` | `#5CC497` / `#E5B05C` / `#F08A9C` / `#4A1E2A` |
| `successLight` | `#173B2C` |
| `favorite` | `#F5B301` |
| `snackbar` | `#27272A` (snackbar ve tooltip zemini, metin `textPrimary`) |
| AI gradient | `#FF703D` → `#F05F2C` |

Koyu temada kartlar gölge yerine `border` kenarlığı kullanır; yüzen alt menü de kenarlıklıdır.

### 1.3 Kontrast (WCAG AA: normal metin 4.5:1, büyük/kalın metin ve arayüz öğeleri 3:1)

| Çift | Oran | Karar |
|---|---|---|
| `textPrimary` / `background` | 17:1 | ✓ |
| `textSecondary` / `background` | 4.5:1 | ✓ |
| `textPrimary` / `snackbar` | 17:1 | ✓ |
| `primaryText` / beyaz | 5.5:1 | ✓ turuncu metin bu tonda yazılır |
| `primaryText` / `primaryLight` | 4.5:1 | ✓ arama vurgusu |
| beyaz / `primary` | 3.2:1 | Butonlar: 16 sp kalın (700) metin ve ikonlarla kullanılır |
| `primary` / beyaz (metin olarak) | 3.2:1 | ✗ küçük metinde kullanılmaz → `primaryText` |
| Koyu: `primary` / `background` | 6.8:1 | ✓ |
| Koyu: `onPrimary` / `primary` | 6.8:1 | ✓ (beyaz 2.75:1 olurdu, bu yüzden koyu metin) |
| Koyu: `textSecondary` / `background` | 7.3:1 | ✓ |

Renk tek başına durum anlatmaz: hatada ikon ve metin de gösterilir.

### 1.4 Etkileşim durumları

| Durum | Ana buton | Kart / hap / ikon buton |
|---|---|---|
| Normal | `primary` | `surface` / `primaryLight` |
| Hover (web) | `primaryHover` | `primary` %6 katman |
| Pressed | `primaryPressed` | ripple |
| Focus (klavye) | 2 dp `primary` çizgi | aynı |
| Disabled | `disabledSurface` zemin, `textDisabled` metin | opaklık %38 |
| Seçili | — | hap: `primary` zemin, `onPrimary` metin |

---

## 2. Tipografi

**Font:** Plus Jakarta Sans (400, 500, 600, 700, 800), asset olarak gömülü, Türkçe karakterleri destekler. Lisans: `assets/fonts/OFL.txt`.

| Stil | Boyut / satır | Ağırlık | Kullanım |
|---|---|---|---|
| `displaySmall` | 32 / 40 | 800 | Splash |
| `headlineMedium` | 28 / 36 | 800 | Home başlığı ("What are we exploring today?"), Login/Register |
| `headlineSmall` | 24 / 32 | 800 | Sekme başlıkları, editörde not başlığı |
| `titleLarge` | 20 / 28 | 700 | Açılan ekran başlıkları, AI kartı başlığı, dialog, sheet başlığı |
| `titleMedium` | 16 / 24 | 600 | Bölüm başlıkları, selamlama satırı, koyu kart başlığı |
| `titleSmall` | 15 / 22 | 600 | Not kartı başlığı, klasör adı |
| `bodyLarge` | 16 / 26 | 400 | Not içeriği, sohbet mesajları |
| `bodyMedium` | 14 / 20 | 400 | Açıklama, input |
| `bodySmall` | 13 / 18 | 400 | Önizleme, yardımcı metin |
| `labelLarge` | 16 / 20 | 700 | Butonlar |
| `labelMedium` | 13 / 16 | 600 | Haplar, tarih satırı |
| `labelSmall` | 12 / 16 | 500 | Zaman, etiket, rozetler |
| `navLabel` | 11 / 14 | 500 (seçili 600) | Alt menü |

Markdown: `#` 24/32 800, `##` 20/28 700, `###` 17/24 600; kod 14/22 monospace, zemin `surfaceMuted`.

---

## 3. Boşluk, köşe, gölge ve boyutlar

### 3.1 Boşluk (`AppSpacing`)

`xxs` 4 · `xs` 8 · `sm` 12 · `md` 16 · `lg` 20 · `xl` 24 · `xxl` 32 · `xxxl` 48.
Ekran kenarı: telefon 20, tablet 24, web 32. Kartlar arası 12. Bölümler arası 24.
Sekme listelerinin sonunda **120** boşluk (`navClearance`): içerik yüzen menünün arkasından kayar ama son kart menünün altında kalmaz.

### 3.2 Köşe yarıçapları (`AppRadius`)

| Token | dp | Kullanım |
|---|---|---|
| `sm` | 12 | İkon kutuları, kod blokları |
| `md` | 16 | Küçük kartlar (not, klasör, "New folder"), butonlar, input'lar, haftalık şerit |
| `lg` | 24 | Büyük kartlar (AI kartı, koyu asistan kartı, profil kartı), AI önizleme kutusu, dialog |
| `sheet` | 28 | Bottom sheet üst köşeleri |
| `nav` | 32 | Yüzen alt menü |
| `pill` | 999 | Haplar, etiketler, arama çubuğu, araç çubuğu, rozetler |

### 3.3 Gölgeler (`AppShadows`, yalnızca açık tema)

| Token | Değer | Kullanım |
|---|---|---|
| `soft` | 0 4 12, `#18181B` %6 | Arama çubuğu, araç çubuğu |
| `floating` | 0 8 24, `#18181B` %12 | Yüzen alt menü |
| `raised` | 0 6 14, `#F26430` %35 | Turuncu + düğmesi |

Kartlar gölgesiz, 1 dp `border` kenarlıklıdır.

### 3.4 Boyutlar (`AppSizes`)

Dokunma alanı ≥ 48 · ana buton 52 · ikincil buton 48 · input ve arama 52 · hap ≥ 36 · üst bar 56 (sekmelerde 64) · yüzen menü 68 · + düğmesi 52 · not ikon kutusu 40 · klasör çizim dairesi 64 · araç çubuğu 52.

### 3.5 Desenler ve çizimler

- **Taralı desen** (`StripedPainter`): 45° çizgiler, kalınlık 6, aralık 6. AI çalışırken hareket eden ilerleme çubuğunda (`StripedProgressBar`, `primary` çizgi, `primaryLight` zemin) ve Statistics grafiklerinde kullanılır. "Reduce motion" açıkken çubuk durur.
- **Kesikli kenarlık** (`DashedBorderPainter`): 1.5 dp, 6 çizgi / 5 boşluk; "New folder" kartında.
- **Editoryal çizimler:** Home'daki AI kartında üst üste notlar ve kıvılcım; klasör kartlarında daire içinde klasör adına uygun ikon (kod, okul, ampul, bilim, iş, kitap, seyahat, kalp). Gerçek illüstrasyon dosyaları geldiğinde bu yerlere konur.

---

## 4. Bileşenler

### 4.1 Butonlar

| Bileşen | Görünüm |
|---|---|
| Ana buton (`FilledButton`) | Yükseklik 52, köşe 16, `primary`, metin `labelLarge` |
| İkincil (`OutlinedButton`) | Yükseklik 48, köşe 16, 1 dp `border`, metin `primaryText` (AI'da Replace) |
| Metin buton | `primaryText`, `labelLarge` |
| İkon buton | 48 × 48, tooltip zorunlu |

### 4.2 Hap (`QelvoriPill`)

Tam yuvarlak, en az 36 yükseklik, yatay 16 iç boşluk, `labelMedium`, isteğe bağlı 18 dp ikon.
Seçili: `primary` zemin, `onPrimary` metin. Seçili değil: `primaryLight` zemin, `onPrimaryLight` metin.
Kullanım: Home filtreleri, AI işlemleri, etiketler, "New tag".

### 4.3 Arama çubuğu

Yükseklik ~52, tam yuvarlak, `surface` zemin, açık temada `soft` gölge (koyu temada kenarlık), solda 22 dp arama ikonu.
Dokununca Search ekranı açılır. Sonuçlarda eşleşen kelimeler `primaryLight` zemin + `primaryText` 800 ağırlıkla vurgulanır.

### 4.4 Kartlar

**Not kartı:** köşe 16, 1 dp kenarlık, iç boşluk 14/12; solda 40 dp `primaryLight` kutu içinde `primaryText` belge ikonu; başlık `titleSmall`, önizleme 2 satır, kuluçkadaysa Vori'li rozet ("Incubating · 1/3"), zaman ve etiketler; sağda yıldız ve ⋮ (Archive / Move to trash). Sola kaydırınca çöp kutusu + "Undo".

**Klasör kartı:** köşe 16, grid'de en-boy oranı 0.95. Ortada 64 dp daire (klasör rengi %14) içinde 30 dp ikon, altında ad (`titleSmall`, ortalı) ve `primaryLight` not sayısı hapı ("3 notes"). Sağ üstte ⋯ (Rename / Delete).

**"New folder" kartı:** grid'in ilk kartı; klasör kartları gibi `surface` zemin, %60 opak `primary` kesikli kenarlık, ortada 52 dp turuncu daire içinde +, altında "New folder" (`textPrimary`).

**AI kartı (Home):** köşe 24, AI gradient'i, iç boşluk 20; başlık "Your knowledge is growing" (`titleLarge` 800), açıklama, `surface` zeminli, `primaryText` yazılı "Open latest note" hapı; sağda 96 dp not çizimi. Dokununca son not açılır.

**Asistan kartı (Home):** köşe 24, `surface` zemin ve 1 dp `border`, 44 dp turuncu daire ikon, "Ask your AI assistant", örnek soru, sağda ok; AI Assistant ekranını açar.

**İstatistik kartı:** köşe 16, `surface`, 36 dp `primaryLight` ikon kutusu, değer `headlineSmall` 800, etiket `bodySmall`.

### 4.5 Alt menü — `QelvoriBottomBar`

Kubbe gibi hafifçe yukarı kavisli üst kenarı olan beyaz bir çubuk, dört sekme ve ortada yukarı taşan yuvarlak bir düğme.
Tekrar kullanılabilir widget: `shared/widgets/qelvori_bottom_bar.dart` (`items`, `currentIndex`, `onTap`, `centerIcon`, `onCenterTap`, `centerTooltip`).

```
Scaffold(extendBody: true)
└─ bottomNavigationBar: QelvoriBottomBar (yükseklik 18 kubbe + 76 + cihazın alt boşluğu)
   └─ Stack(clip: none)
      ├─ _DomePainter: surface zemin; üst kenar quadratic eğri (uçlar 18, orta 0);
      │  açık temada yumuşak gölge (elevation 10, #18181B %15), koyu temada border çizgisi
      ├─ Row: Home · Knowledge · [orta boşluk 82] · Favorites · Profile
      │  her sekme: ikon 26 + 4 + yazı 12 sp; seçili: dolu ikon `primary`, yazı `primaryText` 600;
      │  seçili değil: ince ikon ve yazı `textSecondary`; ikon değişimi 150 ms
      └─ Orta düğme (18 dp yukarı taşar): 74 dp `surface` halka (1 dp border, açık temada gölge 0 6 16)
         içinde 60 dp `primary` (mercan) daire, ortada 30 dp `onPrimary` `add_rounded`, tooltip "New note"
```

İçerik çubuğun arkasından kayar; sekme listelerinin sonunda 120 dp boşluk bırakılır (`navClearance`). Seçili sekmeye tekrar dokunmak o sekmenin başına döner.

### 4.6 Üst bar

Zemin `background`, gölgesiz, başlık sola hizalı. Sekmelerde yükseklik 64 ve `headlineSmall`; açılan ekranlarda 56 ve `titleLarge`.

### 4.7 Sheet, dialog, snackbar, rozet

- **Bottom sheet:** `surface`, üst köşe 28, tutamaç 32 × 4.
- **Dialog:** köşe 24.
- **Snackbar:** floating, köşe 14, `snackbar` zemin, 1 dp `border`, metin `textPrimary`, aksiyon `primaryText`; açık temada hafif gölge (elevation 6). "Undo" varsa 4 sn sonra kapanır.
- **Tooltip:** `snackbar` zemin, köşe 8, 1 dp `border`, açık temada `AppShadows.soft`; metin `labelSmall` `textPrimary`.
- **AI hakkı rozeti** (`AiUsageBadge`): kapsül, `primaryLight` zemin ve `onPrimaryLight` metin, ⚡ ikon, "47 / 50 left"; 5 ve altında `errorLight` zemin + `error` metin. Değer `GET /api/v1/ai/usage`'dan gelir, her AI isteğinden sonra yenilenir.

### 4.8 Durum ekranları

Yükleme: 32 dp `primary` spinner. Boş durum: 88 dp `primaryLight` daire, 40 dp ikon, başlık, açıklama, isteğe bağlı buton. Hata: mesaj + "Try again".

---
## 5. Ekranlar

Her ekran için yükleme, veri, boş durum, hata ve bağlantı yok durumları tasarlanır.
Widget ağaçları telefon yerleşimini gösterir; tablet ve web farkları §6'dadır.

### 5.1 Splash

`background` → `primaryLight` dikey gradyan zemin; ortada 170 dp maskot Vori, `displaySmall` "QELVORI" (`primaryText`, harf aralığı 3), altında "Your knowledge, always with you." ve 24 dp spinner.
Kayıtlı oturum ve onboarding bilgisi okunurken gösterilir. Oturum ya da hatırlanan misafir varsa Home, onboarding bu cihazda görülmediyse Onboarding, değilse Login. Süresi dolmuş misafir bunun tek istisnasıdır: süre bittikten sonraki ilk açılışta Login gelir (bkz. Misafir modu).
**Oturum kontrol edilemezse:** Kayıtlı oturum açılışta sunucuya sorulur (`/auth/me`). Sunucuya ulaşılamazsa ya da cevap gecikirse uygulama sonsuza kadar beklemez ve kendi kendine yeniden denemez. Spinner'ın yerine sebep yazılır ("Could not reach the server. Check your connection and try again." ya da "This is taking longer than usual. Please try again in a moment."; bodyLarge, `textPrimary`), altında "You are still signed in. Vori will pick up where you left off." (bodySmall, `textSecondary`) ve **Try again** (FilledButton.icon, refresh ikonu) çıkar. Vori bu sırada biraz endişeli bakar (`mood` -0.3, gözler açık). Oturum silinmez; Try again oturumu bir kez daha kontrol eder ve sunucu geri geldiyse Home açılır. Oturum yalnızca sunucu açıkça reddederse (401) kapanır ve Login gelir.

### 5.2 Onboarding

Üç kaydırmalı sayfa; her birinde 210 dp `primaryLight` daire içinde farklı pozda Vori (sola bakıyor, yana bakıyor, gülümsüyor) ve çevresinde sayfanın konusunu anlatan üç beyaz ikon baloncuğu, `headlineMedium` başlık ve kısa açıklama:
1) "Write it down" — notes, ideas and research in one place. 2) "Keep it organized" — folders, tags and search. 3) "Grow it with AI" — summarize, explain, rewrite and ask.
Sağ üstte "Skip". Sayfa göstergesi: seçili 24 × 8 turuncu kapsül, diğerleri 8 dp `border` nokta. Altta tam genişlik turuncu "Next" (son sayfada "Get started") ve metin buton "I already have an account" (→ Login).
**Önce misafir:** "Get started" ve "Skip" kayıt sormadan 7 günlük misafir denemesini başlatıp doğrudan Home'u açar; beklerken butonda 20 dp spinner döner. Deneme başlatılamazsa (bağlantı yok, aynı ağdan günlük misafir sınırı dolu) Login açılır ve nedeni snackbar'da yazar.
Hangi yolla çıkılırsa çıkılsın, ya da kullanıcı giriş yaparsa, bu cihazda bir daha gösterilmez (`onboarding_seen`).

### 5.3 Login / Register

Zemin `primaryLight`. Üstte "QELVORI" (titleLarge 800, `primaryText`, harf aralığı 3), altında **maskot Vori**, onun alt kısmını örten beyaz form kartı (köşe 24, soft gölge, 26 dp yukarı kaydırılmış).

```
Scaffold(background: primaryLight) → SafeArea → Center → SingleChildScrollView(padding 20) → ConstrainedBox(max 420)
├─ "QELVORI"
└─ FoxMascot(size 220, card: …) → Stack
   ├─ Vori'nin arka katmanı (kafa, gövde, bacaklar) · altında 26 dp yukarı kaydırılmış kart
   ├─ ön katman: patiler kartın üst kenarına tutunur (IgnorePointer)
   └─ Material kart(surface, köşe 24) → Padding(20, 24, 20, 16)
   ├─ Register: başlık (headlineSmall) "Create your account" · açıklama; Login: başlık ve açıklama yok, kart doğrudan alanlarla başlar
   ├─ [Hata kutusu]
   ├─ Login:    Email · Password · sağa yaslı "Forgot password?" · Row(☐ Remember me · "Sign in") · "No account yet? Create one"
   └─ Register: Name · Email · Password · "Create account" · "Already have an account? Sign in"
```

**Vori (tilki maskot, `FoxMascot`)** çizim değil, şeffaf PNG katmanlarından oluşan bir illüstrasyondur. Kaynak görsel `mobile/assets/images/fox/raw/fox.png` (uygulamaya paketlenmez); katmanlar `mobile/tool/split_fox.py` ile üretilir (`python3 tool/split_fox.py`), kenarlarında hale bırakılmaz:

| Dosya | Ne |
|---|---|
| `fox_head.png` | Kulaklarıyla baş, çenenin altındaki kavisten kesilmiş (gövde, omuz ve kuyruk yok, kenar 1,5 px yumuşak); göz bebekleri silinmiş, göz akı dolu |
| `fox_pupil.png` | Işık parlamalı göz bebeği; iki göz için de kullanılır |
| `paw_idle_right.png` | Kartın üst kenarına tutunan tombul sağ pati ucu: üstü yuvarlak ve yumuşakça silikleşir (çene kürkünün altına girer), %15 geniş, altında görsele işlenmiş hafif gölge |
| `paw_idle_left.png` | Aynı pati, sol yanağın altında yan yatmış: yayvan bir C/U kavisiyle içe kıvrılır ve 30° döndürülmüştür; kartın üst çizgisine yaslanır, temas gölgesi bu çizgidedir |
| `paw_cover_left/right.png` | Alttan kalkıp gözleri kapatan kol ve pati |
| `paw_peek_right.png` | Şifre gösterilince kartın kenarına dönen sağ pati |

Katman sırası (`Stack`): 1) baş, 2) gözler (göz bebeği gözün ovaline kırpılır; göz kapağı gözden %34 büyük bir ovalde iner, böylece çizimdeki göz konturunu da örter; ovalin dış kısmı (yarıçapın %82'sinden sonrası) çevredeki kürke doğru saydamlaşır, kapağın kenarı seçilmez. Kapak, iki göz arasındaki düz kürkten, gözün biraz yukarısından (`lidFurLift`, burnun üstü karışmasın diye) kesilir, dolayısıyla çevresiyle aynı dokudadır. Kapağın kenarı gerçek bir göz kapağı gibi gözün iki köşesine (yanların ortası) menteşelidir: açıkken gözün üst kıvrımıyla çakışır, kapanırken ortası aşağı sarkar (yarıda düz, sonunda ︶). Kirpik çizgisi tam bu kenarın üzerindedir, ikisi tek parça hareket eder; kapak ve kirpik kırpmanın ilk anında birlikte belirir. Alt kapak da aynı kürkten, gözün alt kıvrımından biraz kalkar ve tam kapanınca üst kapakla kirpik çizgisinde buluşur (`lidShut` = gözün %80'i); böylece gözden hiçbir şey kalmaz ve kapalı göz kürkün içinde aşağı kavisli bir çizgiye (︶) dönüşür), 3) beyaz kart (başın altını %7,5 örter), 4) pati uçları kartın önünde (alt yarıları kartın üstüne taşar, bastıkları yere temaya göre ayarlanan yumuşak temas gölgesi düşer), 5) başın çene bandı (gözlerin altından kartın kenarına kadar) pati uçlarının önüne bir kez daha çizilir, böylece patiler çenenin altından ve yanlarından uzanıyormuş gibi görünür; bu bant başla aynı nefes, zıplama ve sallanma hareketini yapar, 6) kalkık kollar en önde; kartın kenarında kesilir, böylece kartın arkasından çıkıyormuş gibi görünür. Pati uçları yanak tüylerinin alt dış hizasındadır (göz bebeklerinin hizasından her biri 11 px dışarıda); kartın üst iç boşluğu bu yüzden 32'dir (`AppSpacing.xxl`). Yerleşim oranları `FoxLayout` içinde, başın genişliğine göredir. Ruh hâli (`mood`, -1 üzgün … 1 mutlu) göz kapaklarını biraz indirir: mutluyken en fazla %25 (`FoxLayout.happyLid`), üzgünken %30 (`sadLid`). Mutluluk hafif kalır; kapaklar daha aşağı inince çizim mutlu değil uykulu görünür. Kartsız kullanımda (splash, onboarding, asistan) yalnızca baş ve gözler görünür. Görseller açık ve koyu temada aynıdır.

Davranışları (`FoxFormTracker` form alanlarını izler, geçişler 280 ms):

| Durum | Vori |
|---|---|
| Boşta | Düz bakar; iki pati ucu kartın üst kenarından sarkar (karta hafif gölge düşer); 3–4 sn'de bir göz kırpar (kapak 90 ms'de hızlanarak iner, 40 ms kapalı kalır, 170 ms'de yavaşlayarak kalkar; altı kırpmada bir, hemen ardından ikinci bir kırpma gelir), baş 3 sn'lik döngüde 0,99–1,01 arasında nefes alır |
| Fare / sürükleme | Giriş, kayıt ve şifremi unuttum ekranlarının tamamı (`FoxGazeArea`: `MouseRegion` + `Listener`) imleci izler. Her göz bebeği kendi göz merkezinden imlece doğru (`atan2`) bakar; kayma en fazla 4.5 px'tir (220 dp genişliğindeki Vori için; boyutla ölçeklenir), yakındaki imlece yalnızca hafifçe kayar. Hangisi en son hareket ettiyse o yönetir: fare oynayınca imleç, klavyeyle yazınca metin. İmleç pencereden çıkınca göz bebekleri 250 ms'de yumuşakça dinlenme yerine (ya da yazılan metnin sonuna) döner. Şifre gizliyken izlemez; şifre gösterilince yalnızca açık sağ göz izler |
| E-posta / ad yazılırken | Göz bebekleri yazı uzadıkça sağa kayar ve aşağı bakar (120 ms). Alan odakta olduğu sürece sağ pati bileğinden (üst ucu) -8° ile +8° arasında sürekli sallanır ve 2–3 px sıçrar (350 ms, `easeInOut`, `repeat(reverse: true)`); alandan çıkınca yumuşakça (300 ms) karta geri döner. Sol pati ve çene katmanı sabit kalır; "animasyonları azalt" açıkken sallanmaz |
| Şifre alanında | Pati uçları bırakıp kaybolur; iki kol kartın arkasından `easeOutBack` (280 ms) ile yükselip gözleri tamamen kapatır |
| "Show password" | Sol kol sol gözü kapatmaya devam eder, sağ kol iner ve sağ pati kartın kenarına tutunur; açık kalan göz bebeği şifre satırını izler |
| Giriş/kayıt gönderildi | Göz kapakları yarıya iner, baş hafifçe zıplar |
| Hatalı form ya da sunucu hatası | Göz kapakları biraz iner, başını sallar; 2.5 sn sonra sakinleşir |

"Reduce motion" açıkken göz kırpma ve nefes alma durur. Ekran okuyucu Vori'yi durumuyla birlikte okur ("Vori is covering its eyes"); dinlenirken "Vori, the QELVORI mascot".

**Remember me:** işaretli değilse oturum bu cihazda bir sonraki uygulama açılışında kapanır. Şifreler eşleşmezse "Passwords don't match".
Google ile giriş ve "Forgot password" backend hazır olunca eklenir.

**Forgot password** (`/forgot-password`): aynı Vori'li kart, üç adım; başlık ve açıklama adıma göre değişir.
1. "Forgot your password?" — Email (giriş ekranında yazılan e-posta gelir) · "Send code" · "Back to sign in".
2. "Check your email" — ortalı, harf aralığı geniş 6 haneli kod alanı (yalnızca rakam); altı hane girilince kendiliğinden doğrulanır · "Verify code" · "Resend code" (60 sn geri sayımla pasif) · "Change email". Kod yanlışsa hata bandı ve üzgün Vori.
3. "Choose a new password" — New password · Confirm new password (Vori gözlerini kapatır) · "Reset password" · "Back". Başarılı olunca giriş yapılmış olarak Home açılır, "Password reset. Welcome back!" mesajı çıkar.

### 5.4 Home

```
Scaffold → SafeArea(bottom: false) → RefreshIndicator → ListView(padding 20, 12, 20, 120)
├─ Row: tarih "Friday, 13 November" (labelMedium textSecondary) · Spacer · avatar 40 (`primary` daire, `onPrimary` harf; Profile'a gider)
├─ 12 · "Good afternoon, Ceyda 👋" (titleMedium textSecondary)
├─ 4  · "What are we exploring today?" (headlineMedium 800)
├─ 20 · Arama çubuğu
├─ 20 · Haftalık şerit: son 7 gün; not yazılan günler dolu turuncu daire (34 dp), bugün turuncu halka
├─ 20 · AI kartı (turuncu)
├─ 12 · Asistan kartı (`surface`, border)
├─ 24 · "Recent notes" + "See all →"
├─ 8  · Yatay haplar: All · Recently edited (son 7 gün) · Favorites
└─ 12 · En fazla 5 not kartı, aralık 12
```

"AI processed" filtresi, sunucu bu bilgiyi kaydetmeye başladığında eklenecek.

### 5.5 My Knowledge

```
Scaffold
├─ AppBar(64): "My Knowledge" · tune ikonu → Archive, Trash
└─ RefreshIndicator → CustomScrollView
   ├─ Arama çubuğu (padding 20)
   ├─ Idea Arena kartı (tam genişlik, primaryLight, köşe AppRadius.md): Vori (56) · "Idea Arena" (titleSmall)
   │  ve "Let two notes debate. Vori referees." (bodySmall), ikisi onPrimaryLight · sağda 36 dp turuncu
   │  daire içinde forum ikonu; dokununca iki not seçme sheet'i açılır (bkz. 5.15)
   ├─ 12 · CV Tailor kartı (aynı görünüm): "CV Tailor" · "Tune your CV to a job posting. Only what you
   │  approve changes." · iş çantası ikonu; dokununca /cv-tailor açılır (bkz. 5.17)
   ├─ 20 · 2 sütunlu bento grid (maxCrossAxisExtent 240, aralık 12, oran 0.95):
   │  "New folder" kartı (ilk) · klasör kartları
   ├─ "Tags" başlığı · yatay kaydırılan etiket hapları "#redis · 3" (dokun: aç, ⋯: Rename/Delete) · "New tag" hapı
   └─ "All notes (67)" · not kartları · alt boşluk 120
```

### 5.6 Folder, Tag, Favorites, Archive listeleri

```
Scaffold
├─ AppBar: başlık klasör adı / "#tag" / "Favorites" (sekme stili) / "Archive";
│          klasörde radar ikonu ("Find gaps", §5.20); klasör ve etikette more menüsü (Rename, Delete)
├─ FAB.extended("New note", edit_outlined) — Favorites ve Archive'da yok
└─ RefreshIndicator → ListView.separated(padding 16, 8, 16, 96; aralık 10) → QelvoriNoteCard
   └─ klasörde listenin sonunda: FolderGhosts (hayalet notlar, §5.20)
```

Boş durumlar: Favorites "No favorites yet", Archive "The archive is empty", klasör "This folder is empty", etiket "No notes with this tag".
Bu ekranlarda yeni not, o klasöre girer veya o etiketi alır.

### 5.7 Markdown not editörü

```
Scaffold (zemin surface)
├─ AppBar(56)
│  ├─ Geri
│  ├─ Kayıt durumu: "Saving…" (12 dp spinner) / gri ✓ "Saved" (textDisabled ikon)
│  └─ Favori yıldızı · Edit/Preview segment anahtarı (kalem / göz ikonları) · ⋮ (Writing X-ray anahtarı, Opposite universe, Stress test, Incubate (3 days) / Stop incubation, Share, Archive, Move to trash)
└─ SafeArea → Column
   ├─ Kaydedilemediyse tam genişlik hap şerit: ☁̸ "Couldn't save · Retry" (primaryLight zemin, primaryText) — dokununca tekrar kaydeder
   ├─ Başlık (headlineSmall 800) · klasör/etiket chip'leri · Divider
   ├─ İçerik (bodyLarge 16/26) veya Markdown önizleme (`ContextMarkdown`, akıllı zaman blokları dahil)
   └─ Alt alan:
      ├─ Yazarken: yüzen Markdown araç çubuğu (kapsül, yükseklik 52, kenarlık + soft gölge)
      │  # · B · I · liste · kod · saat ikonu "Insert smart time block" (yatay kaydırılır) · turuncu "AI" hap düğmesi
      │  (TextFieldTapRegion: dokunmak seçimi ve klavyeyi kapatmaz)
      └─ Yazmıyorken: AI paneli — primaryLight kutuda Summarize · Rewrite · Explain · More, altında "Edit with AI"
```

Biçimlendirme kuralları: kalın/italik seçimi `**`/`*` ile sarar, seçim yoksa "text" yer tutucusunu seçili ekler; başlık ve liste satır başına eklenir, tekrar basınca kaldırılır; kod tek satırda `` ` ``, çok satırda ``` bloğu.

#### Akıllı zaman blokları (Context-Aware Notes)

Notun bir kısmı yalnızca belirli saatlerde ya da günlerde öne çıkar. Markdown içinde:

```
:::context[morning]
- Review the day's plan
:::
```

| Bağlam | Etiket | Aktif | İkon |
|---|---|---|---|
| `morning` | Morning | 06:00–12:00 | wb_twilight |
| `afternoon` | Afternoon | 12:00–18:00 | wb_sunny |
| `evening` | Evening | 18:00–02:00 (gece yarısını aşar) | nights_stay |
| `night` | Night | 02:00–06:00 | bedtime |
| `weekday` | Weekdays | Pazartesi–Cuma | work |
| `weekend` | Weekend | Cumartesi–Pazar | weekend |

- Birden çok bağlam virgülle birleşir: `:::context[weekend, morning]`; blok hepsi aynı anda tutunca aktiftir. Saat cihazın yerel saatidir.
- Adlar büyük/küçük harfe ve boşluğa duyarsızdır. Tanınmayan bağlam, boş köşeli parantez ya da kapanmayan blok normal metin kalır: bir yazım hatası notu gizlemez. Kod bloğu içindeki `:::` işaretleri yok sayılır.
- **Ekleme:** araç çubuğundaki saat ikonu alttan bir pencere açar ("Insert smart time block", açıklama "In preview, the block is open only at this time; otherwise it is folded."). Her satır: primaryLight daire içinde bağlam ikonu · etiket · saat aralığı. Seçim varsa bloğun içine alınır, yoksa "Shown in the morning" gibi bir yer tutucu seçili eklenir; blok her zaman kendi satırlarında durur.
- **Preview:**
  - Aktif blok: solda 3 dp primary çizgi, üstte primaryLight hap "☀ Morning · active now" (labelSmall, onPrimaryLight), altında içerik.
  - Pasif blok: surfaceMuted zemin, köşe AppRadius.md; bağlam ikonu (textSecondary) · "This block is active in the evening" (bodySmall, textSecondary) · sağda "Show all". "Show all" bütün pasif blokları %50 opaklıkla açar ve düğme "Hide" olur.
  - Ekran açıkken görünüm dakikada bir yenilenir; saat sınırı geçince (ör. 12:00) blok kendiliğinden katlanır ya da açılır.
  - Ekran okuyucu aktif bloğu "Smart time block, Morning, active now", düğmeyi "Show all n blocks for other times" diye okur.
- Edit modunda bloklar ham metin olarak görünür. Not kartlarındaki kısa önizlemede `:::context[...]` ve `:::` satırları gösterilmez.
- Bloklar notun Markdown metninin parçasıdır: arama ve AI işlemleri notun tamamını görür, sunucu tarafında değişiklik yoktur.

#### Yazma Röntgeni (Writing X-ray)

Not yazılırken her satır için cihazda üç ölçü tutulur; sunucuya hiçbir şey gitmez:

| Ölçü | Nasıl |
|---|---|
| `pause_duration_ms` | İki düzenleme arasında **5 sn veya daha uzun** ara, sonra yazılan satıra eklenir (imlecin vardığı satır; Enter'dan sonra yeni satır). Tek bir ara en fazla **2 dk** sayılır. Yazı alanından çıkınca ya da uygulama arka plana geçince saat durur. |
| `backspace_count` | Satırdan silinen karakter sayısı. Metnin önceki ve sonraki hâli karşılaştırılarak bulunur, her klavyede çalışır. |
| `rewrite_count` | Art arda **en az 5 karakter** silip yeniden yazmak ya da en az 5 karakterlik seçili bir ifadenin üzerine yazmak. Küçük yazım düzeltmeleri sayılmaz. |

- Satırlar düzenlemeyle kayınca (üste satır eklenince) ölçüler satırla birlikte gider; not yeniden açılınca satır metnine göre eşlenir.
- AI sonucu ya da akıllı zaman bloğu gibi uygulamanın kendi yaptığı değişiklikler sayılmaz.
- **Saklama:** `shared_preferences`, not başına `telemetry_<noteId>` anahtarında küçük bir JSON (`{"v":1,"lines":[{"t":metin,"p":ms,"b":silme,"r":yeniden}]}`); yalnızca ölçüsü olan satırlar tutulur. Yazarken her tuşta değil, son değişiklikten 2 sn sonra, moddan ya da nottan çıkınca ve uygulama arka plana geçince yazılır. Mobil, masaüstü ve web'de aynı çalışır.
- **Silme:** not çöp kutusundan kalıcı silinince ya da çöp kutusu boşaltılınca ilgili anahtarlar da silinir; "Clear X-ray data" o notun verisini siler.

**Açma:** ⋮ menüsünün ilk satırı "Writing X-ray" (termometre ikonu + `Switch`; menü en az 264 dp). Açıkken Edit/Preview anahtarında hiçbiri seçili değildir; birine basmak röntgenden çıkar.

```
WritingXray (içerik alanının yerine)
├─ Üst satır: "Tap a line to see how it was written." (bodySmall textSecondary) · "Less ▪▪▪▪ More" (12 dp kareler)
├─ Satırlar (salt okunur, bodyLarge, köşe 6, dikey 3 dp boşluk); zemin ısı seviyesine göre:
│  0 boş · 1 warning %16 · 2 warning %32 · 3 primary %30 · 4 primary %52
│  seviye = satır puanı / en yüksek puan × 4 (yukarı yuvarlanır); puan = sn düşünme + 10 × yeniden yazma + 0,5 × silinen karakter
├─ Seçili satır: 1,5 dp primary çerçeve; altta bilgi kartı (surface, primary çerçeve, termometre ikonu):
│  "You thought for 38 s on this line and rewrote it 4 times." · varsa "12 characters deleted"
│  (yalnız düşünme / yalnız yeniden yazma / yalnız silme / "You wrote this line in one go.")
└─ Sağda "Clear X-ray data" metin butonu → "X-ray data cleared"
Veri yoksa: primaryLight daire içinde termometre · "No writing data yet" · açıklama
```

Ekran okuyucu her satırı metni ve bilgi cümlesiyle okur.

#### Fikir Kuluçkası (Idea Incubator)

Tek cümlelik ham bir fikir üç günde olgunlaşır: notun sonuna her gün `---` ayırıcıyla yeni bir AI katmanı eklenir.

| Aşama | Ne zaman | Başlık |
|---|---|---|
| 1/3 | "Incubate (3 days)"a basınca hemen | `## Day 1 · Problem & audience` |
| 2/3 | 24 saat sonra | `## Day 2 · Technical & operational challenges` |
| 3/3 | 48 saat sonra → "Incubated · 3/3" | `## Day 3 · First 3 steps` |

- **Başlatma:** ⋮ menüsünde "Incubate (3 days)" (egg ikonu; not hiç kuluçkaya alınmadıysa). Not önce kaydedilir; boşsa "Write the idea first, then let it incubate." Beklerken diyalog: Vori (96) · "Vori is thinking about your idea…" · "Day 1: the problem and who it is for." · ilerleme çubuğu. Gelince içerik güncellenir ve "Day 1 is in. Vori adds the next layer tomorrow." gösterilir.
- **Durdurma:** kuluçka sürerken menüde "Stop incubation" → "Incubation stopped. The layers so far stay in the note." Eklenen katmanlar notta kalır; durdurulan not yeniden başlatılabilir, tamamlanmış (3/3) not başlatılamaz.
- **Sonraki katmanlar:** sunucudaki saatlik iş (açılıştan 2 dk sonra, sonra saatte bir) ve uygulama: not listesi yüklenince ya da aşağı çekilip yenilenince, sırası gelmiş notlar için `incubate-step` bir kez istenir (sunucu her zaman açık olmadığı için). Son 15 dakikada düzenlenmiş nota katman eklenmez; bir sonraki saate kalır.
- **Sınırlar:** her katman 1 AI isteği sayılır; günlük limit doluysa katman bir sonraki saate ertelenir. Aynı anda en fazla 5 not kuluçkada olabilir (409 "Up to 5 notes can incubate at a time…"). Misafirde menü yükseltme penceresini açar ("Letting ideas incubate needs an account…").

**Rozet (`IncubationBadge`):** kapsül, `primaryLight` zemin, solda 18 dp hareketsiz Vori yüzü (`VoriFace`: baş + göz bebekleri, animasyonsuz; listelerde hafif), "Incubating · 1/3" (`labelSmall` 700, `onPrimaryLight`, gerekirse kısalır). Tamamlanınca `primary` zemin, `onPrimary` yazı, "Incubated · 3/3" ve ✓. Ekran okuyucu: "Idea incubating, 1 of 3 layers".

**Şerit (`IncubationStrip`, editörde başlık ve klasör/etiket satırının altında):** rozet · üç 8 dp nokta (dolu `primary`, boş `border`) · "Next layer in 18 h" / "Next layer in 12 min" / "Next layer any moment" / "All 3 layers are in" (`labelSmall`, `textSecondary`).

### 5.8 AI işlem menüsü

```
BottomSheet
├─ Row: ✨ "AI" (titleLarge) · Spacer · AI hakkı rozeti
├─ "On the selected text" / "On the whole note"
└─ Üç bölüm, her biri küçük başlık + yatay kaydırılan haplar (ikonlu):
   ├─ Summary:  Summarize · Short summary · Main idea · Bullet points
   ├─ Edit:     Rewrite · Make more professional · Simplify
   └─ Generate: Expand · Continue writing · Explain · Ask AI
```

### 5.9 AI sonuç önizleme

```
BottomSheet (en fazla %80)
├─ Row: ✨ işlem adı (titleLarge) · AI hakkı rozeti
├─ Yükleniyor: taralı, hareketli ilerleme çubuğu + "Thinking…"
├─ Hata: hata kutusu + "Try again"
└─ Sonuç:
   ├─ primaryLight zeminli, %35 turuncu kenarlıklı, köşe 24 kutu içinde Markdown
   ├─ Row: Replace (OutlinedButton, değiştirebiliyorsa) · Insert (turuncu ana buton)
   └─ Copy · Regenerate · Cancel (metin butonlar)
```

AI notu kendisi değiştirmez; kullanıcı Insert ya da Replace'e basana kadar not aynı kalır.

### 5.10 AI Assistant (sohbet)

**Amaç:** Kullanıcının kendi notlarından cevap veren asistan. Genel bir chatbot değildir.

```
Scaffold
├─ AppBar: Geri · robot/sparkle ikonu + "AI Assistant" · More (Clear chat)
├─ Kapsam seçici: SegmentedButton, yükseklik 40, kapsül → "My Knowledge" | "General AI"
│  "My Knowledge" RAG hazır olana kadar pasif ve "Coming soon" etiketli
├─ Expanded → mesaj listesi (ListView, padding 16, aralık 12)
│  ├─ Boşken: avatar 96 · "Hi Ceyda! 👋" headlineSmall · "What would you like to learn from your knowledge?" ·
│  │          öneri chip'leri (2 kolon, köşe 16, zemin surface, kenarlık border, bodySmall)
│  ├─ Kullanıcı mesajı: sağda, en fazla %80 genişlik, zemin primary, metin beyaz bodyLarge,
│  │                    köşeler 20 (sağ alt 6), iç boşluk 14 × 10
│  └─ AI cevabı: solda, zemin surface + border, köşeler 20 (sol alt 6), MarkdownWidget
│     ├─ "Sources" başlığı labelSmall textSecondary
│     ├─ Kaynak hapları (Source pills): yatay liste, belge ikonu + not başlığı, primaryLight zemin, dokununca notu açar
│     ├─ (V2.5) Web kaynakları ayrı grupta, link ikonu ile
│     └─ Aksiyonlar: Copy · Save as note · Try again (ikon buton 40)
└─ Giriş çubuğu: SafeArea → Row(padding 12)
   ├─ Expanded → TextField("Message..."), kapsül, 1–4 satır
   └─ Gönder butonu: daire 48, primary, ikon send beyaz; boşken pasif
```

Cevap kişisel notlardan geliyorsa kaynak notlar her zaman gösterilir. Notlarda olmayan bilgi notlara atfedilmez.

### 5.11 Search

```
Scaffold
├─ AppBar: Geri · TextField(autofocus, "Search notes", kenarlıksız) · temizle (×);
│          altta 2 dp LinearProgressIndicator (arama sürerken)
├─ Filtre chip'leri: Notes · Folders · Tags (padding 16, aralık 8)
└─ İçerik:
   ├─ Boş sorgu: ortada "Type to search the titles and text of your notes." (+ son aramalar, isteğe bağlı)
   ├─ Sonuç yok: 'No notes match "kafka".'
   └─ Sonuçlar: ListView, her sonuç ListTile
      ├─ title: not başlığı titleSmall
      ├─ subtitle: snippet bodySmall, eşleşen kelimeler 800 + `primaryText` + zemin `primaryLight`
      └─ trailing: arşivdeyse archive ikonu (tooltip "Archived")
```

Yazarken 350 ms beklenir; eski sorgunun geç gelen cevabı yenisinin sonucunu ezmez.

### 5.12 Trash

AppBar "Trash" + "Empty trash" metin butonu. Üstte bilgi: "Notes in the trash are deleted for good after 30 days." (bodySmall).
Her öğe: başlık, "Deleted 2 h ago", Restore ve "Delete for good" ikon butonları. Kalıcı silme ve boşaltma onay ister.

### 5.13 Profile ve Settings

```
Scaffold
├─ AppBar(64): "Profile"
└─ ListView(padding 20, 4, 20, 120)
   ├─ Profil kartı: `surface`, 1 dp `border`, köşe 24, padding 20; turuncu 60 dp avatar · ad (titleLarge, textPrimary) · e-posta (textSecondary)
   ├─ 28 · Card: QELVORI Premium (workspace_premium ikonu `primary`, alt satır "Coming soon · get notified"; `/premium?from=profile`) · Statistics · Archive · Trash ("30 days" hapı)
   ├─ 16 · Card: Appearance — System / Light / Dark segment
   ├─ 16 · Card: Change password → ayrı ekran: Current password · New password · Confirm new password · "Save new password"
   │  (başarılı olunca diğer cihazlardan çıkış yapılır, bu cihaz açık kalır)
   ├─ (İleride) AI preferences · Notifications · Security · About
   └─ 28 · "Sign out" ikincil buton
```

**Misafirken:** profil kartında "Guest · Trying QELVORI without an account". Altında `GuestProfileCard`: "Guest mode: 5 days left • 4/15 notes • 2/3 AI today" satırı, not ve günlük AI için ince ilerleme çubukları (dolunca `error` rengi), notların yalnızca cihazda olduğunu söyleyen kısa not ve "Create a free account" / "Sign in" butonları. "Change password" yerine kilitli "Cloud sync & backup" satırı (yükseltme penceresini açar); "Sign out" yerine "Leave guest mode" (notlar cihazda kalır).

### Misafir modu (7 günlük deneme)

| Kural | Değer |
|---|---|
| Süre | İlk misafir girişinden (`guest_started_at`, cihazda kalıcı) itibaren 7 gün |
| Oturum | Hatırlanır (`guest_active`): uygulama yeniden açılınca doğrudan Home gelir. "Leave guest mode" ya da hesaba geçiş bunu siler |
| Süre bitince | Yumuşak kapı: notlar okunur, değiştirilemez (aşağıya bakınız) |
| Notlar | Yalnızca cihazda (`SharedPreferences` içinde JSON); çöp kutusu hariç en fazla 15 |
| Klasörler | En fazla 3 (etiketler serbest) |
| Arama | Cihazdaki notlarda; büyük/küçük harf ve Türkçe harf farkı gözetmez |
| Yapay zekâ | Günde 3 istek: sunucu sayar (cihazdaki sayaç eşitlenir); not metni seçili metin olarak gönderilir; asistanda yalnızca "General AI" |
| Hesap gerektirir | 15 not ve 3 klasör üstü, günde 3 AI üstü, "My Knowledge", bulut eşitleme ve yedekleme |

**Giriş ekranı:** formun altında "or" ayracı ve `OutlinedButton` "Continue as guest (7 days free)"; daha önce misafir olunduysa "Continue as guest (5 days left)"; süre dolunca göz ikonlu "View my notes (read only)" (etkin, notları salt okunur açar). Süre dolunca formun en üstünde `GuestTrialEndedNotice` durur: `primaryLight` zemin, köşe `AppRadius.md`, kutu ikonu, "Your 12 notes are waiting. Create a free account to keep writing; your notes move into it automatically." (`bodySmall`, `onPrimaryLight`; not yoksa "Your 7-day trial has ended.").

**Süre bitince (yumuşak kapı):**
- Süre bittikten sonraki ilk açılışta Login kendiliğinden gelir (`guest_end_shown` bir kez işaretlenir); sonraki açılışlarda misafir doğrudan Home'a girer.
- Notlar, arama, klasör/etiket listeleri ve istatistikler açık kalır. Not yazma ve düzenleme, favori, arşiv, çöp kutusu işlemleri, klasör/etiket oluşturma, adlandırma ve silme, yapay zekâ kapalıdır: dokununca yükseltme penceresi açılır. Koruma cihazdaki depolardadır (`TrialEnded`), arayüz ayrıca girişleri kapatır.
- Editör yalnızca önizlemede açılır: Edit/Preview anahtarı, favori ve ⋮ menüsü yerine yalnızca "Writing X-ray" düğmesi (termometre) görünür; klasör/etiket satırı ve AI paneli yükseltme penceresini açar.
- Yapay zekâ isteği sunucuya gitmeden cihazda durdurulur; sunucu da süresi dolmuş misafir token'ını zaten reddeder.

**Deneme bandı (`GuestTrialBanner`, Home'da "What are we exploring today?" ile arama arasında):** yalnızca misafirde.
- Son 2 gün: `primaryLight` zemin, köşe `AppRadius.md`, kum saati ikonu, "2 days left in your trial" (`labelMedium` 700, `onPrimaryLight`), sağda "Create account" metin butonu (→ Register).
- Süre bitince kalıcı: `primary` zemin, kilitli saat ikonu, "Trial ended · Your notes are safe" (`onPrimary`) ve aynı buton.
- Daha önce hiçbir şey gösterilmez.

**Yükseltme penceresi (`UpgradeSheet`):** bir limite ya da kilitli özelliğe dokununca alttan açılır. Vori (120 dp), başlık "This feature is for registered users" (süre bitince "Your free trial has ended") (`titleLarge`), nedenini anlatan tek cümle, `primaryLight` zeminde bulut ikonlu "The notes on this device move into your account automatically…" kutusu, tam genişlik "Create a free account" ve "Sign in". Not limiti yeni not açılmadan, klasör limiti ad sorulmadan kontrol edilir; pencere açıldığında aynı hata ayrıca snackbar olarak gösterilmez.

**Hesaba geçiş:** misafir giriş yaptığında ya da kayıt olduğunda cihazdaki notlar, klasörler ve etiketler hesaba aktarılır (klasör ve etiketler adıyla eşleştirilir; favori ve arşiv korunur; notlar yazıldıkları ve son düzenlendikleri tarihi korur, yalnızca favori ya da arşivlenmiş notların düzenlenme tarihi aktarım anı olur), ardından "2 guest notes moved to your account" mesajı çıkar. Aktarılamayan notlar cihazda kalır ve sonraki girişte yeniden denenir.

### 5.14 Statistics

```
Scaffold
├─ AppBar: Geri · "Statistics"
└─ ListView(padding 20)
   ├─ 2 × 2 istatistik kartları: Notes (vurgulu: `primary` zemin, `onPrimary` metin) · Folders · Favorites · Archived
   ├─ Card "Last 7 days" (sağda "N new"): gün başına oluşturulan not; 26 dp barlar köşe 8, geçmiş günler taralı turuncu, bugün dolu turuncu, boş gün gri kısa çubuk
   ├─ Card "Activity" (sağda "N-day streak"): son 16 hafta, her sütun bir hafta (Pazartesi üstte), hücre en fazla 18 dp köşe 3;
   │  boş gün surfaceMuted, not sayısına göre primaryLight → primary; bugün kenarlıklı; altta "Less ▪▪▪▪ More"
   └─ Açıklama: çöp kutusu sayılmaz
```

Yalnızca gerçek veriden hesaplanan sayılar gösterilir: sayılar sunucunun `totalElements` değerinden, günlük dağılım notların oluşturulma tarihinden (arşiv dahil). Aşağı çekince yenilenir.

### 5.15 Idea Arena (iki notun tartışması)

Tek giriş noktası My Knowledge ekranında, arama çubuğunun altındaki Idea Arena kartıdır (ana ekranda ve editörde arena girişi yoktur). Karta basınca alt menünün üstünde bir sheet açılır:

```
Sheet (useRootNavigator, en fazla ekranın %75'i)
├─ "Idea Arena" (titleLarge) · ipucu: "Pick the first note." → "Pick a note to debate "<A>"." → ""<A>" vs "<B>""
├─ Not listesi: ilk dokunulan A (turuncu daire), ikinci B (`primaryLight` daire, `onPrimaryLight` harf); seçili satır vurgulu,
│  iki not seçiliyken diğerleri pasif; seçili nota tekrar dokunmak onu bırakır
└─ "Start debate" (FilledButton, yalnızca iki not seçiliyken etkin) → `/arena?a=<id>&b=<id>`
```

2'den az not varsa sheet açılmaz, "You need at least two notes to start a debate." snackbar'ı gösterilir.

`/arena` iki farklı not kimliği olmadan açılırsa (ör. web'de adres elle yazılınca: `a` ya da `b` yok, boş ya da ikisi aynı) boş ekran yerine `ArenaMissingNotesScreen` gösterilir: AppBar "Idea Arena" · Vori (120, FoxPose lookY 0.2) · "Pick two notes to compare" (titleLarge) · "Open the Idea Arena from My Knowledge and choose two different notes for Vori to referee." (bodyMedium, textSecondary) · FilledButton.icon "Go back" (geri gidilecek sayfa yoksa My Knowledge açılır).

```
Scaffold
├─ AppBar: Geri · "Idea Arena" · sağda yer imi ikonu (tooltip "Save synthesis note")
└─ Column (soru alanı her durumda en altta, klavyeyle birlikte yukarı çıkar)
   ├─ Yükleniyor: Vori (dinliyor, 140) · "Vori is listening to both sides…" · StripedProgressBar;
   │  bu sırada sorulan sorular altında balon olarak durur ("Vori will put this to both sides once the
   │  debate is ready") ve tartışma gelince sırayla sorulur
   ├─ Hata: üzgün Vori · mesaj · "Try again" (misafir limiti dolduysa buton yok, yükseltme penceresi
   │  açılır); soru alanı görünür ama pasif
   ├─ Expanded → SingleChildScrollView(padding 20; tembel liste değil, yeni soruya tam kaydırılabilsin)
   │  ├─ Hakem kartı (surface, border, köşe AppRadius.lg): Vori (72) · "Referee · Vori" hapı (primaryLight) ·
   │  │  "Core conflict" (titleSmall primaryText) + 2-3 cümle · altta "A <başlık> vs B <başlık>"
   │  ├─ Tur kartları, kronolojik: "Round 1 · Opening Thesis", "Round 2 · Counter-Attack",
   │  │  "Round 3 · Blind Spots & Risks", "Round 4 · Final Defense" …
   │  │  A: solda (sağ boşluk 24) primaryLight, yazı onPrimaryLight; B: sağda (sol boşluk 24) surface + 1 dp border, yazı textPrimary
   │  │  Başlık satırı: A/B rozeti · "Round n · <başlık>" (labelLarge) · altında notun adı (labelSmall %75)
   │  │  Gövde: argüman (bodyMedium)
   │  │  Zayıf nokta rozeti (varsa): köşe AppRadius.sm; A'da surface, B'de surfaceMuted zemin;
   │  │  gps_fixed ikonu (turuncu) · "Weak spot in B" (kalın, primaryText) + açıklama (bodySmall)
   │  ├─ "Vori's verdict" kartı: turuncu kenarlık 1.5, köşe AppRadius.lg, solda Vori (56)
   │  ├─ Her soru için: moderatör balonu (sağda, primary, sağ alt köşe 4; campaign ikonu ve
   │  │  "Your question · Moderator" etiketi) · iki yeni tur kartı ("Round n · Your question", A ve B) ·
   │  │  "Vori on your question" kartı (Vori 44): hangi taraf net cevap verdi, hangisi kaçamak yaptı
   │  ├─ Cevaplanan soru: moderatör balonu · Vori (52) + "Vori is putting your question to both sides…" +
   │  │  StripedProgressBar
   │  ├─ Sırada bekleyen sorular: moderatör balonu + italik "Waiting for its turn"
   │  ├─ "Synthesis" başlığı · soru cevaplandıysa sağda "Updated with n answers" hapı (primaryLight)
   │  ├─ Markdown kartı (koyu temada darkConfig), her zaman en güncel sentez
   │  └─ "Save synthesis note" (FilledButton, tam genişlik)
   └─ Soru alanı (surface, üstte border çizgisi, SafeArea)
      ├─ Önerilen sorular (tartışma gelince): yatay kayan QelvoriPill'ler (auto_awesome ikonu, en fazla
      │  300 dp, tek satır); sorulan ya da sırada bekleyen öneri listeden çıkar; dokunmak soruyu gönderir
      └─ TextField (1-3 satır, en fazla 500 karakter) "Ask the debate a question (e.g. "What if the budget
         is tight?")" · IconButton.filled yukarı ok (tooltip "Ask"; yalnızca alan boşken pasif). Bir soru
         cevaplanırken de yazılabilir: yeni soru sıraya girer
```

- Kullanıcı tartışmanın her anında moderatör olarak araya girebilir: tartışma yüklenirken, turları okurken ya da sonrasında. Sorular sırayla, her biri o ana kadarki bütün tartışmayla (önceki cevaplar dahil) ve güncel sentezle birlikte sorulur.
- Soru gönderilince ekran aşağı, yeni soru balonuna kaydırılır; cevap gelince de cevap baştan okunsun diye aynı balona dönülür.
- Soru başarısız olursa snackbar gösterilir, tartışma olduğu gibi kalır, yazılan soru alana geri konur. Misafir limitindeyse yalnızca yükseltme penceresi açılır.
- "Save synthesis note" (alttaki buton ya da üst bardaki ikon) her zaman en güncel sentezi kaydeder: ilk `# ` satırı not başlığı olur, yoksa başlık "Synthesis: A × B". Kayıttan sonra "Synthesis note saved" gösterilir ve yeni nota geçilir.
- Ekran okuyucu tur kartlarını "Round n · …. Note A, <başlık>: … Weak spot in B: …" diye, soru balonunu "Your question, as moderator: …" diye okur. Vori görselleri okunmaz.
- İlk tartışma ve her soru birer AI hakkı sayılır (hesapta günde 50 / dakikada 10, misafirde günde 3).

### 5.16 Karşıt Evren (Opposite universe)

Notun bütün varsayımlarını, tezlerini ve neden-sonuç ilişkilerini mantıksal olarak tersine çevirir: başarı planı başarısızlık otopsisine, tek taraflı bir argüman karşı tarafın en güçlü savunmasına dönüşür. Özetleme ve yumuşatma yapılmaz; sonuç `# ` başlık satırıyla başlayan Markdown'dır. Giriş noktası editörün ⋮ menüsündeki "Opposite universe" maddesidir (`flip` ikonu). Not önce kaydedilir; boşsa "Write something first, then invert it." gösterilir. Rota: `/invert/:id`.

```
Scaffold
├─ AppBar: Geri · "Opposite universe" · sonuç gelince sağda yer imi ikonu (tooltip "Save as new note")
└─ Gövde
   ├─ Yükleniyor: Vori (120, ters yöne bakar) · "Vori is turning your note inside out…" (titleMedium) ·
   │  CircularProgressIndicator
   ├─ Hata: üzgün Vori · mesaj · "Try again" (misafir limiti dolduysa buton yok, yükseltme penceresi açılır)
   └─ Sonuç: Column
      ├─ Dar ekranda (< 720 dp): tam genişlik SegmentedButton "Split / Original / Inverted" (varsayılan Split)
      ├─ Expanded → bölmeler (padding yatay 20, üst 12; aralık 12)
      │  ├─ Geniş ekranda (≥ 720 dp): yan yana iki eşit sütun
      │  ├─ Dar ekranda Split: üstte orijinal (flex 2), altta karşıt evren (flex 3); ya da yalnızca biri
      │  ├─ Orijinal bölme: surfaceMuted zemin, 1 dp border, köşe AppRadius.md; başlık satırı
      │  │  description ikonu + "Original" (labelLarge, textSecondary); altında "# <başlık>" + not (Markdown)
      │  └─ Karşıt evren bölmesi: primaryLight zemin, %35 primary kenarlık, köşe AppRadius.md; başlık satırı
      │     flip ikonu + "Opposite universe" (labelLarge, primaryText); altında ters çevrilmiş Markdown
      │     Her bölme kendi içinde kayar; Markdown koyu temada darkConfig ile çizilir
      └─ "Save as new note" (FilledButton.icon, note_add ikonu, tam genişlik, SafeArea içinde)
```

- "Save as new note" (alttaki buton ya da üst bardaki ikon) sonucu yeni bir not olarak kaydeder: ilk `# ` satırı not başlığı olur, yoksa "Opposite of <başlık>". Orijinal not değişmez. Kayıttan sonra "Saved as a new note" gösterilir ve yeni nota geçilir. Misafir not limitindeyse yükseltme penceresi açılır.
- Hiçbir şey sunucuda saklanmaz. Hesapta not id ile okunur; misafirde notun başlığı ve metni gönderilir.
- Her ters çevirme bir AI hakkı sayılır (hesapta günde 50 / dakikada 10, misafirde günde 3).

### 5.17 CV Tailor (iş ilanına göre CV düzenleyici)

CV'yi bir iş ilanına göre **cerrahi** dokunuşlarla uyarlar; CV baştan yazılmaz, uydurma deneyim/beceri eklenmez, başlıklar ve iskelet değişmez. Yapay zekâ yalnızca özet paragrafını, deneyim/proje maddelerini ve beceri sırasını ilanın anahtar kelimelerine göre yeniden ifade eder; her değişikliği kullanıcı tek tek onaylar. Giriş noktası My Knowledge'daki CV Tailor kartıdır. Rota: `/cv-tailor`.

```
Scaffold
├─ AppBar: Geri · "CV Tailor" (titleLarge) ve altında adım ("Step 1 of 3 · Posting and CV", labelSmall, textSecondary)
├─ Adım 1 — girişler (ListView, yatay padding 20)
│  ├─ Açıklama (bodyMedium, textSecondary): "Vori tunes your CV to one job… You approve every change."
│  ├─ ① "The job posting" (24 dp primary daire + numara, titleMedium)
│  │  ├─ Segment: "Paste text" | "Picture"
│  │  ├─ Paste text: çok satırlı alan, "Paste the job posting here…"
│  │  └─ Picture: "Gallery" · "Camera" (OutlinedButton.icon); seçilince 64 dp küçük resim, dosya adı,
│  │     "Vori reads the role and keywords from it." ve × ("Remove picture")
│  ├─ ② "Your CV" · Segment: "My notes" | "Paste" | "Upload"
│  │  ├─ My notes: kart (40 dp primaryLight kutuda belge ikonu, "Choose the note with your CV", sağda "Choose")
│  │  │  → not listesi sheet'i ("Which note is your CV?"); seçilince başlık ve karakter sayısı, "Change"
│  │  ├─ Paste: çok satırlı alan
│  │  └─ Upload: aynı kart, "Upload a PDF, DOCX or Markdown file" / dosya adı ve boyutu
│  └─ Alt: eksik varsa "Add the job posting to continue." / "Add your CV to continue." · "Tailor my CV"
│     (FilledButton.icon, auto_awesome; ilan ve CV yoksa pasif)
├─ Bekleme: Vori (120, aşağı bakar) · "Vori is reading the posting and your CV…" · "Only lines that already
│  say something true get new words." · ilerleme
└─ Adım 2 — öneriler
   ├─ Skor kartı (primaryLight, AppRadius.lg): Vori (64; skor artınca gülümser) · rol (titleMedium) ·
   │  hiçbir değişiklik kabul edilmeden yalnız güncel skor "62%" (headlineMedium 800, primaryText);
   │  bir değişiklik kabul edilince "62%" (titleLarge, textSecondary) → "88%" (sayarak değişir) ·
   │  "Keyword match · up to 88% with every change" · "Still missing from your CV" + anahtar kelime hapları
   │  (surface zemin, border) · "Vori never adds a skill you do not have. If one of these is true, add it yourself."
   ├─ ATS kartı (AtsWarningsCard; yalnız uyarı varsa; surface, AppRadius.card, kenarlık border):
   │  fact_check ikonu (warning) · "ATS check" (titleSmall) · "Fix these yourself: they are about how the CV
   │  is built, not its words." (bodySmall, textSecondary) · en fazla 6 madde (warning_amber 16 dp, warning; bodyMedium)
   ├─ "3 suggested changes · 1 accepted" (titleSmall) · "Accept all" · "Nothing changes unless you accept it…"
   ├─ Öneri kartı (CvEditCard; surface, köşe 16, kenarlık border, kabul edilince 1.5 dp success)
   │  ├─ Bölüm hapı (Summary / Experience / Projects / Skills / Other; primaryLight) · durum hapı
   │  │  ("Accepted" / "Your words": successLight + success, "Rejected": surfaceMuted + textSecondary)
   │  ├─ "Now": errorLight zemin, error renkli ve üstü çizili eski metin
   │  ├─ "Suggested" (veya "Your words"): successLight zemin, success renkli yeni metin
   │  ├─ 💡 gerekçe (bodySmall, textSecondary)
   │  └─ "Reject" · "Edit" · "Accept" (eşit genişlik; seçili olan dolu: Accept primary, Reject surfaceMuted;
   │     tekrar basınca bekleyene döner). Edit: alan ("Your words") + "Cancel" · "Use my words"
   │     (kendi cümlesi kabul edilmiş sayılır). Reddedilen kart %60 opak.
   └─ "Build my CV · 2 changes" (FilledButton.icon, tam genişlik)
```

- **"CV değil" kontrolü:** Not ya da yapıştırılan metin, yapay zekâya gönderilmeden önce cihazda kontrol edilir; böylece yanlışlıkla seçilen alakasız bir not (hafta sonu planı, alışveriş listesi) AI hakkı harcatmaz. Metin en az 150 karakter olmalı ve şu işaretlerden en az ikisini taşımalıdır: CV bölüm adları (Summary, Experience, Education, Skills, Projects… ve Türkçeleri: Özet, Deneyim, Eğitim, Yetenekler, Projeler…; her biri ayrı sayılır), iletişim bilgisi (e-posta, telefon, LinkedIn/GitHub bağlantısı) ve tarih aralığı ("2021 – Present"). Geçmezse "Tailor my CV" bir pencere açar: "This doesn't look like a CV", "Vori finds no CV sections, contact details or dates in this note. Tailoring it would still use one of your AI uses.", "Choose another note" (nottan geliyorsa; not listesi yeniden açılır) ya da "Go back" (TextButton) · "Use it anyway" (FilledButton). Yüklenen dosya sunucuda okunduğu için bu kontrole girmez.
- **Yer tutucular:** Rakamı olmayan bir madde için yapay zekâ sayı uydurmaz; `[X% faster]` gibi köşeli parantezli bir yer tutucu bırakabilir (Markdown bağlantısı `[GitHub](url)` yer tutucu sayılmaz). Kabul edilen değişikliklerde yer tutucu kaldıysa "Build my CV" önce bir pencere açar: "Fill in the gaps first?", yer tutucuların listesi, "Go back" (TextButton) · "Build anyway" (FilledButton).
- **Adım 3 · format seçimi:** "Build my CV" (yer tutucu penceresinden sonra) hiçbir şey üretmeden önce alttan `CvExportSheet` açar (`cv_export_sheet.dart`): Vori (56) · "How should Vori prepare your CV?" (titleLarge) · kabul edilen değişiklik sayısı ("Only the 2 changes you accepted are used." / hiç yoksa "No changes accepted: your CV stays as it is.", bodySmall, textSecondary) · üç seçenek kartı (`surface` zemin, `border` çizgi, `AppRadius.card`; solda 40 dp `primaryLight` ikon kutusu, `primary` ikon; başlık titleSmall, açıklama bodySmall textSecondary, sağda chevron) · altta "Made on your phone. It does not use an AI request." Panel kapatılırsa hiçbir şey üretilmez.
  - **Save as a note** (`note_add`): eski akış aynen; "CV · <rol>" başlıklı yeni not Markdown editöründe açılır ("Your tailored CV is saved as a new note. Edit or share it here."), ⋮ menüsündeki **Share** ile paylaşılır. Misafir not limitindeyse yükseltme penceresi açılır.
  - **PDF document** (`picture_as_pdf`): tek sütunlu A4 PDF; metin seçilebilir, tablo/sütun/resim yok (ATS'nin okuyacağı sırayla). Plus Jakarta Sans (Regular, Medium, Bold ve gerçek italik: Italic, BoldItalic) dosyaya gömülür; Türkçe harflerin hepsi vardır. İtalik dosyalar yalnızca CV dışa aktarımı içindir (`assets/fonts/PlusJakartaSans-Italic.ttf`, `-BoldItalic.ttf`, Google Fonts'un OFL lisanslı 2.071 sürümünden); uygulamanın kendi yazıları değişmez. İtalik yalnızca kullanıldığında PDF'e girer. Düzen: ad 22 pt kalın, bölüm başlığı 12.5 pt kalın ve altında ince çizgi, alt başlık 11 pt, metin ve maddeler 10.5 pt; adın altındaki iletişim satırları biraz daha açık gri. Kenar boşluğu 2 cm (yan) / 1,8 cm (üst-alt) (`cvMargin`); uzun CV yeni sayfaya akar. **Sayfa sonu kuralları:** bölüm başlığı ve iş/proje başlığı sayfanın sonunda yalnız kalmaz, altındaki kısa satırla (tarih, teknoloji satırı) ve ilk maddeyle birlikte sonraki sayfaya geçer (`cvKeepWithNext`; 1500 karakterden uzun bir blok başlığın altında başlayıp sayfadan taşabilir). Kalın ya da italik bir kelimeden hemen sonra gelen noktalama (`, . ; : ) %` …) o kelimeye bitişir ve onun stilini alır, açılan parantez de sonraki kelimeye bitişir; böylece virgül alt satırın başına düşmez (`cvGlueSpans`). **Sayfa her zaman beyaz kâğıt, metin koyu mürekkeptir** (`#1F2328`, iletişim satırı `#4B5058`): uygulama açık ya da koyu temada olsun, her sayfanın tamamı PDF'in içinde beyaza boyanır (`cvPaper`), böylece koyu temalı bir PDF görüntüleyici arkadan görünmez. Uygulamanın kendi ekranları temayı izlemeye devam eder; bu kural yalnızca dışa aktarılan dosya içindir.
  - **PNG image** (`image`): aynı PDF'in her sayfası 200 dpi PNG olur (A4 ≈ 1653 × 2338 px). Sayfa beyaz zemine oturtulur (`onWhitePaper`): saydam piksel kalmaz, koyu temalı galeri ya da sohbet uygulamasında siyah görünmez; tek sayfa `…_CV_<rol>.png`, birden çoksa `…_page_1.png`, `…_page_2.png` hepsi birlikte paylaşılır.
  - PDF ve PNG yalnızca kabul edilen değişikliklerin işlendiği son Markdown'dan (`CvReview.finalMarkdown`) üretilir; bölüm başlıkları ve sıraları korunur, Markdown işaretleri kaldırılır (`cv_document.dart`: kalın/italik korunur, bağlantılar metniyle, `[X%]` yer tutucusu olduğu gibi). Dosya adı adın ve rolün güvenli hâlidir: `Ceyda_Kahraman_CV_Backend_Engineer_Java.pdf`.
  - Dosya cihazda `pdf` + `printing` paketleriyle üretilir (sunucu yok, AI hakkı harcanmaz, misafir de kullanabilir) ve `share_plus` paylaşım penceresiyle açılır (Dosyalara kaydet, Drive, mesaj…); web'de paylaşılamıyorsa dosya iner. Web'de PNG çevirisi pdf.js'i unpkg'den yükler. Sonra snackbar: "Your CV is ready as a PDF." / "…as an image." / "…as 2 images."; inceleme ekranı açık kalır, başka format da seçilebilir. Hata olursa: "Vori could not make the PDF. Try again, or save the CV as a note." / "Vori could not make the image. Try the PDF, or save the CV as a note."
- İnceleme ekranında geri tuşu girişlere döner; girilen ilan ve CV korunur. Hata olursa mesaj gösterilir ve girişlere dönülür.
- **Skor**, ilandan çıkarılan anahtar kelimelerin CV'de geçme oranıdır (yapay zekâ uydurmaz). Büyük/küçük harf, nokta, tire ve aksanlar önemsizdir ("Node.js" = "nodejs" = "node js", "Full-stack" = "full stack"), ama kelimeler bütün olmalıdır ("Java", "JavaScript" içinde sayılmaz). Kabul/ret değiştikçe skor ve eksik kelimeler cihazda aynı kurallarla yeniden hesaplanır.
- **Yapay zekâ kuralları (2025–2026 CV ve ATS uygulaması):** maddeler görev değil etki anlatır (XYZ: ne başarıldı, nasıl ölçüldü, nasıl yapıldı); etken fiille başlar, "I/me/my" ve edilgen yapı kullanmaz; "team player", "results-driven", "responsible for" gibi klişeler ilanın somut terimleriyle değiştirilir. Uydurma yasaktır: CV'de olmayan beceri, araç, işveren, tarih, sayı ya da sonuç eklenmez ve teknoloji sessizce yükseltilmez (Spring ≠ Spring Boot, React ≠ Next.js, SQL ≠ PostgreSQL). Sunucu bunu ayrıca denetler: öneri, CV'de geçmeyen bir ilan anahtar kelimesini ekliyor ve CV'nin herhangi bir yerinde bu kelimenin yalnızca bir parçası varsa ("Spring" → "Spring Boot", "Java" → "JavaScript", "SQL" → "PostgreSQL") atılır. Değiştirilen satırda o parçanın geçmesi gerekmez: CV yalnızca yeteneklerde "Spring" diyorsa özete "with Spring Boot" ekleyen öneri de atılır, böylece uyum skoru da yükselmez; "REST" → "REST API" gibi genel bir kelime eklemek yükseltme sayılmaz. Düzeltmeyle giderilemeyen biçim sorunları (yetenek çubukları/yıldızları, fotoğraf, açık adres, doğum tarihi, tablo/sütun, GitHub ya da portföy bağlantısının olmaması, klişe dolu dil) `atsWarnings` olarak en fazla 6 kısa maddeyle döner; eksik anahtar kelimeler burada tekrarlanmaz.
- Sunucu, orijinal metni CV'de bulunamayan öneriyi atar (boşluk, satır sonu, akıllı tırnak ve tire farkları eşleşmeye engel olmaz) ve tam CV'yi kendisi kurar: yalnızca önerilen yerler değişir.
- Bir uyarlama bir AI hakkı sayılır (hesapta günde 50 / dakikada 10, misafirde günde 3). Hiçbir şey sunucuda saklanmaz. Misafirde CV not seçilince de metin olarak gönderilir.
- İlan resmi PNG/JPEG/WebP, CV dosyası PDF/DOCX/Markdown olabilir; her biri en fazla 5 MB. Resim gönderilmeden önce 2000 px'e küçültülür. Taranmış (yazısız) PDF için "Paste your CV instead" denir. PDF, satırların yerine ve yazı boyutuna bakılarak Markdown'a çevrilir: en üstteki büyük satır (isim) `#`, büyük harfli bölüm adları `##`, bölüm içindeki daha büyük satırlar (iş, proje) `###`; madde işareti yazılmamış ama metni girintili satırlar madde olur, sağa yaslı tarih başlığa " · " ile eklenir, satır sonunda kesilen cümleler birleştirilir ve her sayfada tekrar eden üst/alt bilgi ("Page 1 of 2") atılır.


### 5.18 QELVORI Premium (bekleme listesi)

Premium henüz satılmıyor. Bu ekran Premium'un ne ekleyeceğini gösterir ve kullanıcıyı çıkınca haber verilecekler listesine alır; amaç talebi ölçmektir. Fiyat ve ödeme yoktur.

```
Scaffold
├─ AppBar: "QELVORI Premium"
└─ ListView(padding screen, xs, screen, xl)
   ├─ Vori (112 dp, `FoxPose(mood: 0.5)`: güler yüzlü, gözler açık)
   ├─ "Coming soon" hapı (primaryLight zemin, onPrimaryLight yazı, AppRadius.pill)
   ├─ "More room for your ideas" (headlineSmall) · "Everything you use today stays free. Premium will add more on top of it." (textSecondary)
   ├─ Karşılaştırma kartı (surface, AppRadius.card, kenarlık border; Table, sütunlar Free / Premium):
   │  Notes, folders, tags and search: Unlimited / Unlimited · AI requests a day: 50 / 200 ·
   │  CV Tailor, Idea Arena, Opposite universe: ✓ / ✓ · Export notes to PDF: — / ✓ · Extra themes: — / ✓
   │  (Free sütunu textSecondary, Premium sütunu primaryText)
   ├─ Listede değilse: "Notify me when it launches" (FilledButton.icon, 52 dp)
   │  Listedeyse: successLight kutu, check ikonu (success) · "You're on the list. Vori will let you know when Premium launches." · "Leave the list" (TextButton)
   │  Misafirse: "The waiting list needs an account, so we know whom to tell." · "Create an account to get notified" (→ /register)
   │  Yüklenemezse: hata metni · "Try again" (OutlinedButton)
   └─ "No price yet, and nothing to pay now." (bodySmall, textSecondary)
```

- **Kaynak:** Ekran `?from=profile` ya da `?from=daily_limit` ile açılır; liste kaydında bu kaynak saklanır (`premium_interest.source`). Böylece hangi noktanın daha çok talep getirdiği görülür. Yeniden katılmak ilk kaydı ve ilk kaynağı korur.
- **Bağlantı ve zaman aşımı mesajları:** Sunucuya hiç ulaşılamazsa (bağlantı yok, sunucu kapalı) "Could not reach the server. Check your connection and try again." çıkar. Sunucuya ulaşılıp cevap beklenenden uzun sürerse (çoğu zaman yavaş bir AI cevabı; CV Tailor 2 dakika, diğer istekler 1 dakika bekler) bağlantı suçlanmaz: "This is taking longer than usual. Please try again in a moment." Büyük bir dosya (CV, ilan resmi) zamanında gönderilemezse: "Sending took too long. Check your connection or try a smaller file."
- **Günlük AI limiti:** Hesabın günlük AI hakkı bitince (sunucu 429 cevabında `"limit": "daily"` gönderir) hata mesajının yanında "Try again" yerine **"See Premium"** (TextButton, workspace_premium ikonu) çıkar: AI sonuç önizlemesi, AI Assistant cevabı, Idea Arena, Karşıt Evren ve Stress Test hata ekranları. Snackbar ile gösterilen hatalarda (CV Tailor, Idea Arena soru, Stress Test değerlendirmesi, Hayalet Notlar taraması ve taslağı) "See Premium" snackbar eylemi olur. Dakikalık limitte (`"per_minute"`) ve misafir limitinde bu bağlantı çıkmaz.
- **API:** `GET /api/v1/premium` → `{"interested": bool}` · `POST /api/v1/premium/interest` (isteğe bağlı gövde `{"source": "profile" | "daily_limit"}`; başka değer 400) · `DELETE /api/v1/premium/interest` (204). Yalnızca hesaplar; misafir jetonu 403 alır. Kaç kişinin listede olduğu kullanıcılara gösterilmez.


### 5.19 Stress Test (Şeytanın Avukatı)

Zorlu bir rol notu okur ve en zayıf yerlerine 3–6 eleştiri bırakır; her eleştiri notun gerçek bir pasajına bağlıdır. Kullanıcı her eleştiriye cevap yazar, Vori cevapları değerlendirir ve **Dayanıklılık Skoru** (Resilience score, 0–100) çıkar. Giriş noktası editörün ⋮ menüsündeki "Stress test" maddesidir (`gavel` ikonu). Not önce kaydedilir; boşsa "Write something first, then stress test it." gösterilir. Rota: `/stress-test/:id`.

```
Scaffold (PopScope: kaydedilmemiş cevap varsa "Leave the stress test?" sorulur: Stay / Leave)
├─ AppBar: Geri · "Stress test" · sonuç gelince sağda yer imi ikonu (tooltip "Save as new note")
└─ Gövde
   ├─ Rol seçimi: ListView(padding screen)
   │  ├─ Vori (96, güler yüzlü, `mood: 0.3`) · "Who should test “<başlık>”?" (titleLarge)
   │  ├─ Açıklama (bodyMedium, textSecondary; "Uses one AI request.")
   │  └─ Üç satır (surface, border, AppRadius.card; ListTile): primaryLight daire içinde ikon ·
   │     Tough investor (trending_up) · Picky customer (shopping_bag) · Senior architect (architecture)
   ├─ Yükleniyor: Vori (120, aşağı-sola bakar, hafif endişeli) · "Vori is playing the <rol>…" ·
   │  "Looking for the weakest lines of your note." · CircularProgressIndicator
   ├─ Hata: üzgün Vori · mesaj · "Try again" (günlük limitte "See Premium") · "Choose someone else"
   └─ Sonuç: Column
      ├─ Skor başlığı: Vori (64; skor düşükken endişeli, yüksekken güler yüzlü, `mood` −0.5…0.5) ·
      │  "Resilience score" (labelLarge) · "<skor> / 100" (headlineSmall) · 8 dp çubuk
      │  (< 34 error, < 67 warning, üstü success; zemin border) · durum metni (bodySmall, textSecondary)
      ├─ Divider
      ├─ ListView: "<Rol> left N critiques…" · notun metni (bodyLarge, satır aralığı 1.5)
      │  ├─ Eleştirilen pasaj: primaryLight zemin, onPrimaryLight yazı + numara rozeti (20 dp, primary daire)
      │  └─ Pasajın bittiği satırın hemen altında eleştiri kartı (surface, %35 primary kenarlık,
      │     AppRadius.card, AppShadows.soft): rozet · rol ikonu ve adı (primaryText) · karar hapı ·
      │     eleştiri (bodyLarge) · "Vori: <not>" (bodySmall) · "Your answer…" alanı (2–6 satır)
      └─ Alt bar (SafeArea): "Save" (OutlinedButton, note_add) · "Ask Vori to judge" (FilledButton, gavel,
         kalan genişlik; en az bir cevap yoksa pasif)
```

- **Skor:** Sunucuda ve cihazda aynı ölçek: çözüldü (resolved) 1, kısmen (partly) 0,5, açık (open) 0 puan; skor bunların ortalamasının 100 üzerinden değeridir. Cevap yazıldıkça skor cihazda anlık hesaplanır: en az 20 karakterlik her cevap "kısmen" sayılır, yani tahmin en fazla 50 olur ("Estimate · answers count half until Vori judges them"). Gerçek skoru "Ask Vori to judge" verir ("Judged by Vori"); bu skor modelin tahmini değildir, sunucu kararlardan hesaplar. Bir cevap değişince o cevabın kararı silinir ve skor yeniden tahmine döner ("Answers changed · ask Vori to judge again").
- **Karar hapları:** Resolved (successLight zemin, success), Partly (primaryLight, onPrimaryLight), Still open (errorLight, error). Cevapsız eleştiri modele sorulmadan "open" sayılır.
- **Alıntı kontrolü:** Sunucu her eleştirinin alıntısını notta arar; boşluk ve satır sonu farkları, kıvrık tırnak ve tireler yok sayılır. Bulunamayan eleştiri atılır, çakışan pasajlardan yalnızca ilki kalır. `start`/`end` sunucuda notun kendi karakterlerine göre hesaplanır ve `quote` notun kendi metni olarak döner. Uygulama yeri tutmazsa alıntıyı metinde yeniden arar; hiç bulamazsa kartı en sonda gösterir.
- **"Save" (ya da üst bardaki yer imi):** "Stress test · <başlık>" adlı yeni not: rol, skor (tahmin mi Vori'nin kararı mı), her eleştiri için kısa bir başlık (`### Critique N`), alıntı (`>`), eleştirinin kendisi ("**<Rol>:** …", düz metin; uzun eleştiri dev başlığa dönüşmez), "My answer" ve varsa Vori'nin kararı. Orijinal not değişmez; kayıttan sonra yeni nota geçilir.
- Hiçbir şey sunucuda saklanmaz. Hesapta not id ile okunur; misafirde notun başlığı ve metni gönderilir. Eleştiri almak ve değerlendirme ayrı ayrı birer AI hakkı sayılır (hesapta günde 50 / dakikada 10, misafirde günde 3).

### 5.20 Hayalet Notlar (Ghost Notes)

Vori bir klasörün notlarını okur ve notların hiç değinmediği konuları **hayalet not** olarak gösterir: "Veritabanını ve ekranları yazmışsın ama güvenliğe hiç değinmemişsin" gibi. Her hayaletin bir konusu, kısa bir gerekçesi, 3 başlangıç sorusu ve dayandığı notlar vardır. İlk sürümde yalnızca klasörler taranır. Bileşenler `features/ghost_notes/presentation/ghost_notes.dart` içindedir.

```
FolderGhosts (klasör listesinin sonunda, üstten AppSpacing.md)
├─ Row: radar_rounded (primaryText) · "Ghost notes" / "Ghost notes · N" (titleSmall) · TextButton "Find gaps" / "Scan again"
│        (en az 2 metinli not yoksa buton yok)
├─ Tarama sürerken: Vori (FoxPose lookX 0.5, lookY 0.2; ileri bakar, uykulu görünmez) · "Vori is looking for what's missing…" · LinearProgressIndicator
├─ Hiç taranmamışsa açıklama (textSecondary): "Vori can read this folder…" ya da "Add at least two notes with text…"
├─ Taranmış ama boşsa: "No gaps right now. Scan again after you add more notes."
├─ Klasör taramadan sonra değiştiyse şerit: update_rounded · "Folder changed since the last scan" (primaryLight zemin, onPrimaryLight yazı, AppRadius.card)
└─ GhostCard × N (aralık AppSpacing.sm)

GhostCard
└─ Opacity(ghostCardOpacity = 0.6) → kesikli kenarlık (textSecondary, 1.2 px, 5 px çizgi / 5 px boşluk, AppRadius.md)
   └─ Material(surfaceMuted, AppRadius.card) → InkWell → Row:
      blur_on_rounded ikon kutusu (border zemin, noteIconTile) · "Missing" (labelSmall) · konu (titleMedium, textPrimary)
      · gerekçe (bodySmall, textSecondary, en fazla 3 satır) · chevron_right
```

- Kart yarı saydamdır ve kenarı kesiklidir; gerçek bir not gibi okunmaz. Açık temada açık, koyu temada koyu yüzey kullanır (`surfaceMuted`); ters renkli yüzey yoktur.
- **"Find gaps"** (başlıktaki TextButton ya da AppBar'daki radar ikonu): bir AI hakkı. Klasörde 2'den az metinli not varsa istek atılmaz, "Add at least two notes with text to find gaps." snackbar'ı çıkar. Hiç boşluk bulunmazsa "Vori found no gaps in this folder." gösterilir. Yeni tarama açık kartların yerini alır.
- **Karta dokunmak hak harcamaz:** sorular taramayla birlikte gelir. Alt sayfa (showModalBottomSheet, sürükleme tutamağı): Vori (FoxPose mood 0.2, lookY 0.3) · "Missing in <klasör>" · konu (titleLarge) · gerekçe · dayandığı notlar (primaryLight Chip) · "Answer what you can; Vori writes the first draft from it." · 3 soru, her birinin altında TextField ("Your answer (optional)") · FilledButton.icon **"Create draft"** · TextButton **"Not relevant"**.
- **"Create draft":** bir AI hakkı. Cevaplardan klasöre yeni bir not yazılır ve editörde açılır; notun ilk satırı "> **Draft** · Vori wrote this from your answers. Check it and make it yours." olur, bilinmeyen yerler "[to decide: …]" diye bırakılır. Hayalet kapanır; taslak klasör "değişti" sayılmaz.
- **"Not relevant":** kart kalkar, "Vori won't suggest "<konu>" for this folder again." gösterilir. Kapatılan konu o klasörde bir daha önerilmez.
- **Çakışma kontrolü** sunucuda yapılır ve büyük/küçük harf, aksan (ı/i, ü/u…), noktalama, boşluk, sözcük sırası, küçük bağlaçlar (and, the, ve, ile…) ve çoğul/-ing ekleri (Tests/Testing, izinler/izin) yok sayılır: bir notun başlığı konuyu zaten karşılıyorsa, konu kapatılmış bir konuyla ya da aynı taramadaki başka bir hayaletle aynıysa önerilmez. Dayandığı notlar klasörde yoksa hayalet atılır. Bir taramada en fazla 5 hayalet çıkar.
- **Saklama:** hesapta hayaletler sunucuda tutulur (`ghost_notes`, `ghost_scans`); klasörü açmak AI hakkı harcamaz. Misafirde notların metni gönderilir, hayaletler ve kapatılan konular cihazda guest verisiyle birlikte saklanır; tarama ve taslak günlük 3 AI hakkından düşer. Klasör silinince hayaletleri de silinir.
- Günlük limit dolunca snackbar'da "See Premium" eylemi çıkar (§5.18).

---

## 6. Responsive tasarım

| Sınıf | Genişlik | Navigasyon | Yerleşim |
|---|---|---|---|
| Compact (telefon) | < 600 | Alt menü (§4.5) | Tek kolon, kenar boşluğu 20, klasör grid'i 2 kolon |
| Medium (tablet) | 600 – 1023 | `NavigationRail` (genişlik 80, ortada oluştur FAB'ı, etiketler görünür) | Kenar boşluğu 24, içerik en fazla 720, klasör grid'i 3 kolon, istatistik 4 kolon |
| Expanded (web/masaüstü) | ≥ 1024 | Sol sidebar (genişlik 264): logo, "New note" butonu, sekmeler, klasör listesi, etiketler | Kenar boşluğu 32; liste + detay: not listesi 360, editör kalan alan (içerik en fazla 760, ortalı); klasör grid'i 4 kolon |

Kurallar:

- Kırılım `LayoutBuilder` / `MediaQuery.sizeOf` ile `core/theme/breakpoints.dart` içinde tek yerde belirlenir.
- Expanded'de not açmak sağ paneli doldurur; Compact ve Medium'da tam ekran editör açılır.
- Web'de: hover durumları (§1.2), imleç `click`, `Ctrl/Cmd + K` arama, `Ctrl/Cmd + N` yeni not, `Ctrl/Cmd + S` hemen kaydet, `Esc` sheet ve dialog kapatır.
- Tarayıcının geri/ileri butonları route'larla çalışır; adresler anlamlıdır (`/note/:id`, `/folder/:id`).
- Bottom sheet'ler Expanded'de en fazla 560 genişlikte ortalanır; dialog'lar en fazla 480.

---

## 7. Erişilebilirlik

- Bütün ikon butonlarda tooltip / semantic label vardır.
- Dokunma alanı en az 48 × 48.
- Kontrast §1.1'deki oranları korur; koyu temada da kontrol edilir.
- Büyük sistem yazısında metinler kırpılmaz; sabit yükseklikli alanlar ölçeklenir.
- Klavye odağı görünürdür (§1.2) ve sırası okuma sırasını izler.
- Animasyonlar "reduce motion" ayarına uyar.

---

## 8. Uygulama durumu

| Alan | Durum |
|---|---|
| Renk, tipografi (Plus Jakarta Sans), boşluk, köşe, gölge tokenları; açık ve koyu tema | Uygulandı |
| Yüzen alt menü, haplar, arama çubuğu, taralı ilerleme çubuğu, kesikli kenarlık | Uygulandı |
| Home (tarih, haftalık şerit, AI kartı, asistan kartı, filtreler) | Uygulandı |
| My Knowledge (bento grid, "New folder", klasör çizimleri, etiket hapları) | Uygulandı |
| Editör (kayıt durumu, segment anahtar, Markdown araç çubuğu, AI paneli) | Uygulandı |
| AI menüsü (bölümlü haplar) ve sonuç önizlemesi (Replace ikincil buton, AI hakkı rozeti) | Uygulandı |
| Profile (profil kartı, Appearance, "30 days" rozeti) | Uygulandı |
| Tema tutarlılığı: ekranlarda ters renkli (antrasit/beyaz) yüzey yok, koruma testiyle | Uygulandı |
| Giriş ve kayıt (maskot Vori, Remember me; şifre tekrarı yalnızca şifre değiştirirken) | Uygulandı |
| Şifremi unuttum (e-postayla 6 haneli kod, 3 adım) | Uygulandı |
| Misafir modu (7 gün, 15 not, 3 klasör, günde 3 AI, yükseltme penceresi, hesaba aktarım) | Uygulandı |
| Splash (sunucuya ulaşılamazsa sebep ve Try again), Onboarding (Vori pozları, Skip, bir kez gösterim), Statistics (kartlar, 7 gün grafiği, 16 haftalık ısı haritası, seri) | Uygulandı |
| Akıllı zaman blokları (`:::context[...]`, araç çubuğundan ekleme, Preview'da aktif/katlanmış bloklar) | Uygulandı |
| Yazma Röntgeni (satır bazında duraksama/silme/yeniden yazma, cihazda; ısı haritası ve satır bilgisi) | Uygulandı |
| Fikir Kuluçkası (3 günde 3 AI katmanı, Vori'li ilerleme rozeti, saatlik iş + uygulama tetiklemesi) | Uygulandı |
| AI Assistant sohbeti (My Knowledge / General AI, kaynak hapları, kaydet/kopyala/tekrar sor) | Uygulandı; notlar tam metin aramayla bulunuyor, anlam bazlı arama sonraki adım |
| Idea Arena (iki not tartışır, Vori hakemlik eder, sentez notu kaydedilir) | Uygulandı |
| Karşıt Evren (notun mantıksal kutbu tersine çevrilir, yan yana / bölünmüş görünüm, yeni not olarak kaydedilir) | Uygulandı |
| Stress Test / Şeytanın Avukatı (3 rol, pasaja bağlı eleştiriler, cevaplar, Vori'nin kararı, sunucuda hesaplanan Dayanıklılık Skoru, yeni not olarak kaydedilir) | Uygulandı |
| Hayalet Notlar (klasörün eksik konuları yarı saydam kartlar; 3 soru, cevaplardan taslak not; "Not relevant"; normalize çakışma kontrolü; misafirde cihazda) | Uygulandı |
| CV Tailor (ilan metni/resmi + CV notu/metni/dosyası; tek tek kabul/ret/düzenle, canlı skor; ATS uyarıları, yer tutucu kontrolü; sonuç: editörde yeni not, PDF belge ya da PNG görsel olarak paylaşma) | Uygulandı |
| QELVORI Premium bekleme listesi (Profil ve günlük AI limitinden giriş, kaynak kaydı; ödeme yok) | Uygulandı (Aşama 1); abonelik Aşama 2 |
| Tablet ve web yerleşimleri | Yapılacak |
| Gerçek illüstrasyon dosyaları | Bekleniyor; şimdilik ikon ve şekillerle çizim |
