// lib/services/storage_service.dart

import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/car.dart';
import '../models/service_record.dart';

class StorageService {
  static const String _keyGarage = 'garage_cars';
  static const String _keyActiveCarId = 'active_car_id';
  static const String _keyRecordsPrefix = 'service_records_';

  static Future<List<Car>> getGarage() async {
    final prefs = await SharedPreferences.getInstance();
    final carsJson = prefs.getStringList(_keyGarage) ?? [];
    return carsJson.map((json) => Car.fromJson(jsonDecode(json))).toList();
  }

  static Future<void> addCarToGarage(Car car) async {
    final prefs = await SharedPreferences.getInstance();
    final garage = await getGarage();
    garage.add(car);
    
    final carsJson = garage.map((c) => jsonEncode(c.toJson())).toList();
    await prefs.setStringList(_keyGarage, carsJson);
    await setActiveCarId(car.id);
  }

  static Future<void> removeCarFromGarage(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    final garage = await getGarage();
    garage.removeWhere((c) => c.id == carId);
    
    final carsJson = garage.map((c) => jsonEncode(c.toJson())).toList();
    await prefs.setStringList(_keyGarage, carsJson);
    await prefs.remove('$_keyRecordsPrefix$carId');
    
    if (garage.isNotEmpty) {
      await setActiveCarId(garage.first.id);
    } else {
      await prefs.remove(_keyActiveCarId);
    }
  }

  static Future<String?> getActiveCarId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveCarId);
  }

  static Future<void> setActiveCarId(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveCarId, carId);
  }

  static Future<Car?> getActiveCar() async {
    final activeId = await getActiveCarId();
    if (activeId == null) return null;
    
    final garage = await getGarage();
    try {
      return garage.firstWhere(
        (car) => car.id == activeId,
      );
    } catch (e) {
      return null;
    }
  }

  static Future<List<ServiceRecord>> getServiceRecords(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    final recordsJson = prefs.getStringList('$_keyRecordsPrefix$carId') ?? [];
    return recordsJson
        .map((json) => ServiceRecord.fromJson(jsonDecode(json)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  static Future<void> addServiceRecord(String carId, ServiceRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await getServiceRecords(carId);
    records.add(record);
    
    final recordsJson = records.map((r) => jsonEncode(r.toJson())).toList();
    await prefs.setStringList('$_keyRecordsPrefix$carId', recordsJson);
  }

  static Future<void> deleteServiceRecord(String carId, String recordId) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await getServiceRecords(carId);
    records.removeWhere((r) => r.id == recordId);
    
    final recordsJson = records.map((r) => jsonEncode(r.toJson())).toList();
    await prefs.setStringList('$_keyRecordsPrefix$carId', recordsJson);
  }

  static Future<double> getTotalCost(String carId) async {
    final records = await getServiceRecords(carId);
    double total = 0.0;
    for (var record in records) {
      total += record.cost;
    }
    return total;
  }

  static Future<int> getGarageCount() async {
    final garage = await getGarage();
    return garage.length;
  }
}