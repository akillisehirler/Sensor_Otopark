// lib/parking_drawer.dart

import 'package:flutter/material.dart';
import 'package:sensor/parking_enums.dart';

class ParkingDrawer extends StatelessWidget {
  final List<Map<String, dynamic>> spots;
  final ParkingFilter currentFilter;
  final Function(ParkingFilter) onFilterChanged;
  final Function(Map<String, dynamic>) onSpotSelected;

  const ParkingDrawer({
    super.key,
    required this.spots,
    required this.currentFilter,
    required this.onFilterChanged,
    required this.onSpotSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          const UserAccountsDrawerHeader(
            accountName: Text("Otopark Filtreleri"),
            accountEmail: Text("Duruma göre filtreleyin"),
            currentAccountPicture: CircleAvatar(
              child: Icon(Icons.filter_list, size: 40),
            ),
          ),
          
          _buildFilterTile(context, 'Tümü', ParkingFilter.all),
          _buildFilterTile(context, 'Boş Olanlar', ParkingFilter.empty),
          _buildFilterTile(context, 'Dolu Olanlar', ParkingFilter.occupied),
          const Divider(),
          
          Expanded(
            child: spots.isEmpty
                ? const Center(child: Text("Yükleniyor veya park yeri yok."))
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: spots.length,
                    itemBuilder: (context, index) {
                      final spot = spots[index];
                      final durum = spot['otopark_durumu'] ?? 'Bilinmiyor';
                      final bool doluMu = durum == 'Dolu';
                      return ListTile(
                        leading: Icon(Icons.local_parking, color: doluMu ? Colors.red.shade700 : Colors.green.shade700),
                        title: Text(spot['spot_id']),
                        subtitle: Text(durum),
                        onTap: () => onSpotSelected(spot),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTile(BuildContext context, String title, ParkingFilter filter) {
    return RadioListTile<ParkingFilter>(
      title: Text(title),
      value: filter,
      groupValue: currentFilter,
      onChanged: (value) {
        if (value != null) {
          onFilterChanged(value);
        }
      },
    );
  }
}