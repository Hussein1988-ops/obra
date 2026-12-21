# اوبرا (Obra) - تطبيق طلب سيارات

- `passenger_app/` اوبرا (الراكب) - أيقونة خضراء
- `driver_app/` اوبرا سائق - أيقونة برتقالية
- `shared/` كود مشترك (ليس تطبيقاً)
- `firestore.rules` قواعد الأمان الأولية
- `tools/make_icons.py` سكربت توليد الأيقونات (اختياري)

## التشغيل
1. ثبّت Flutter و Firebase CLI، ثم `dart pub global activate flutterfire_cli`
2. أنشئ مشروع Firebase وفعّل Authentication (Email/Password) و Firestore
3. شغّل `./setup.sh` (ينشئ ملفات أندرويد، يضيف الصلاحيات، يضبط الاسم والأيقونة، ويربط Firebase)
4. الصق `firestore.rules` في Firestore > Rules
5. البناء:
   - `cd passenger_app && flutter build apk --release`
   - `cd driver_app && flutter build apk --release`
   الناتج: `build/app/outputs/flutter-apk/app-release.apk`

## ملاحظات
- الخريطة OpenStreetMap، ويتبدل مزودها من `shared/lib/src/map_widgets.dart`.
- المسارات (OSRM) والبحث (Nominatim) سيرفرات عامة للتجربة فقط.
- الأجرة تتعدل من `shared/lib/src/fare.dart`.
