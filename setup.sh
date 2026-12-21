#!/usr/bin/env bash
# شغّله من مجلد المشروع بعد تثبيت Flutter و Firebase CLI و flutterfire
set -e
for app in passenger_app driver_app; do
  (
    cd "$app"
    flutter create --org com.yourname --project-name "$app" .
    M=android/app/src/main/AndroidManifest.xml
    if ! grep -q ACCESS_FINE_LOCATION "$M"; then
      sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application#' "$M"
    fi
    for G in android/app/build.gradle android/app/build.gradle.kts; do
      [ -f "$G" ] && sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 23/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' "$G"
    done
    flutterfire configure   # اربط التطبيق بمشروع Firebase (اختر Android)
    flutter pub get
  )
done
echo "تم. للبناء: cd passenger_app && flutter build apk --release"
