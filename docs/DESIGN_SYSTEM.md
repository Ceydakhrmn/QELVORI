# QELVORİ — Tasarım Sistemi ve Ekran Spesifikasyonu

**Sürüm:** 1.0
**Kapsam:** Flutter istemcisinin görsel dili, bileşenleri ve ekranları (Android, iOS, Web)
**Arayüz dili:** İngilizce. Doküman Türkçe; token, widget ve ekran adları İngilizce.

Bu doküman, QELVORİ'nin tasarım konseptini Flutter'da birebir uygulanabilecek bir sisteme dönüştürür.
Tasarım dili: turuncu ve tonlarından oluşan sıcak palet, beyaz ve açık şeftali zemin, yuvarlatılmış kartlar ve butonlar,
minimal çizgisel ikonlar, yumuşak gölgeler.

Bütün ölçüler **dp** (mantıksal piksel), yazı boyutları **sp** cinsindendir.
Kodda değerler doğrudan widget'lara yazılmaz; aşağıdaki tokenlar `core/theme` altında tanımlanır:

| Dosya | İçerik |
|---|---|
| `app_colors.dart` | `AppColors.light` / `AppColors.dark` renk tokenları |
| `app_typography.dart` | `TextTheme` ölçeği |
| `app_spacing.dart` | `AppSpacing`, `AppRadius`, `AppShadows`, `AppSizes` |
| `app_theme.dart` | Tokenlardan `ThemeData.light()` ve `ThemeData.dark()` üretir |

---

## 1. Renk sistemi

### 1.1 Açık tema

| Token | Değer | Kullanım |
|---|---|---|
| `primary` | `#EF6C00` | Ana buton, seçili sekme, bağlantı, odak çizgisi |
| `primaryHover` | `#E86400` | Ana buton üzerine gelindiğinde (web/masaüstü) |
| `primaryPressed` | `#E65F00` | Ana buton basılıyken |
| `primaryText` | `#A84E00` | Açık zeminde turuncu metin ve küçük ikon: bağlantı, metin buton, seçili sekme yazısı, avatar zemini |
| `primaryDark` | `#8A3B00` | Gradient bitişi, koyu vurgu, istatistik değerleri |
| `onPrimary` | `#FFFFFF` | `primary` üzerindeki metin ve ikon |
| `primaryLight` | `#FFF0E0` | Seçili chip zemini, ikon kutuları, etiket chip'i |
| `onPrimaryLight` | `#8A3B00` | `primaryLight` üzerindeki metin |
| `secondary` | `#FFA040` | İkincil vurgu, grafik, dekoratif ikon |
| `accentSoft` | `#FFD8B0` | Dekoratif yüzey, illüstrasyon, onboarding dalgası |
| `background` | `#FFFAF5` | Ekran zemini |
| `surface` | `#FFFFFF` | Kart, sheet, dialog, input zemini |
| `surfaceMuted` | `#FFF4EA` | AI paneli, kod bloğu, ikincil yüzey |
| `border` | `#F6E3D2` | Kart ve input kenarlığı |
| `divider` | `#FBEDE0` | Liste ayırıcıları |
| `textPrimary` | `#2A1A12` | Başlık ve ana metin |
| `textSecondary` | `#7A6558` | Açıklama, önizleme, zaman bilgisi |
| `textDisabled` | `#C4B3A8` | Pasif metin ve ikon |
| `disabledSurface` | `#F3E9E2` | Pasif buton zemini |
| `success` | `#23865B` | Başarılı durum |
| `warning` | `#B7791F` | Uyarı |
| `error` | `#C43D55` | Hata metni, hata kenarlığı, yıkıcı aksiyon |
| `errorLight` | `#FBE9EC` | Hata kutusu zemini, kaydırarak silme arka planı |
| `favorite` | `#F5B301` | Dolu favori yıldızı |
| `scrim` | `#2A1A12` %40 | Modal arka planı |
| `snackbar` | `#2A1A12` | Snackbar zemini (metin `#FFFFFF`, aksiyon `#FFD8B0`) |

**Klasör renkleri** (klasörün kendi rengi yoksa kimliğinden sırayla seçilir):
`#EF6C00`, `#3B82F6`, `#EC6A8C`, `#F59E0B`, `#14B8A6`, `#A16207`

**AI gradient'i:** 135°, `#EF6C00` → `#B34A00`

**Kontrast** (WCAG AA: normal metin 4.5:1, büyük/kalın metin ve arayüz öğeleri 3:1):
`primaryText`/`background` 5.4:1 · `onPrimaryLight`/`primaryLight` 6.9:1 · `textPrimary`/`background` 16:1 · `textSecondary`/`background` 5.3:1.
Beyaz/`primary` 3.1:1 ve beyaz/`primaryPressed` 3.5:1: orta tonda turuncu seçildiği için ana buton metni 4.5:1'e ulaşmaz;
bu yüzden buton metni 16 sp kalın (700) kullanılır ve turuncu, açık zeminde küçük metin rengi olarak kullanılmaz (onun yerine `primaryText`).
Koyu tema: `primary`/`background` 10.5:1 · `onPrimary`/`primary` 9.4:1 · `textSecondary`/`background` 9.3:1.
Renk tek başına durum anlatmaz: hata durumunda ikon ve metin de gösterilir.

### 1.2 Etkileşim durumları

| Durum | Ana buton | Kart / liste öğesi / ikon buton |
|---|---|---|
| Normal | `primary` | `surface` |
| Hover (web) | `primaryHover` | `primary` %6 katman |
| Pressed | `primaryPressed` | `primary` %10 katman (ripple) |
| Focus (klavye) | 2 dp `primary` dış çizgi, 2 dp boşluk | aynı |
| Disabled | zemin `disabledSurface`, metin `textDisabled` | opaklık %38 |
| Seçili | — | zemin `primaryLight`, metin/ikon `primary` |
| Hata | — | kenarlık 1.5 dp `error`, yardımcı metin `error` |

### 1.3 Koyu tema

| Token | Değer |
|---|---|
| `primary` | `#FFB25C` |
| `primaryHover` | `#FFC27F` |
| `primaryPressed` | `#F59A3A` |
| `primaryText` | `#FFB25C` |
| `primaryDark` | `#FFE6CC` (koyu zeminde vurgu açık renge döner) |
| `onPrimary` | `#2A1A12` |
| `primaryLight` | `#5A300A` |
| `onPrimaryLight` | `#FFE6CC` |
| `secondary` | `#FFA040` |
| `background` | `#17110D` |
| `surface` | `#221913` |
| `surfaceMuted` | `#2D2119` |
| `border` | `#46352A` |
| `divider` | `#33271F` |
| `textPrimary` | `#FBF1EA` |
| `textSecondary` | `#C9B3A5` |
| `textDisabled` | `#7A685C` |
| `disabledSurface` | `#30241C` |
| `success` | `#5CC497` |
| `warning` | `#E5B05C` |
| `error` | `#F08A9C` |
| `errorLight` | `#4A1E2A` |
| `favorite` | `#F5B301` |
| `accentSoft` | `#6B3E14` |
| `snackbar` | `#30241C` |
| AI gradient | `#C25E00` → `#5A2600` |

Koyu tema bileşen kuralları:

- Kartlar gölge kullanmaz; ayrım `border` kenarlığıyla yapılır.
- Ana buton `primary` (`#FFB25C`) zemin, `onPrimary` (`#2A1A12`) metin kullanır.
- Klasör renkleri aynı kalır; zemin koyulaştığı için ikonlar yeterli kontrastı korur.
- Markdown kod blokları `surfaceMuted` zemin, `textPrimary` metin kullanır.
- Tema seçimi: `System` (varsayılan), `Light`, `Dark`. Seçim Profile > Settings'te tutulur.

---

## 2. Tipografi

**Font:** Inter (Regular 400, Medium 500, SemiBold 600, Bold 700), uygulamaya asset olarak eklenir.
Inter yüklenemezse platform sans-serif fontu (Roboto / SF Pro) kullanılır. Ölçek aynı kalır.

| Stil | Boyut / satır | Ağırlık | Kullanım |
|---|---|---|---|
| `displaySmall` | 32 / 40 | 700 | Splash'te QELVORİ yazısı |
| `headlineMedium` | 28 / 36 | 700 | Onboarding ve Login/Register başlığı |
| `headlineSmall` | 24 / 32 | 700 | Sekme başlıkları (My Knowledge, Favorites, Profile), selamlama, editörde not başlığı |
| `titleLarge` | 20 / 28 | 700 | Açılan ekranların üst bar başlığı, dialog başlığı, logo |
| `titleMedium` | 16 / 24 | 600 | Bölüm başlıkları (Recent notes), AI kartı başlığı, boş durum başlığı |
| `titleSmall` | 15 / 22 | 600 | Not kartı başlığı, klasör adı, liste öğesi başlığı |
| `bodyLarge` | 16 / 26 | 400 | Not içeriği (editör ve önizleme), sohbet mesajları |
| `bodyMedium` | 14 / 20 | 400 | Açıklamalar, input metni, dialog içeriği |
| `bodySmall` | 13 / 18 | 400 | Not önizlemesi, klasördeki not sayısı, yardımcı metin |
| `labelLarge` | 16 / 20 | 700 | Buton metinleri (turuncu zeminde beyaz metin okunaklı kalsın diye kalın) |
| `labelMedium` | 13 / 16 | 600 | Chip ve sekme filtreleri |
| `labelSmall` | 12 / 16 | 500 | Zaman bilgisi, etiketler (#tag), kaynak etiketi |
| `navLabel` | 11 / 14 | 500, seçiliyken 600 | Alt menü yazıları |

Kurallar:

- Başlıklar en fazla 2 satır, kart başlıkları 1 satır, önizlemeler 2 satır; taşan metin `…` ile kesilir.
- Markdown başlıkları: `# H1` → 24/32 700, `## H2` → 20/28 700, `### H3` → 17/24 600; kod blokları 14/22 monospace.
- Sistem yazı boyutu büyütmesi desteklenir. Sabit yükseklikli alanlar (alt menü gibi) yazıyı küçültür, taşırmaz.

---

## 3. Boşluk, köşe, gölge ve boyutlar

### 3.1 Boşluk ölçeği (`AppSpacing`)

| Token | dp | Kullanım |
|---|---|---|
| `xxs` | 4 | İkon ile küçük metin arası, başlık ile alt satır arası |
| `xs` | 8 | Chip'ler arası, ikon ile metin arası |
| `sm` | 12 | Kartlar arası, kart içi öğeler arası |
| `md` | 16 | Kart iç boşluğu, form alanları arası |
| `lg` | 20 | Telefon ekran kenar boşluğu, AI kartı iç boşluğu |
| `xl` | 24 | Bölümler arası, dialog ve sheet iç boşluğu |
| `xxl` | 32 | Büyük bölüm ayrımı, tablet/web kenar boşluğu |
| `xxxl` | 48 | Onboarding ve boş durum üst boşluğu |

Ekran kenar boşluğu: telefon **20**, tablet **24**, web **32**.
Liste sonu boşluğu: alt menü veya FAB varsa **96**.

### 3.2 Köşe yarıçapları (`AppRadius`)

| Token | dp | Kullanım |
|---|---|---|
| `sm` | 12 | İkon kutuları, kod blokları, küçük kutular |
| `md` | 16 | Input'lar, popup menüler, hata kutuları, snackbar (14) |
| `lg` | 20 | Not, klasör ve istatistik kartları |
| `xl` | 24 | AI kartı, dialog'lar |
| `sheet` | 28 | Bottom sheet üst köşeleri |
| `pill` | 999 | Butonlar, chip'ler, arama kutusu |

### 3.3 Gölgeler (`AppShadows`, yalnızca açık tema)

| Token | Değer | Kullanım |
|---|---|---|
| `none` | — | Kartlar varsayılan olarak gölgesiz, 1 dp `border` kenarlıklı |
| `soft` | 0 2 8, `#EF6C00` %6 | Hover'daki kart, sabit başlık |
| `raised` | 0 4 12, `#EF6C00` %30 | Ortadaki oluştur butonu, FAB |
| `sheet` | 0 −4 24, `#2A1A12` %8 | Bottom sheet, alt menü |

### 3.4 Boyutlar (`AppSizes`)

| Öğe | Değer |
|---|---|
| En küçük dokunma alanı | 48 × 48 |
| İkon | 20 (satır içi), 24 (varsayılan), 36 (klasör) |
| Ana buton yüksekliği | 52 |
| İkincil buton yüksekliği | 48 |
| Input ve arama kutusu yüksekliği | 52 |
| Filtre chip'i yüksekliği | 36 |
| Etiket chip'i yüksekliği | 32 |
| Üst bar yüksekliği | 56 (açılan ekranlar), 64 (sekme ekranları) |
| Alt menü yüksekliği | 64 + cihazın alt güvenli alanı |
| Ortadaki oluştur butonu | 48 × 48 daire |
| Avatar | 36 (üst bar), 80 (profil) |
| Not kartı ikon kutusu | 40 × 40 |
| Boş durum dairesi | 88 × 88, ikon 40 |

### 3.5 İkonlar ve hareket

- Material Icons "outlined" seti, 24 dp; seçili sekmede "filled" veya "rounded" karşılığı.
- İkon rengi: varsayılan `textSecondary`, aktif `primary`, beyaz zeminde dekoratif `secondary`.
- Geçişler: ekranlar arası platform varsayılanı; sheet 250 ms; chip, kart ve seçim değişimi 150 ms `easeOut`.
- "Reduce motion" açıkken dekoratif animasyonlar kapatılır.

---

## 4. Bileşenler

Her bileşen `shared/widgets` altında tek dosyadır ve semantic label taşır.

### 4.1 Butonlar

| Bileşen | Görünüm |
|---|---|
| `QelvoriPrimaryButton` | `FilledButton`, yükseklik 52, kapsül, yatay boşluk 24, `labelLarge`; ikonlu sürümde ikon 20, ikon–metin arası 8; durumlar §1.2 |
| `QelvoriOutlinedButton` | `OutlinedButton`, yükseklik 48, kapsül, 1 dp `border` kenarlık, metin `primary` |
| `QelvoriTextButton` | `TextButton`, metin `primary`, `labelLarge` |
| Yıkıcı buton | `FilledButton`, zemin `error`, metin beyaz; yalnızca onay dialog'larında |
| İkon buton | 48 × 48 dokunma alanı, ikon 24, tooltip zorunlu |

### 4.2 Giriş alanları

- `QelvoriTextField`: yükseklik 52, zemin `surface`, 1 dp `border` kenarlık, köşe 16, iç boşluk 16 × 14.
  Odakta 1.5 dp `primary`, hatada 1.5 dp `error` ve altında `bodySmall` `error` metin. Etiket `bodyMedium` `textSecondary`.
- Şifre alanı: sağda göster/gizle ikon butonu (tooltip "Show password" / "Hide password").
- `QelvoriSearchField` (arama kutusu): yükseklik 52, kapsül, zemin `surface`, 1 dp `border`, solda 20 dp arama ikonu (`textSecondary`), ipucu `bodyMedium` `textSecondary`.
  Ana sayfada dokununca Search ekranını açar; Search ekranında gerçek input'tur.

### 4.3 Chip'ler

- **Filtre chip'i** (All / Folders / Tags): yükseklik 36, kapsül, yatay boşluk 16, `labelMedium`.
  Seçili: zemin `primary`, metin beyaz, onay işareti yok. Seçili değil: zemin `surface`, 1 dp `border`, metin `textPrimary`.
- **Etiket chip'i**: yükseklik 32, kapsül, zemin `primaryLight`, metin `onPrimaryLight` `labelMedium`, biçim `#etiket`.
- **Klasör chip'i** (editörde): yükseklik 32, kapsül, zemin `surface`, 1 dp `border`, solda 18 dp klasör ikonu.

### 4.4 Kartlar

Ortak: zemin `surface`, köşe 20, 1 dp `border`, gölge yok (hover'da `soft`), basınca ripple.

**Not kartı — `QelvoriNoteCard`**

```
Card (radius 20, border 1)
└─ InkWell
   └─ Padding (left 14, top 12, right 4, bottom 12)
      └─ Row (crossAxis: start)
         ├─ IconTile 40×40, radius 12, zemin primaryLight, ikon description_outlined 20 primary
         ├─ SizedBox(width: 12)
         ├─ Expanded → Column
         │  ├─ Text(title)    titleSmall, 1 satır
         │  ├─ SizedBox(4)
         │  ├─ Text(preview)  bodySmall textSecondary, 2 satır (boşsa gizli)
         │  ├─ SizedBox(4)
         │  └─ Text(meta)     labelSmall textSecondary: "2 h ago  #java  #security"
         ├─ IconButton(star)  48×48; dolu: favorite rengi, boş: textSecondary
         └─ PopupMenuButton(more_vert) → Archive / Unarchive, Move to trash
```

En az yükseklik 76. Kartlar arası 12. Sola kaydırma: zemin `errorLight`, sağda çöp ikonu; çöp kutusuna taşır ve "Undo" sunar.

**Klasör kartı — `QelvoriFolderCard`**

```
Card (radius 20, border 1), grid'de en-boy oranı 1.45
└─ InkWell → Padding (14, 12, 4, 12) → Column
   ├─ Row
   │  ├─ Icon folder_rounded 36, klasör rengi
   │  ├─ Spacer
   │  └─ PopupMenuButton(more_horiz) → Rename, Delete
   ├─ Spacer
   ├─ Text(name)       titleSmall, 1 satır
   └─ Text("4 notes")  bodySmall textSecondary
```

"New folder" kartı: zemin `primaryLight` %50, 1 dp `primary` %30 kenarlık, ortada `create_new_folder_outlined` 30 dp ve "New folder" (`labelLarge` `primary`).

**AI kartı — `QelvoriAiCard`**

```
Material (radius 24, AI gradient 135°)
└─ InkWell → Padding(20) → Row
   ├─ Expanded → Column
   │  ├─ Row: Icon auto_awesome 22 beyaz, 8, Text("Ask your AI assistant") titleMedium beyaz
   │  ├─ SizedBox(10)
   │  ├─ Text('"What do I know about Spring Boot?"')  bodySmall beyaz %85
   │  └─ Text("Answers come from your own notes.")    bodySmall beyaz %70
   ├─ SizedBox(12)
   └─ Circle 40, beyaz %20, Icon arrow_forward beyaz
```

Özellik hazır değilse kart görünür kalır; dokununca "Coming next" bilgisi verir.

**İstatistik kartı — `QelvoriStatCard`**

```
Card (radius 20, border 1) → Padding(16) → Column (crossAxis: start)
├─ IconTile 36×36, radius 12, zemin primaryLight, ikon 20 primary
├─ SizedBox(12)
├─ Text(value)  headlineSmall 700 primaryDark (ör. "67")
└─ Text(label)  bodySmall textSecondary (ör. "Notes")
```

Grid'de 2 kolon (telefon), 4 kolon (tablet/web), aralık 12. Yalnızca backend'in gerçekten sağladığı sayılar gösterilir; uydurma grafik yoktur.

### 4.5 Alt menü — `QelvoriBottomNavigation`

```
DecoratedBox (zemin surface, üst kenarlık 1 dp border)
└─ SafeArea(top: false) → SizedBox(height: 64) → Row
   ├─ NavItem Home       home_outlined / home_rounded
   ├─ NavItem Knowledge  library_books_outlined / library_books
   ├─ CreateButton       daire 48, zemin primary, ikon add 24 beyaz, gölge raised, tooltip "New note"
   ├─ NavItem Favorites  star_outline_rounded / star_rounded
   └─ NavItem Profile    person_outline / person
```

NavItem: her biri `Expanded`, ikon 24 + 2 + yazı 11 sp. Seçili: ikon dolu, `primary`, yazı 600. Seçili değil: `textSecondary`.
Semantics: `button: true`, `selected` durumu, etiket sekme adı. Seçili sekmeye tekrar dokunmak o sekmenin başına döner.

### 4.6 Üst bar — `QelvoriAppBar`

- Zemin `background`, gölge ve renk geçişi yok, başlık sola hizalı.
- **Sekme ekranları:** yükseklik 64, başlık `headlineSmall`.
- **Açılan ekranlar:** yükseklik 56, solda geri butonu, başlık `titleLarge`, sağda en fazla 3 ikon buton ve bir "more" menüsü.

### 4.7 Sheet, dialog ve snackbar

- **Bottom sheet:** zemin `surface`, üst köşeler 28, tutamaç 32 × 4 (`border` rengi, üstten 12), iç boşluk 24 (üst 0), en fazla ekranın %80'i.
- **Dialog:** zemin `surface`, köşe 24, iç boşluk 24, başlık `titleLarge`, içerik `bodyMedium`, butonlar sağda (İptal metin buton, onay dolu buton).
- **Snackbar:** floating, köşe 14, zemin `snackbar`, kenar boşluğu 16; "Undo" aksiyonu varsa 4 sn sonra kendiliğinden kapanır.

### 4.8 Durum ekranları

| Bileşen | Yapı |
|---|---|
| `QelvoriLoadingView` | Ortada 32 dp `CircularProgressIndicator` (`primary`). Liste içi yüklemede 3 adet iskelet kart (`surfaceMuted`, köşe 20, yükseklik 76) |
| `QelvoriEmptyState` | Üstte 100 dp boşluk, 88 dp `primaryLight` daire içinde 40 dp `primary` ikon, 20, başlık `titleMedium`, 4, açıklama `bodyMedium` `textSecondary`, isteğe bağlı 16 + ana buton. Kaydırılabilir (çekerek yenileme çalışsın) |
| `QelvoriErrorState` | Ortada mesaj `bodyMedium`, 16, "Try again" ikincil butonu |
| Satır içi hata | `errorLight` zeminli kutu, köşe 16, iç boşluk 12, metin `error` |

---

## 5. Ekranlar

Her ekran için yükleme, veri, boş durum, hata ve bağlantı yok durumları tasarlanır.
Widget ağaçları telefon yerleşimini gösterir; tablet ve web farkları §6'dadır.

### 5.1 Splash

**Amaç:** Marka ve oturum kontrolü (en fazla ~1 sn; uzun ağ isteği bekletilmez).

```
Scaffold (zemin: dikey gradient #FFFAF5 → #FFF0E0, altta accentSoft dalga)
└─ Center → Column (mainAxisSize: min)
   ├─ Logo 96×96 (Q + yıldız, primary)
   ├─ SizedBox(16)
   ├─ Text("QELVORI")  displaySmall primary, harf aralığı 2
   ├─ SizedBox(8)
   ├─ Text("Your knowledge, always with you.")  bodyMedium textSecondary
   ├─ SizedBox(32)
   └─ CircularProgressIndicator 24, strokeWidth 2
```

Yönlendirme: oturum varsa Home, onboarding görülmediyse Onboarding, değilse Login.

### 5.2 Onboarding

```
Scaffold (zemin background)
└─ SafeArea → Column
   ├─ Align(right) → TextButton("Skip")
   ├─ Expanded → PageView (3 sayfa)
   │  └─ Padding(h 24) → Column (center)
   │     ├─ İllüstrasyon 220×220 (accentSoft + primary)
   │     ├─ SizedBox(32)
   │     ├─ Text(title)  headlineMedium, ortalı
   │     ├─ SizedBox(12)
   │     └─ Text(body)   bodyMedium textSecondary, ortalı, en fazla 3 satır
   ├─ PageIndicator: 3 nokta 8 dp, seçili 24×8 kapsül primary, diğerleri border; aralık 8
   ├─ SizedBox(32)
   ├─ Padding(h 24) → QelvoriPrimaryButton("Get started" → Register), tam genişlik
   ├─ SizedBox(8)
   └─ TextButton("Sign in" → Login), sonra 24 boşluk
```

Sayfalar: 1) "Collect your knowledge" — notes, ideas and research in one place.
2) "Organize and discover" — Markdown, folders, tags and search. 3) "Grow it with AI" — summarize, explain and rewrite your notes.
Görüldü bilgisi `shared_preferences`'ta tutulur.

### 5.3 Login / Register

```
Scaffold (zemin background)
└─ SafeArea → Center → SingleChildScrollView(padding 24)
   └─ ConstrainedBox(maxWidth 420) → Column (stretch)
      ├─ Text("QELVORI")  titleLarge primary, harf aralığı 2
      ├─ SizedBox(8)
      ├─ Text(title)      headlineMedium ("Welcome back" / "Create your account")
      ├─ SizedBox(4)
      ├─ Text(subtitle)   bodyMedium textSecondary
      ├─ SizedBox(32)
      ├─ [Satır içi hata kutusu + 16]
      ├─ Register: QelvoriTextField("Name") + 16
      ├─ QelvoriTextField("Email") + 16
      ├─ Şifre alanı("Password")
      ├─ Register: 16 + Şifre alanı("Confirm password")
      ├─ Login: Align(right) TextButton("Forgot password?")
      ├─ SizedBox(24)
      ├─ QelvoriPrimaryButton("Sign in" / "Create account"); işlem sırasında 20 dp spinner
      ├─ SizedBox(16)
      ├─ "or" ayracı (Divider + bodySmall textSecondary)
      ├─ SizedBox(16)
      ├─ QelvoriOutlinedButton("Continue with Google", Google logosu 20)
      ├─ SizedBox(12)
      └─ TextButton("No account yet? Create one" / "Already have an account? Sign in")
```

Doğrulama: e-posta biçimi, boş alan, şifre 8–72 karakter, şifreler aynı ("Passwords don't match").
Google ve "Forgot password" backend hazır olana kadar gösterilmez.

### 5.4 Home

```
Scaffold (zemin background) + QelvoriBottomNavigation
└─ SafeArea → RefreshIndicator → ListView(padding 20, 12, 20, 32)
   ├─ Row: Text("QELVORI") titleLarge 800 primary harf aralığı 1.5 · Spacer · Avatar 36 (Profile'a gider)
   ├─ SizedBox(24)
   ├─ Text("Good morning, Ceyda 👋")  headlineSmall
   ├─ SizedBox(4)
   ├─ Text("Ready to explore today's knowledge?")  bodyMedium textSecondary
   ├─ SizedBox(20)
   ├─ QelvoriSearchField("Search notes...")
   ├─ SizedBox(20)
   ├─ QelvoriAiCard
   ├─ SizedBox(28)
   ├─ Row: Text("Recent notes") titleMedium · Spacer · TextButton("See all →")
   ├─ SizedBox(8)
   └─ En fazla 5 × QelvoriNoteCard, aralık 12
```

Selamlama: 05–11 "Good morning", 12–17 "Good afternoon", diğer saatler "Good evening".
Boş durum: "Recent notes" altında kart: ikon 40, "No notes yet", açıklama, "Write a note" butonu.
İleride (gerçek veri hazır olunca): favori klasörler yatay listesi (kart 140×100).

### 5.5 My Knowledge

```
Scaffold + QelvoriBottomNavigation
├─ AppBar(sekme): "My Knowledge" · IconButton(tune, "Archive and trash") → Archive, Trash
└─ RefreshIndicator → CustomScrollView
   ├─ Padding(16): QelvoriSearchField("Search...") · 16 · Wrap(filtre chip'leri: All, Folders, Tags; aralık 8) · 16
   ├─ All / Folders: SliverGrid(maxCrossAxisExtent 220, aralık 12, oran 1.45)
   │  └─ QelvoriFolderCard × n + "New folder" kartı
   ├─ Tags: Wrap(aralık 8) → etiket chip'leri "#redis · 3" (dokun: aç, more: Rename/Delete) + ActionChip("New tag")
   ├─ All: Text("All notes (67)") titleMedium, üst 24 alt 10
   └─ All: SliverList → QelvoriNoteCard, aralık 12, alt boşluk 32
```

Not sayıları istemcide yüklenen notlardan hesaplanır; sayfalama eklendiğinde backend'den alınır.
Klasör silme dialog'u: "The notes in this folder are kept; they just will not be in a folder any more."

### 5.6 Folder, Tag, Favorites, Archive listeleri

```
Scaffold
├─ AppBar: başlık klasör adı / "#tag" / "Favorites" (sekme stili) / "Archive";
│          klasör ve etikette more menüsü (Rename, Delete)
├─ FAB.extended("New note", edit_outlined) — Favorites ve Archive'da yok
└─ RefreshIndicator → ListView.separated(padding 16, 8, 16, 96; aralık 10) → QelvoriNoteCard
```

Boş durumlar: Favorites "No favorites yet", Archive "The archive is empty", klasör "This folder is empty", etiket "No notes with this tag".
Bu ekranlarda yeni not, o klasöre girer veya o etiketi alır.

### 5.7 Markdown not editörü

```
PopScope (çıkarken kaydeder; kaydedilemediyse "Leave without saving?" sorar)
└─ Scaffold (zemin surface)
   ├─ AppBar(56)
   │  ├─ leading: Geri
   │  ├─ title: kayıt durumu — "Saving…" / "Saved" (bodySmall textSecondary) / "Couldn't save · Retry" (error)
   │  └─ actions: AI (auto_awesome) · Favori yıldızı · Preview/Edit · More (Archive, Move to trash)
   └─ SafeArea → Column
      ├─ Expanded → Padding(h 20) → Column
      │  ├─ TextField(title)  headlineSmall, kenarlıksız, ipucu "Title", en fazla 200 karakter
      │  ├─ Wrap(aralık 8): klasör chip'i · etiket chip'leri · "Add tags" / "Edit tags" chip'i → organize sheet
      │  ├─ Divider
      │  ├─ [Markdown araç çubuğu, yükseklik 44: H1 H2 H3 · B I S · • 1. · " · <> · link · —]
      │  └─ Expanded: TextField(content, bodyLarge 16/26) veya MarkdownWidget(preview)
      └─ AI paneli (klavye açıkken gizli; AI butonu üst barda kalır)
         └─ Container(zemin background, üst kenarlık, padding 16, 12)
            ├─ Card → Row: Summarize · Rewrite · Explain · More (ikon 24 primary + labelSmall, eşit genişlik)
            ├─ SizedBox(12)
            └─ QelvoriPrimaryButton("Edit with AI", auto_awesome)
```

Organize sheet: "Folder" başlığı + ChoiceChip'ler ("No folder", klasörler, "+ New folder"); "Tags" başlığı + FilterChip'ler, "+ New tag"; sağ altta "Done".
Seçili metin yoksa ve işlem metni değiştiriyorsa "Apply to entire note?" onayı istenir.

### 5.8 AI işlem menüsü (`QelvoriAiActionSheet`)

```
BottomSheet
├─ Row: auto_awesome primary · "AI" titleMedium · Spacer · "On the selected text" / "On the whole note" (bodySmall)
└─ Gruplar (aralarında Divider):
   ├─ Summarize · Short summary · Main idea · Bullet points
   ├─ Rewrite · Make more professional · Simplify
   ├─ Expand · Continue writing · Explain
   └─ Ask AI
   Her öğe: ListTile (ikon 24, titleSmall yerine bodyLarge), yükseklik 56
```

### 5.9 AI sonuç önizleme (`QelvoriAiResultPreview`)

```
BottomSheet (en fazla %80)
├─ Row: auto_awesome 20 primary · işlem adı titleMedium
├─ SizedBox(16)
├─ Yükleniyor: 48 dp boşlukla ortada spinner
├─ Hata: satır içi hata kutusu ("AI couldn't complete this request." + mesaj) · 16 · "Try again"
└─ Sonuç:
   ├─ Container(zemin surfaceMuted, köşe 12, padding h 16) → MarkdownWidget
   ├─ SizedBox(16)
   └─ Wrap(sağa hizalı, aralık 8): Cancel · Regenerate · Copy · Replace (değiştirebiliyorsa) · Insert (dolu buton)
```

Replace yalnızca seçili metnin (seçim yoksa tüm notun) yerine geçer; Insert sonucu seçimin ya da notun sonuna ayrı paragraf olarak ekler.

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
│     ├─ Kaynak not kartları: yatay liste, kart 200×64, ikon + not başlığı, dokununca notu açar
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
      ├─ subtitle: snippet bodySmall, eşleşen kelimeler 700 + zemin primaryLight
      └─ trailing: arşivdeyse archive ikonu (tooltip "Archived")
```

Yazarken 350 ms beklenir; eski sorgunun geç gelen cevabı yenisinin sonucunu ezmez.

### 5.12 Trash

AppBar "Trash" + "Empty trash" metin butonu. Üstte bilgi: "Notes in the trash are deleted for good after 30 days." (bodySmall).
Her öğe: başlık, "Deleted 2 h ago", Restore ve "Delete for good" ikon butonları. Kalıcı silme ve boşaltma onay ister.

### 5.13 Profile ve Settings

```
Scaffold + QelvoriBottomNavigation
├─ AppBar(sekme): "Profile"
└─ ListView(padding 20)
   ├─ Avatar 80 (baş harf, zemin primary) · 12 · ad titleLarge · e-posta bodyMedium textSecondary
   ├─ SizedBox(28)
   ├─ Card (radius 20) — ListTile'lar (ikon 24, başlık bodyLarge, sağda chevron), aralarında Divider:
   │  Statistics · Archive · Trash
   ├─ SizedBox(16)
   ├─ Card — Settings: Appearance (System / Light / Dark) · AI preferences · Notifications · Security · About
   ├─ SizedBox(28)
   └─ QelvoriOutlinedButton("Sign out", logout ikonu)
```

Henüz çalışmayan ayarlar gösterilmez. API anahtarı gibi teknik ayarlar profilde yer almaz.

### 5.14 Statistics

```
Scaffold
├─ AppBar: Geri · "Statistics"
└─ ListView(padding 20)
   ├─ GridView(2 kolon, aralık 12, oran 1.3): QelvoriStatCard × 4
   │  Notes · Folders · Favorites · Created this week
   └─ (İleride) Klasörlere göre dağılım: halka grafik 160 dp, ortada toplam; açıklama listesi
```

Yalnızca backend'den doğrulanabilen sayılar gösterilir.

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
| Renk tokenları (açık ve koyu), tipografi (Inter), spacing, radius, gölge ve boyut tokenları | Uygulandı (`core/theme`) |
| Koyu tema ve Profile > Appearance (System / Light / Dark) | Uygulandı |
| Home, My Knowledge, listeler, editör, AI menüsü ve önizleme, Search, Trash, Profile | Var, tokenları kullanıyor |
| Splash, Onboarding, şifre tekrarı, Statistics, Settings, Markdown araç çubuğu | Yapılacak |
| AI Assistant sohbet ekranı | "My Knowledge" (RAG) ile birlikte yapılacak |
| Tablet ve web yerleşimleri | Yapılacak |
