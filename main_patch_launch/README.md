# Splash par MockTester logo — `main` ke liye ek-command patch

**Status (verified 2026-10-12 against `origin/main` = `b4b1911`):** main ke paas
logo image **pehle se hai** — `flutter_app/assets/data/launch_logo.png`, blob
`55bc37e80ac9c186c629da377b54b97a29703d8e`, 37,506 B — bilkul wahi image jo is
branch par `flutter_app/assets/data/icon/launch_logo.png` par hai. Wo `c170cdd`
("Refactor path handling for sectional mock exams") me judi thi.

Problem sirf itni hai ki main ka `flutter_app/lib/screens/splash_screen.dart`
(208 lines) us image ko **kahin load nahi karta**. Uski jagah ek gradient box
`Icons.insights_rounded` dikhata hai — isliye splash par MT logo nahi aata,
jabki image APK me bundled hai (`pubspec.yaml` `assets/data/` declare karta hai).

**Doosri, chhupi hui problem:** artwork khud transparent background par HALKA
lavender MT monogram hai (visible pixels ki avg luminance ~228/255). Light
splash background par ye **dikhta hi nahi** — isliye jab ye image sahi path se
load bhi hui tab bhi screen khaali lagi. Monogram launcher icon wali deep
blue-violet tile par baithne ke liye bana hai; patch ab wahi tile paint karta
hai (`1E3A8A → 1D4ED8 → 5B21B6`, 128×128, borderRadius 30) aur monogram uske
upar `BoxFit.contain` se. Asset missing ho to safed `insights` icon fallback.

## Fix — ek command

Repo root se, `main` checkout par:

```bash
git apply main_patch_launch/splash_logo_main.patch
```

Patch 61 lines ka hai aur main ke exact blob ke against `git apply --check`
pass karta hai. Ye gradient tile ki jagah wahi 82×82 rounded tile lagata hai,
ab `Image.asset('assets/data/launch_logo.png')` ke saath, aur `errorBuilder`
me purana gradient+icon fallback rakhta hai (asset kabhi missing ho to laal
error box nahi dikhega). Baaki splash untouched: 2.2s bar, 2.4s wait,
onboarding/home navigation, tagline, bottom badge — sab waise ka waisa.

Verify:

```bash
git apply --check main_patch_launch/splash_logo_main.patch   # pehle, dry run
grep -n "launch_logo" flutter_app/lib/screens/splash_screen.dart
```

Koi nayi file nahi, **koi pubspec edit nahi**.

## Zaroori warning — pubspec copy mat karna

Is branch ka `flutter_app/pubspec.yaml` main ke pubspec se 2 lines zyada hai
(ek comment + ek asset entry):

```yaml
    - assets/images/knowyourbihar/     # 19 files, sirf is branch par
```

Wo 19 image files **main par maujood nahi**. Agar is branch ka pubspec main par
copy kiya gaya bina image dir ke, to `flutter build` fail hoga
("asset directory doesn't exist"). Ya to pubspec chhodo, ya knowyourbihar
folder bhi saath le jao. (Reality-check artwork is branch se hat chuka hai,
isliye wo ab is list me nahi.)

## Option B — poora splash file le jana (agar design badalna ho)

`main_patch_launch/splash_screen_for_main.dart` wahi 227-line splash hai jo
ab is branch par bhi chal raha hai (loading bar + brand tile). Logo ka path
ab **dono branches par ek jaisa** hai (`assets/data/launch_logo.png`), isliye
sirf splash file chahiye:

```bash
git fetch origin arena/203fc61a-quiz
git archive origin/arena/203fc61a-quiz \
  flutter_app/lib/screens/splash_screen.dart | tar -x
```

## Baaki sab main par pahunch chuka hai

`origin/main` aur is branch ki history **unrelated** hai (koi common ancestor
nahi), isliye merge/fast-forward possible nahi — files main par GitHub web se
copy hui hain. Jo 7 widget files check ki gayi, sab **byte-identical** hain:

| file | main vs is branch |
| --- | --- |
| `lib/models/concept_widget_models.dart` | identical |
| `lib/services/concept_widget_service.dart` | identical |
| `lib/screens/trap_to_truth_topic_screen.dart` | identical |
| `lib/screens/confusion_buster_topic_screen.dart` | identical |
| `lib/screens/tabs/home_tab.dart` | identical |
| `lib/widgets/concept_teaser_card.dart` | identical |
| `lib/widgets/concept_topic_scaffold.dart` | identical |
| `lib/screens/splash_screen.dart` | **different** — isi patch ka subject |
| `pubspec.yaml` | **different** — upar wali warning |

Matlab: mastery card, forgiving streak, day-pacing, hub-free cards — sab main
par hai. Pending sirf splash logo hai.

## Optional cleanup (main ke APK se 1.4 MB)

Main par abhi bhi `flutter_app/assets/data/science_stories_month_01..12.json`
bundled hain, jabki `home_tab.dart` main par bhi identical hai — yaani
science-story card wahan se hat chuka hai aur in JSONs ko koi screen nahi
kholta. Is branch par ye 12 files `flutter_app/content/science_stories/` me
move kar di gayi thi (git me rehti hain, APK se bahar). Main par wahi karna ho:

```bash
mkdir -p flutter_app/content/science_stories
git mv flutter_app/assets/data/science_stories_month_*.json \
       flutter_app/content/science_stories/
```

`lib/services/science_story_service.dart` me `assetFolder = 'assets/data'`
likha rahega, to `bundledMonths` kuch nahi milega (wahi behaviour jo is branch
par hai) — dobara bundle karna ho to files wapas `git mv` kar dena.

## Native launch frame

Ye patch Flutter splash theek karta hai (jo user ko dikhta hai). Usse pehle ka
native window background main par stock white hi rahega, kyunki dono build
workflows `android/` ko `rm -rf` karke `flutter create` se banate hain aur sirf
`android_overlay/` copy karte hain — main ke overlay me `res/` hai hi nahi. Wo
bhi chahiye to is branch ka `8d74375` wala overlay res le jana padega:

```bash
git archive 8d74375 flutter_app/android_overlay/app/src/main/res | tar -x -C /tmp/mtres
cp -R /tmp/mtres/flutter_app/android_overlay/app/src/main/res/. \
      flutter_app/android_overlay/app/src/main/res/
```
