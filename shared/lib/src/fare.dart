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

  int calc(double km) {
    final raw = base + perKm * km;
    final rounded = (raw / step).round() * step;
    return rounded < minimum ? minimum : rounded;
  }
}
