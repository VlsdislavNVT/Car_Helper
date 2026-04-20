// lib/models/car.dart

class Car {
  final String id;
  final String brand;
  final String model;
  final int year;
  final String? specId;
  final DateTime addedDate;

  Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    this.specId,
    DateTime? addedDate,
  }) : addedDate = addedDate ?? DateTime.now();

  String get storageKey => 'car_$id';
  String get fullName => '$brand $model ($year)';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'model': model,
      'year': year,
      'specId': specId,
      'addedDate': addedDate.toIso8601String(),
    };
  }

  factory Car.fromJson(Map<String, dynamic> json) {
    return Car(
      id: json['id'],
      brand: json['brand'],
      model: json['model'],
      year: json['year'],
      specId: json['specId'],
      addedDate: DateTime.parse(json['addedDate']),
    );
  }

  static String generateId() => DateTime.now().millisecondsSinceEpoch.toString();
}