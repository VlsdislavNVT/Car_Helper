// lib/screens/my_car_section.dart

import 'package:flutter/material.dart';
import '../services/car_database.dart';
import '../services/storage_service.dart';
import '../widgets/car_card.dart';
import '../models/car.dart';

class MyCarSection extends StatefulWidget {
  const MyCarSection({super.key});

  @override
  State<MyCarSection> createState() => _MyCarSectionState();
}

class _MyCarSectionState extends State<MyCarSection> {
  List<Car> _garage = [];
  Car? _activeCar;
  
  String? _selectedBrand;
  String? _selectedModel;
  int? _selectedYear;
  CarSpec? _selectedSpec;
  
  List<String> _brands = [];
  List<String> _models = [];
  List<int> _years = [];
  List<CarSpec> _specs = [];

  bool _isAddingCar = false;

  @override
  void initState() {
    super.initState();
    _brands = CarDatabase.getBrands();
    _loadGarage();
  }

  Future<void> _loadGarage() async {
  final garage = await StorageService.getGarage();
  final activeCar = await StorageService.getActiveCar();
  
  CarSpec? activeCarSpec;
  if (activeCar != null && activeCar.specId != null) {
    final specs = CarDatabase.getSpecsForCar(
      activeCar.brand,
      activeCar.model,
      activeCar.year,
    );
    
    // Ищем по specId с try-catch
    try {
      activeCarSpec = specs.firstWhere(
        (s) => s.id == activeCar.specId,
      );
    } catch (e) {
      // Если не нашли по ID, берём первую доступную
      activeCarSpec = specs.isNotEmpty ? specs.first : null;
    }
  }
  
  if (mounted) {
    setState(() {
      _garage = garage;
      _activeCar = activeCar;
      _selectedSpec = activeCarSpec;
    });
  }
}

  void _onBrandChanged(String? brand) {
    setState(() {
      _selectedBrand = brand;
      _models = brand != null ? CarDatabase.getModelsForBrand(brand) : [];
      _selectedModel = null;
      _selectedYear = null;
      _selectedSpec = null;
    });
  }

  void _onModelChanged(String? model) {
    setState(() {
      _selectedModel = model;
      _years = (_selectedBrand != null && model != null)
          ? CarDatabase.getYearsForModel(_selectedBrand!, model)
          : [];
      _selectedYear = null;
      _selectedSpec = null;
    });
  }

  void _onYearChanged(int? year) {
    setState(() {
      _selectedYear = year;
      _specs = (_selectedBrand != null && _selectedModel != null && year != null)
          ? CarDatabase.getSpecsForCar(_selectedBrand!, _selectedModel!, year)
          : [];
      _selectedSpec = _specs.isNotEmpty ? _specs.first : null;
    });
  }

  Future<void> _addCarToGarage() async {
    if (_selectedBrand == null || _selectedModel == null || _selectedYear == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите марку, модель и год')),
      );
      return;
    }

    final newCar = Car(
      id: Car.generateId(),
      brand: _selectedBrand!,
      model: _selectedModel!,
      year: _selectedYear!,
      specId: _selectedSpec?.id,
    );

    await StorageService.addCarToGarage(newCar);
    
    if (mounted) {
      setState(() {
        _isAddingCar = false;
        _selectedBrand = null;
        _selectedModel = null;
        _selectedYear = null;
        _selectedSpec = null;
      });
      _loadGarage();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ ${newCar.fullName} добавлен в гараж')),
      );
    }
  }

  Future<void> _switchActiveCar(Car car) async {
    await StorageService.setActiveCarId(car.id);
    _loadGarage();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('🚗 Активный автомобиль: ${car.fullName}')),
    );
  }

  Future<void> _removeCar(Car car) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить автомобиль?'),
        content: Text('Вы уверены, что хотите удалить ${car.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await StorageService.removeCarFromGarage(car.id);
      _loadGarage();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🗑️ Автомобиль удалён')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '🅖 Мой гараж',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: Icon(_isAddingCar ? Icons.close : Icons.add),
                onPressed: () => setState(() => _isAddingCar = !_isAddingCar),
                tooltip: _isAddingCar ? 'Отмена' : 'Добавить авто',
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isAddingCar) ...[
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Добавить автомобиль', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Марка', border: OutlineInputBorder()),
                      value: _selectedBrand,
                      items: _brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                      onChanged: _onBrandChanged,
                    ),
                    const SizedBox(height: 12),
                    if (_selectedBrand != null)
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Модель', border: OutlineInputBorder()),
                        value: _selectedModel,
                        items: _models.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: _onModelChanged,
                      ),
                    const SizedBox(height: 12),
                    if (_selectedModel != null)
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(labelText: 'Год', border: OutlineInputBorder()),
                        value: _selectedYear,
                        items: _years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                        onChanged: _onYearChanged,
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addCarToGarage,
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить в гараж'),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          if (_garage.isEmpty && !_isAddingCar)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.directions_car, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('В гараже пока нет автомобилей', style: TextStyle(color: Colors.grey)),
                    SizedBox(height: 8),
                    Text('Нажмите + чтобы добавить', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
            )
          else
            ..._garage.map((car) {
              final isActive = car.id == _activeCar?.id;
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: isActive ? Colors.blue[50] : null,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isActive ? Colors.blue : Colors.grey,
                    child: Icon(Icons.directions_car, color: Colors.white),
                  ),
                  title: Text(car.fullName, style: TextStyle(fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
                  subtitle: Text(isActive ? '✅ Активный' : 'Нажмите чтобы выбрать'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'switch') _switchActiveCar(car);
                      if (value == 'delete') _removeCar(car);
                    },
                    itemBuilder: (context) => [
                      if (!isActive)
                        const PopupMenuItem(value: 'switch', child: Text(' Сделать активным')),
                      const PopupMenuItem(value: 'delete', child: Text(' Удалить', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                  onTap: () => _switchActiveCar(car),
                ),
              );
            }),

          if (_activeCar != null) ...[
            const Divider(height: 48),
            const Text('Активный автомобиль', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            CarCard(
              make: _activeCar!.brand,
              model: _activeCar!.model,
              year: _activeCar!.year.toString(),
              carSpec: _selectedSpec,
              isActive: true,
              showDetails: true,
            ),
          ],
        ],
      ),
    );
  }
}