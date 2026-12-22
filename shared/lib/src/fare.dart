import 'package:flutter/material.dart';

/// نوع الرحلة: اقتصادي / مريح / عائلي. عدّل الأسماء والمضاعفات حسب رغبتك.
class RideType {
  final String id, name, desc;
  final double multiplier;
  final int seats;
  final IconData icon;
  const RideType(this.id, this.name, this.desc, this.multiplier, this.seats, this.icon);
}

const rideTypes = <RideType>[
  RideType('economy', 'اقتصادي', 'سيارة عادية', 1.0, 4, Icons.directions_car_filled_rounded),
  RideType('comfort', 'مريح', 'سيارة حديثة', 1.3, 4, Icons.workspace_premium_rounded),
  RideType('family', 'عائلي', 'حتى 6 ركاب', 1.6, 6, Icons.airport_shuttle_rounded),
];

RideType rideTypeById(String id) =>
    rideTypes.firstWhere((t) => t.id == id, orElse: () => rideTypes.first);

/// حاسبة الأجرة بالدينار العراقي. عدّل الأرقام حسب مدينتك.
class FareCalculator {
  final int base; // فتح العداد
  final int perKm; // سعر الكيلومتر
  final int minimum; // أقل أجرة
  final int step; // التقريب
  const FareCalculator({
    this.base = 1000,
    this.perKm = 500,
    this.minimum = 2500,
    this.step = 250,
  });

  int calc(double km, {double multiplier = 1.0}) {
    final raw = (base + perKm * km) * multiplier;
    final rounded = (raw / step).round() * step;
    final min = (minimum * multiplier / step).round() * step;
    return rounded < min ? min : rounded;
  }
}
