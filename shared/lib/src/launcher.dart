import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> callNumber(String phone) async {
  await launchUrl(Uri(scheme: 'tel', path: phone));
}

/// يفتح تطبيق الخرائط الخارجي للملاحة لنقطة معينة.
Future<void> openNavigation(LatLng p) async {
  await launchUrl(
    Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}&travelmode=driving'),
    mode: LaunchMode.externalApplication,
  );
}

/// يحول رقم عراقي (07xx...) لصيغة دولية لواتساب.
String waNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0')) d = '964${d.substring(1)}';
  return d;
}

Future<void> openWhatsApp(String phone) async {
  await launchUrl(
    Uri.parse('https://wa.me/${waNumber(phone)}'),
    mode: LaunchMode.externalApplication,
  );
}
