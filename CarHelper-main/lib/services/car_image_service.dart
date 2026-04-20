// lib/services/car_image_service.dart

import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:convert';

class CarImageService {
  static const String _imageFolder = 'car_images';
  
  static Future<Directory> _getImageDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final imageDir = Directory('${directory.path}/$_imageFolder');
    if (!await imageDir.exists()) {
      await imageDir.create(recursive: true);
    }
    return imageDir;
  }
  
  static String _getFileName(String make, String model, {String? year, String? subModel}) {
    String cleanMake = make.toLowerCase().replaceAll(' ', '_');
    String cleanModel = model.toLowerCase().replaceAll(' ', '_');
    String fileName = '${cleanMake}_${cleanModel}';
    if (subModel != null && subModel.isNotEmpty) {
      fileName += '_${subModel.toLowerCase().replaceAll(' ', '_')}';
    }
    if (year != null) fileName += '_$year';
    return '$fileName.jpg';
  }
  
  static Future<File?> getLocalImage(
    String make,
    String model, {
    String? year,
    String? subModel,
  }) async {
    final directory = await _getImageDirectory();
    final fileName = _getFileName(make, model, year: year, subModel: subModel);
    final file = File('${directory.path}/$fileName');
    return await file.exists() ? file : null;
  }
  
  /// Поиск фото через Wikimedia Commons с учётом подмодели
  static Future<String?> searchWikimediaImage(
    String make,
    String model, {
    String? year,
    String? subModel,
  }) async {
    try {
      // Формируем несколько вариантов запроса
      final queries = <String>[];
      
      // Вариант 1: С подмоделью и годом (самый точный)
      if (subModel != null && subModel.isNotEmpty) {
        if (year != null) {
          queries.add('$make $model $subModel $year car');
        }
        queries.add('$make $model $subModel car exterior');
        queries.add('$make $model $subModel car');
      }
      
      // Вариант 2: С годом (без подмодели)
      if (year != null) {
        queries.add('$make $model $year car exterior');
      }
      
      // Вариант 3: Просто марка + модель
      queries.add('$make $model car exterior');
      queries.add('$make $model car');
      
      // Пробуем каждый запрос по очереди
      for (final query in queries) {
        final imageUrl = await _searchWikimediaQuery(query);
        if (imageUrl != null) {
          print('✅ Found image for query: "$query"');
          return imageUrl;
        }
        print('⚠️ No results for: "$query"');
      }
      
    } catch (e) {
      print('❌ Wikimedia search error: $e');
    }
    return null;
  }
  
  /// Поиск по конкретному запросу
  static Future<String?> _searchWikimediaQuery(String query) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url = Uri.parse(
        'https://commons.wikimedia.org/w/api.php'
        '?action=query'
        '&generator=search'
        '&gsrsearch=$encodedQuery'
        '&gsrnamespace=6'
        '&gsrlimit=5'      // Пробуем 5 результатов
        '&prop=imageinfo'
        '&iiprop=url|size'
        '&format=json'
        '&origin=*'
      );
      
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final pages = data['query']?['pages'];
        
        if (pages != null && pages.isNotEmpty) {
          // Ищем подходящее фото
          for (final page in pages.values) {
            final imageInfo = page['imageinfo']?[0];
            if (imageInfo != null) {
              final url = imageInfo['url'] as String?;
              final width = imageInfo['width'] as int?;
              
              // Пропускаем слишком маленькие (< 640px) и слишком большие (> 4096px)
              if (url != null) {
                final w = width ?? 0;
                if (w >= 640 && w <= 4096) {
                  return url;
                }
              }
            }
          }
          
          // Если все не подошли, берём первое
          final firstPage = pages.values.first;
          return firstPage['imageinfo']?[0]?['url'] as String?;
        }
      }
    } catch (e) {
      print('❌ Query search error: $e');
    }
    return null;
  }
  
  /// Извлекаем подмодель из specId или названия
  /// Примеры:
  /// - "2020 Volkswagen Golf GTI" → "GTI"
  /// - "2019 BMW 3 Series 330i" → "330i"
  /// - "2021 Audi A4 2.0 TFSI Quattro" → "2.0 TFSI Quattro"
  static String? extractSubModel({
    String? specId,
    String? engine,
  }) {
    if (specId == null && engine == null) return null;
    
    // Пробуем извлечь из specId
    if (specId != null) {
      // Удаляем год и марку, оставляем остальное
      String cleaned = specId
          .replaceFirst(RegExp(r'^\d+\s*'), '')  // Удаляем год в начале
          .trim();
      
      // Удаляем марку (первое слово)
      final parts = cleaned.split(RegExp(r'\s+'));
      if (parts.length > 1) {
        // Оставляем всё после марки и модели
        final subModelParts = parts.skip(2).toList(); // Пропускаем год и марку
        if (subModelParts.isNotEmpty) {
          String subModel = subModelParts.join(' ');
          
          // Очищаем от лишних слов
          subModel = subModel
              .replaceAll(RegExp(r'\bAT\b'), '')        // Убираем "AT"
              .replaceAll(RegExp(r'\bMT\b'), '')        // Убираем "MT"
              .replaceAll(RegExp(r'\bAutomatic\b'), '') // Убираем "Automatic"
              .replaceAll(RegExp(r'\bManual\b'), '')    // Убираем "Manual"
              .trim();
          
          if (subModel.isNotEmpty && subModel.length > 1) {
            return subModel;
          }
        }
      }
    }
    
    // Если не нашли в specId, пробуем из engine
    if (engine != null) {
      // Ищем популярные обозначения
      final patterns = [
        RegExp(r'\b(GTI|R|TSI|TFSI|TDI|FSI)\b'),
        RegExp(r'\b(xDrive|sDrive|Quattro|4MATIC)\b'),
        RegExp(r'\b(M3|M4|M5|AMG|RS|S\d+)\b'),
        RegExp(r'\b(\d+\.\d+\s*[A-Z]+)\b'), // "2.0 T", "3.2 V6"
      ];
      
      for (final pattern in patterns) {
        final match = pattern.firstMatch(engine);
        if (match != null) {
          return match.group(0);
        }
      }
    }
    
    return null;
  }
  
  static Future<File?> downloadAndSaveImage(
    String imageUrl,
    String make,
    String model, {
    String? year,
    String? subModel,
  }) async {
    try {
      print('⬇️ Downloading from: $imageUrl');
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final directory = await _getImageDirectory();
        final fileName = _getFileName(make, model, year: year, subModel: subModel);
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);
        print('✅ Saved to: ${file.path}');
        return file;
      }
    } catch (e) {
      print('❌ Download error: $e');
    }
    return null;
  }
  
  static Future<File?> getCarImage(
    String make,
    String model, {
    String? year,
    String? subModel,
    String? specId,
    String? engine,
  }) async {
    // Если подмодель не передана, пробуем извлечь из specId или engine
    String? finalSubModel = subModel;
    if (finalSubModel == null || finalSubModel.isEmpty) {
      finalSubModel = extractSubModel(specId: specId, engine: engine);
    }
    
    print('🔍 Looking for image: $make $model ${year ?? ""} ${finalSubModel ?? ""}');
    
    // 1. Проверяем локальное хранилище
    final localFile = await getLocalImage(
      make,
      model,
      year: year,
      subModel: finalSubModel,
    );
    if (localFile != null) {
      print('✅ Found local image: ${localFile.path}');
      return localFile;
    }
    
    print('🌐 No local image, searching Wikimedia...');
    
    // 2. Ищем в Wikimedia с подмоделью
    final imageUrl = await searchWikimediaImage(
      make,
      model,
      year: year,
      subModel: finalSubModel,
    );
    
    if (imageUrl != null) {
      final savedFile = await downloadAndSaveImage(
        imageUrl,
        make,
        model,
        year: year,
        subModel: finalSubModel,
      );
      if (savedFile != null) {
        return savedFile;
      }
    }
    
    print('⚠️ No image found for $make $model');
    return null;
  }
}