# Main branch par wahi "smoky MT" splash lane ka brief

Arena branch (`arena/203fc61a-quiz`) ke APK me jo halka, smoke-jaisa **MT**
monogram launch par dikhta hai, wo `main` ke APK me nahi aata. Jaanch poori ho
chuki hai; wajah do alag jagah ki kami hai, dono `main` par.

## Diagnosis (blob-level saboot)

| cheez | `main` | arena branch |
|---|---|---|
| `flutter_app/android/` folder | **0 files** — CI har build me `flutter create .` + `cp -R android_overlay/app/. android/app/` karta hai | pehle 9 committed files thin, par CI ka `rm -rf android` unhe har build uda deta tha (**vestigial**; ab saaf ho chuki hain) |
| `android_overlay/app/src/main/res/` | **nahi hai** ⇒ native launch frame stock `flutter create` wala plain white hai, bina logo | (ab yahan bhi nahi; native frame stock white hi hai) |
| `lib/screens/splash_screen.dart` | blob `6d191fb` — koi logo asset load hi nahi karta | blob `71ed568` — `assets/data/icon/launch_logo.png` load karta hai, ~900 ms dikha kar fade karta hai |
| `assets/data/icon/launch_logo.png` | **nahi hai** (`icon/` me sirf `appicon.png.jpeg`) | hai, blob `55bc37e80ac9c186c629da377b54b97a29703d8e` (37,506 B) |

Net: `main` ka APK = white native frame → bina-logo Flutter splash. Arena ka
APK = white native frame → **smoky MT** Flutter splash. Fark sirf in do files
se hai; koi aur branch difference isme shamil nahi.

## Apply (jis session me `main` par write access hai, wahin)

```bash
git fetch origin arena/203fc61a-quiz
git checkout main

# 1. Flutter splash + uska logo (zaroori — isi se MT aata hai)
git archive origin/arena/203fc61a-quiz \
  flutter_app/lib/screens/splash_screen.dart \
  flutter_app/assets/data/icon/launch_logo.png | tar -x

# 2. Native launch frame par bhi logo (recommended, optional)
#    8d74375 wo commit hai jisme arena branch par res/ tree abhi maujood tha.
mkdir -p /tmp/mtres flutter_app/android_overlay/app/src/main
git archive 8d74375 flutter_app/android/app/src/main/res | tar -x -C /tmp/mtres
cp -R /tmp/mtres/flutter_app/android/app/src/main/res \
      flutter_app/android_overlay/app/src/main/

# verify
ls -l flutter_app/assets/data/icon/launch_logo.png
git hash-object flutter_app/assets/data/icon/launch_logo.png
#   ummeed: 55bc37e80ac9c186c629da377b54b97a29703d8e  (37506 bytes)
ls flutter_app/android_overlay/app/src/main/res/drawable-xhdpi/launch_logo.png

git add flutter_app/lib/screens/splash_screen.dart \
        flutter_app/assets/data/icon/launch_logo.png \
        flutter_app/android_overlay
git commit -m "feat(splash): white launch frame with the smoky MT mark"
git push
```

`pubspec.yaml` me kuch nahi badalna: `main` ka assets block
`- assets/data/icon/` pehle se declare karta hai, isliye logo apne aap bundle
ho jayega.

## Expected result

- Sirf step 1: `main` ka APK arena branch jaisa dikhega — white native frame,
  phir ~900 ms smoky MT, phir home.
- Step 1 + 2: MT pehle native frame se hi dikhega (Flutter engine ke uthta hi
  logo), hand-over aur bhi seamless. Arena branch abhi step-1 wala look rakhti
  hai.
- Dono me `values/colors.xml` ka `launch_background = #FFFFFF` native frame ko
  white rakhta hai, taaki logo ke aas-paas koi colour band na dikhe.

## Kyon overlay me, `android/` me nahi

`main` ka workflow `flutter create .` se poora scaffold har build banata hai aur
phir overlay copy karta hai; `android/` ko repo me commit karne par wo adhoora
scaffold (bina `build.gradle`, bina `MainActivity.kt`) build tod sakta hai.
Isiliye res files ka ghar `android_overlay/app/src/main/res/` hai — `cp -R`
unhe generated scaffold ke upar merge kar dega.
