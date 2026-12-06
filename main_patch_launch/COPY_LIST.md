# `main` par is branch se kya copy karna hai — exact list

Verified 2026-10-12 against `origin/main` = `b4b1911`, is branch = `46b09bd`.
Dono history lines **unrelated** hain (koi common ancestor nahi), isliye ye list
file-by-file comparison se bani hai, merge se nahi.

Compile-check ho chuka hai: main par widget code ke saare local imports maujood
hain aur teeno third-party packages (`http`, `shared_preferences`, flutter) main
ke pubspec me declared hain. **Code ready hai; sirf data files missing hain.**

---

## 1. ZAROORI — ye 2 files nahi gayi to widgets chalenge hi nahi

| file | size | main par |
| --- | --- | --- |
| `flutter_app/assets/data/confusion_buster_index.json` | 137,218 B | ❌ missing |
| `flutter_app/assets/data/trap_to_truth_index.json` | 135,779 B | ❌ missing |

Wajah: `ConceptWidgetService.loadIndex()` index **sirf bundle se** padhta hai —
`rootBundle.loadString(kind.indexAsset)`. File na mile to exception catch hota
hai aur `ConceptIndex.empty` milta hai, jiska matlab dono home cards apni
**empty/offline state** dikhayenge: na topic, na day counter, na trap question.
Topic JSONs CDN mirrors se aate hain, par index bundled hona zaroori hai.

Main ka `pubspec.yaml` `assets/data/` pehle se declare karta hai →
**koi pubspec edit nahi chahiye.** Bas ye 2 files usi folder me daalni hain.

```bash
git fetch origin arena/203fc61a-quiz
git archive origin/arena/203fc61a-quiz \
  flutter_app/assets/data/confusion_buster_index.json \
  flutter_app/assets/data/trap_to_truth_index.json | tar -x
```

GitHub web se karna ho to ye 2 raw URLs download karke
`flutter_app/assets/data/` me upload kar do:

- `https://raw.githubusercontent.com/zxcty54/quiz/arena/203fc61a-quiz/flutter_app/assets/data/confusion_buster_index.json`
- `https://raw.githubusercontent.com/zxcty54/quiz/arena/203fc61a-quiz/flutter_app/assets/data/trap_to_truth_index.json`

## 1B. ZAROORI agar home feed mere branch jaisa chahiye — 2 files

| file | kya badla |
| --- | --- |
| `flutter_app/lib/screens/tabs/home_tab.dart` | Reality Check card home se hata (content repo me zinda hai; wapas lane ki line comment me likhi hai) |
| `flutter_app/lib/widgets/concept_teaser_card.dart` | dono concept cards ka naya KYB-style heading (icon tile + widget ka naam + ek line jo batati hai widget kya hai; topic `AAJ KA TOPIC` label ke neeche) |

Main par abhi purana home_tab hai, yaani Reality Check card wahan dikhta rahega
aur headings purani rahengi. Dono files byte-for-byte replace karo:

```bash
git archive origin/arena/203fc61a-quiz \
  flutter_app/lib/screens/tabs/home_tab.dart \
  flutter_app/lib/widgets/concept_teaser_card.dart | tar -x
```

GitHub web se: har file ko branch `arena/203fc61a-quiz` par kholo → **Copy raw
file** → main par usi path wali file me paste → Commit to main.

## 2. ZAROORI — splash par MT logo (koi ek rasta)

**Rasta A (recommended, koi copy nahi):**

```bash
git apply main_patch_launch/splash_logo_main.patch
```

61 lines, main ke exact blob par `git apply --check` verified. Logo image main
par pehle se hai (`flutter_app/assets/data/launch_logo.png`, blob `55bc37e8…`,
37,506 B) — patch sirf splash ko use load karna sikhata hai, purana gradient
tile `errorBuilder` fallback ban jata hai.

**Rasta B (poora splash design badalna ho):** ab sirf **ek** file —
`flutter_app/lib/screens/splash_screen.dart` (227L, loading bar + brand tile).
Logo ka path dono branches par ek jaisa kar diya gaya hai
(`assets/data/launch_logo.png`; is branch ki purani `assets/data/icon/` wali
copy yahin move ho gayi), isliye image copy karne ki zaroorat nahi.

**Zaroori samajh:** artwork transparent par HALKA lavender monogram hai, light
splash par dikhta hi nahi. Isliye splash ab use brand blue-violet gradient tile
(128×128) par dikhata hai — wahi look jo launcher icon ka hai. Purana splash
(path galat ya tile ke bina) lagaya gaya to logo phir invisible rahega.

Rasta A aur B ek saath mat lagana (dono same tile badalte hain).

## 3. OPTIONAL — offline category artwork (teeno saath, warna build FAIL)

Ye ek feature hai jo main par nahi hai: `ContentImage` artwork ko APK me bundle
karke dikhata hai (pehli launch par, offline, bina CDN). Main par wo version
sirf CDN se image khinchna hai.

| cheez | main par |
| --- | --- |
| `flutter_app/lib/widgets/content_image.dart` | different (main 129L CDN-only, yahan 172L bundled) |
| `flutter_app/assets/images/knowyourbihar/` — 19 `.webp` | ❌ missing |
| `flutter_app/pubspec.yaml` — 1 asset line (+ comment) | ❌ missing |

**Teeno ek saath hi le jao.** Sirf `content_image.dart` ya sirf `pubspec.yaml`
gaya to `flutter build` fail hoga: "asset directory doesn't exist".
(Reality-check artwork is branch se hat chuka hai — wo ab bundle nahi hota.)

```bash
git archive origin/arena/203fc61a-quiz \
  flutter_app/lib/widgets/content_image.dart \
  flutter_app/assets/images/knowyourbihar \
  flutter_app/pubspec.yaml | tar -x
```

## 4. OPTIONAL — native launch frame (Flutter splash se pehle ka white pal)

`flutter_app/android_overlay/app/src/main/res/` — main ke overlay me `res/`
folder hai hi nahi, isliye native window stock white dikhta hai. Dono build
workflows `android/` ko `rm -rf` karke `flutter create` chalate hain aur sirf
`android_overlay/` copy karte hain, to yahi folder kaam karta hai.

Is branch ke `8d74375` se:

```bash
git archive 8d74375 flutter_app/android_overlay/app/src/main/res | tar -x -C /tmp/mtres
cp -R /tmp/mtres/flutter_app/android_overlay/app/src/main/res/. \
      flutter_app/android_overlay/app/src/main/res/
```

`AndroidManifest.xml` copy **mat** karna — usme sirf whitespace ka farq hai.

## 5. OPTIONAL — FCM / push notifications

`flutter_app/android/app/google-services.json` main par nahi hai. Par main ka
workflow ise gracefully handle karta hai: secret `GOOGLE_SERVICES_JSON_BASE64`
→ warna committed file → warna "FCM will remain disabled" + `exit 0`. Yani
**build nahi tootega**. Secret set kiye bina FCM chahiye ho tabhi copy karo
(Firebase config ko git me rakhna aapka call hai).

---

## 6. Reality Check — code delete, sirf JSON content bacha

Is branch par reality widget ka poora code hataya gaya hai: teaser card, hub +
topic screens, model, service — aur bundled 31 artwork `.webp` + pubspec ki
asset line bhi. Jo bacha hai wo sirf content hai:
`flutter_app/content/reality_truth/reality_truth_cards.json` (700,745 B) —
science-stories wale pattern par APK se bahar, git me safe. Main par JSON
abhi `assets/data/` me bundled hai; wahan bhi isi jagah move kar sakte ho
(APK se 700 KB kam) ya wahin chhod sakte ho, dono me code ko farq nahi padta.

Main par abhi bhi wo 5 dart files + 31 webp + pubspec line maujood hain. Jab
aap section 1B wala naya `home_tab.dart` main par lagayenge, wo code dead ho
jayega (koi import nahi). Main ko bhi is branch jaisa karna ho to wahan bhi
yahi 5 files, `flutter_app/assets/images/reality_truth/` folder aur pubspec ki
`- assets/images/reality_truth/` line hata dena — **JSON mat hatana**.

Code wapas chahiye ho to commit `5968c7f` me poora maujood hai:

```bash
git show 5968c7f:flutter_app/lib/widgets/reality_truth_teaser_card.dart
```

## Copy MAT karna — main ka apna kaam overwrite ho jayega

| file | kyun nahi |
| --- | --- |
| `lib/screens/sectional_cbt_screen.dart` | 1-line farq; main par aapka path refactor hai |
| `lib/screens/sectional_exam_screen.dart` | 1-line farq; same |
| `lib/screens/student_cbt_report_screen.dart` | sirf formatting |
| `lib/screens/subject_directory_screen.dart` | 1-line farq |
| `lib/screens/notifications_screen.dart` | 3-line farq; main ki taraf nayi |
| `android_overlay/.../AndroidManifest.xml` | sirf whitespace |
| `pubspec.yaml` | **akela kabhi nahi** — sirf section 3 ke bundle ke saath |

## Pehle se main par hai (byte-identical — dobara copy karne ki zaroorat nahi)

`concept_widget_models.dart`, `concept_widget_service.dart`,
`trap_to_truth_topic_screen.dart`, `confusion_buster_topic_screen.dart`,
`home_tab.dart`, `concept_teaser_card.dart`, `concept_topic_scaffold.dart`,
`concept_mcq_card.dart` — yani day-pacing, hub-free cards, mastery moment,
forgiving streak sab pahunch chuka hai.

## Copy ke baad

Main par ab tak koi APK build run nahi hua (recent runs sirf scheduled
scrapers hain) — yaani widget code main par **kabhi compile nahi hua**. Copy
karke ek build zaroor chalao: Actions → *Build MockTester Signed Android
Release (APK or AAB)* → `workflow_dispatch` on `main`. Index files missing
hone par build pass ho jata hai (koi compile error nahi), cards chupchap empty
state me reh jaate hain — isliye build green hone ka matlab ye nahi ki widgets
chal rahe hain.
