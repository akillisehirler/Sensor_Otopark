// lib/parking_service.dart
import 'package:flutter/foundation.dart';
import 'package:sensor/main.dart';

class ParkingService {
  Future<List<Map<String, dynamic>>> fetchParkingSpots() async {
    try {
      final response = await supabase.rpc('get_park_yeri_durumlari');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      // Rethrow the error to be handled by the caller (the provider)
      debugPrint('Error fetching parking data: $e');
      rethrow;
    }
  }
}