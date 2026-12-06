# GitHub web se karna ho to — poora tarika (git/PC ki zaroorat nahi)

Repo **public** hai, isliye neeche ke download links bina login ke khul jaate hain.
`git apply` wala rasta bhool jao — wo sirf tab kaam aata hai jab PC par git ho.
Yahan teen kaam hain: **2 file upload**, **1 file paste**, **1 build run**.

---

## Step 1 — 2 index JSONs upload (sabse zaroori)

Ye 2 files main par hain hi nahi, aur inke bina dono widget cards khaali
(empty state) rahenge: na topic, na `DIN n / 206`, na trap question.

**a) Download** — ye 2 links browser me kholo:

- https://raw.githubusercontent.com/zxcty54/quiz/arena/203fc61a-quiz/flutter_app/assets/data/confusion_buster_index.json
- https://raw.githubusercontent.com/zxcty54/quiz/arena/203fc61a-quiz/flutter_app/assets/data/trap_to_truth_index.json

Har page par `Ctrl+S`. "Save as type" me **All files** chuno aur naam **exactly**
`confusion_buster_index.json` / `trap_to_truth_index.json` rakho — browser kabhi
kabhi `.txt` jod deta hai (`...json.txt`), wo hata dena. Phone par ho to link
par long-press → "Download linked file".

**b) Upload** — GitHub par main branch ke isi folder tak jao:

https://github.com/zxcty54/quiz/tree/main/flutter_app/assets/data

Wahan **Add file → Upload files** → dono JSON drag/drop (ya "choose your
files") → neeche **"Commit directly to the `main` branch"** selected rakho →
**Commit changes**.

> Upload hamesha us folder me jata hai jahan khade hokar "Add file" dabaya —
> isliye pehle `flutter_app/assets/data` tak pahunchna zaroori hai. Repo root
> se upload kiya to files galat jagah chali jaayengi.

Pubspec me `assets/data/` pehle se declared hai → koi edit nahi chahiye.

## Step 2 — splash file paste (MT logo)

Logo image main par pehle se maujood hai (`flutter_app/assets/data/launch_logo.png`),
bas splash use load nahi karta. To poori file replace kar denge — patch ki
zaroorat nahi.

**a) Content copy karo** — ye file main par paste karne layak taiyar hai
(main ka apna splash + logo fix, 228 lines, baaki sab kuch untouched):

https://github.com/zxcty54/quiz/blob/arena/203fc61a-quiz/main_patch_launch/splash_screen_for_main.dart

Us page par **Copy raw file** button dabao (ya Raw → `Ctrl+A` → `Ctrl+C`).

Dikhega kaisa: `main_patch_launch/splash_preview.png` (light splash par deep
blue-violet tile + MT monogram).

**b) main par paste karo** — ye link seedha editor kholta hai:

https://github.com/zxcty54/quiz/edit/main/flutter_app/lib/screens/splash_screen.dart

Editor me `Ctrl+A` (sab select) → `Delete` → `Ctrl+V` (paste) →
**"Commit directly to the `main` branch"** → **Commit changes**.

Kya badla: 128×128 ki deep blue-violet gradient tile (wahi look jo launcher
icon ka hai) aur uske upar MT monogram. Ye zaroori hai kyunki artwork khud
**transparent background par halka lavender** hai — light splash par bina tile
ke ye dikhta hi nahi, isi liye ab tak logo "kahin nahi aaya". Asset kabhi
missing ho to safed `insights` icon fallback. Loading bar (2.2s), wait (2.4s),
onboarding/home navigation, tagline, bottom badge — sab waise ka waisa.

> Dhyan rahe: `arena/203fc61a-quiz` branch par jo paste pehle kiya gaya tha wo
> **main ke liye** bane purane version tha (82×82 tile, bina gradient ke) — usme
> logo invisible hi rehta. Branch par ab fixed version hai; main par **yahi naya**
> file paste karna.

## Step 3 — main par build chalao

Main par ab tak koi APK build hua hi nahi, yaani widget code wahan kabhi
compile nahi hua. Ek build zaroor chalao:

https://github.com/zxcty54/quiz/actions/workflows/build_apk.yml

→ **Run workflow** → Branch: **`main`** → **Run workflow**.
(~8-10 min; page ke bottom me artifact `MockTester_Android_APK_<versionCode>`
aayega.)

## Step 4 — install karke ye check karo

1. Splash par **MT logo** dikhe (pehle generic gradient icon tha).
2. Home par Trap to Truth / Confusion Buster cards par **`DIN 1 / 206`** aur
   right side `N dekhe` likha ho.
3. TTT card par **trap question** dikh raha ho.
4. Card tap → topic khule → saare MCQ reveal karo → last me
   **TOPIC MASTERED** + tally + "THE LINE TO KEEP" + **🔥 1 din ki streak**
   + "Play it again" + "agla topic kal khulega 🔒".
5. Wapas home par card ke saamne **`Mastered ✓✓`**.

**Agar `DIN 1 / 206` na dikhe aur card khaali lage** → matlab Step 1 ki files
sahi folder me nahi pahunchi. Check karo ki
`flutter_app/assets/data/` me dono `*_index.json` dikh rahe hain, aur naam me
`.txt` ya double extension nahi juda.

---

## Optional (abhi zaroori nahi)

- **Native white frame hatana** (Flutter splash se pehle ka ek pal): iske liye
  `android_overlay/app/src/main/res/` ke kai files web se upload karne padenge.
  Pehle upar wale 3 step kar lo; ye baad me dekh lenge.
- **Offline category artwork**: 19 `knowyourbihar` `.webp` +
  `content_image.dart` + pubspec ki 1 line — teeno saath, warna build fail.
  Web se 19 file upload thakaane wala kaam hai, isliye tabhi karo jab sach me
  chahiye. (Reality-check artwork bundle ab hai hi nahi — widget retire ho
  chuka, sirf uska JSON bacha hai.)
- **1.4 MB bachana**: main par `assets/data/science_stories_month_01..12.json`
  abhi bhi bundled hain jabki science-story card hat chuka hai. Web se un 12
  files ko delete kar sakte ho (har file → 🗑 Delete → Commit to main).
  `science_story_service.dart` chupchap bundled months khali maan lega, koi
  crash nahi.

## Copy MAT karna

`sectional_cbt_screen.dart`, `sectional_exam_screen.dart`,
`student_cbt_report_screen.dart`, `subject_directory_screen.dart`,
`notifications_screen.dart`, `AndroidManifest.xml`, aur **`pubspec.yaml` akela**
(wo sirf artwork bundle ke saath). Inme main ka apna path refactor hai ya sirf
whitespace ka farq — is branch ki taraf purani hai.
