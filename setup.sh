#!/usr/bin/env bash
# شغّله من مجلد المشروع بعد تثبيت Flutter و Firebase CLI و flutterfire
set -e
setup_app () {  # المجلد  اسم_التطبيق_على_الجوال
  (
    cd "$1"
    flutter create --org com.obra --project-name "$1" .
    M=android/app/src/main/AndroidManifest.xml
    if ! grep -q ACCESS_FINE_LOCATION "$M"; then
      sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent><intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent></queries>\n    <application#' "$M"
    fi
    sed -i "s#android:label=\"[^\"]*\"#android:label=\"$2\"#" "$M"
    for G in android/app/build.gradle android/app/build.gradle.kts; do
      [ -f "$G" ] && sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 23/; s/minSdkVersion flutter.minSdkVersion/minSdkVersion 23/' "$G"
    done
    flutterfire configure   # اختر مشروع Firebase ومنصة Android
    flutter pub get
    dart run flutter_launcher_icons   # يولّد أيقونة اوبرا
  )
}
setup_app passenger_app "اوبرا"
setup_app driver_app "اوبرا سائق"
echo "تم. للبناء: cd passenger_app && flutter build apk --release"
