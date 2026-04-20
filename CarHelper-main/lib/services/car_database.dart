// lib/services/car_database.dart

import 'package:flutter/services.dart';
import 'dart:convert';

class CarDatabase {
  static final Map<String, Map<String, Map<int, List<CarSpec>>>> _data = {};
  static bool _isLoaded = false;

  static Future<void> loadDatabase() async {
    if (_isLoaded) return;
    
    try {
      final String jsonString = await rootBundle.loadString('assets/cars.json');
      final List<dynamic> jsonList = json.decode(jsonString);
      
      _data.clear();
      
      for (var item in jsonList) {
        if (item is! Map) continue;
        
        final identification = item['Identification'] as Map?;
        if (identification == null) continue;
        
        final make = identification['Make'] as String?;
        final modelYear = identification['Model Year'] as String?;
        final year = identification['Year'] as int?;
        final specId = identification['ID'] as String?;
        
        if (make == null || modelYear == null || year == null) continue;
        
        final model = _extractModel(modelYear, make);
        if (model.isEmpty) continue;
        
        final spec = CarSpec(
          id: specId ?? '$make $model $year',
          year: year,
          engine: _extractEngine(item),
          fuelType: item['Fuel Information']?['Fuel Type'] as String?,
          cityMpg: item['Fuel Information']?['City mpg'] as num?,
          highwayMpg: item['Fuel Information']?['Highway mpg'] as num?,
          horsepower: item['Engine Information']?['Engine Statistics']?['Horsepower'] as num?,
          torque: item['Engine Information']?['Engine Statistics']?['Torque'] as num?,
          transmission: item['Engine Information']?['Transmission'] as String?,
          driveline: item['Engine Information']?['Driveline'] as String?,
        );
        
        _data.putIfAbsent(make, () => {});
        _data[make]!.putIfAbsent(model, () => {});
        _data[make]![model]!.putIfAbsent(year, () => []);
        _data[make]![model]![year]!.add(spec);
      }
      
      _isLoaded = true;
      print('✅ Loaded ${_data.length} brands');
      
    } catch (e, stack) {
      print('❌ Error loading database: $e\n$stack');
      rethrow;
    }
  }

  static String _extractModel(String modelYear, String make) {
    String cleaned = modelYear.replaceFirst(RegExp(r'^\d+\s*'), '').trim();
    cleaned = cleaned.replaceFirst(RegExp('^$make\\s*', caseSensitive: false), '').trim();
    cleaned = cleaned.split(' ').first;
    return cleaned;
  }

  static String _extractEngine(Map item) {
    return item['Engine Information']?['Engine Type'] as String? ?? 'Unknown';
  }

  static List<String> getBrands() {
    final brands = _data.keys.toList();
    brands.sort();
    return brands;
  }
  
  static List<String> getModelsForBrand(String brand) {
    final models = _data[brand]?.keys.toList() ?? [];
    models.sort();
    return models;
  }
  
  static List<int> getYearsForModel(String brand, String model) {
    final years = _data[brand]?[model]?.keys.toList() ?? [];
    years.sort((a, b) => b.compareTo(a));
    return years;
  }
  
  static List<CarSpec> getSpecsForCar(String brand, String model, int year) {
    return _data[brand]?[model]?[year] ?? [];
  }
  
  static bool hasBrand(String brand) => _data.containsKey(brand);
}

class CarSpec {
  final String id;
  final int year;
  final String engine;
  final String? fuelType;
  final num? cityMpg;
  final num? highwayMpg;
  final num? horsepower;
  final num? torque;
  final String? transmission;
  final String? driveline;

  CarSpec({
    required this.id,
    required this.year,
    required this.engine,
    this.fuelType,
    this.cityMpg,
    this.highwayMpg,
    this.horsepower,
    this.torque,
    this.transmission,
    this.driveline,
  });

  double? get cityLitersPer100km => cityMpg != null ? 235.215 / cityMpg! : null;
  double? get highwayLitersPer100km => highwayMpg != null ? 235.215 / highwayMpg! : null;

  String get summary {
    final parts = [
      if (horsepower != null) '${horsepower!.toInt()} л.с.',
      if (transmission != null) transmission,
      if (driveline != null) driveline,
    ];
    return parts.join(' • ');
  }
}