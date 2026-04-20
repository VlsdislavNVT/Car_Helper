// lib/models/service_record.dart

class ServiceRecord {
  final String id;
  final DateTime date;
  final int mileage;
  final String title;
  final String description;
  final double cost;
  final String? location;

  ServiceRecord({
    required this.id,
    required this.date,
    required this.mileage,
    required this.title,
    required this.description,
    required this.cost,
    this.location,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'mileage': mileage,
      'title': title,
      'description': description,
      'cost': cost,
      'location': location,
    };
  }

  factory ServiceRecord.fromJson(Map<String, dynamic> json) {
    return ServiceRecord(
      id: json['id'],
      date: DateTime.parse(json['date']),
      mileage: json['mileage'],
      title: json['title'],
      description: json['description'],
      cost: (json['cost'] as num).toDouble(),
      location: json['location'],
    );
  }
}