// lib/parking_provider.dart
import 'package:flutter/foundation.dart';
import 'package:sensor/parking_enums.dart';
import 'package:sensor/parking_service.dart';

class ParkingProvider with ChangeNotifier {
  final ParkingService _parkingService = ParkingService();

  List<Map<String, dynamic>> _allParkingSpots = [];
  List<Map<String, dynamic>> _filteredParkingSpots = [];
  ParkingFilter _currentFilter = ParkingFilter.all;
  bool _isLoading = true;
  String? _errorMessage;

  List<Map<String, dynamic>> get allParkingSpots => _allParkingSpots;
  List<Map<String, dynamic>> get filteredParkingSpots => _filteredParkingSpots;
  ParkingFilter get currentFilter => _currentFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  ParkingProvider() {
    fetchParkingData();
  }

  Future<void> fetchParkingData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allParkingSpots = await _parkingService.fetchParkingSpots();
      _applyFilter(); // Applies the current filter to the new data
    } catch (e) {
      _errorMessage = 'Veri çekilirken hata oluştu: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void applyFilter(ParkingFilter newFilter) {
    _currentFilter = newFilter;
    _applyFilter();
  }

  void _applyFilter() {
    _filteredParkingSpots = switch (_currentFilter) {
      ParkingFilter.occupied => _allParkingSpots.where((s) => s['otopark_durumu'] == 'Dolu').toList(),
      ParkingFilter.empty => _allParkingSpots.where((s) => s['otopark_durumu'] == 'Boş').toList(),
      ParkingFilter.all => List.from(_allParkingSpots),
    };
    notifyListeners();
  }
}