// lib/spot_list_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sensor/parking_enums.dart';
import 'package:sensor/parking_provider.dart';


class SpotListPage extends StatefulWidget {
  const SpotListPage({super.key});
  @override
  State<SpotListPage> createState() => _SpotListPageState();
}

class _SpotListPageState extends State<SpotListPage> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ParkingProvider>(
      builder: (context, parkingProvider, child) {
        Widget body;

        if (parkingProvider.isLoading && parkingProvider.allParkingSpots.isEmpty) {
          // Initial loading state
          body = const Center(child: CircularProgressIndicator());
        } else if (parkingProvider.errorMessage != null && parkingProvider.allParkingSpots.isEmpty) {
          // Error on initial fetch
          body = Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(parkingProvider.errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => parkingProvider.fetchParkingData(),
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          );
        } else {
          // Data is available or we are refreshing. Show the list with a RefreshIndicator.
          body = RefreshIndicator(
            onRefresh: parkingProvider.fetchParkingData,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SegmentedButton<ParkingFilter>(
                    segments: const <ButtonSegment<ParkingFilter>>[
                      ButtonSegment<ParkingFilter>(value: ParkingFilter.all, label: Text('Tümü')),
                      ButtonSegment<ParkingFilter>(value: ParkingFilter.empty, label: Text('Boş')),
                      ButtonSegment<ParkingFilter>(value: ParkingFilter.occupied, label: Text('Dolu')),
                    ],
                    selected: {parkingProvider.currentFilter},
                    onSelectionChanged: (Set<ParkingFilter> newSelection) {
                      parkingProvider.applyFilter(newSelection.first);
                    },
                  ),
                ),
                Expanded(
                  child: parkingProvider.filteredParkingSpots.isEmpty
                      ? const Center(child: Text('Bu filtreyle eşleşen park yeri bulunamadı.'))
                      : ListView.builder(
                          itemCount: parkingProvider.filteredParkingSpots.length,
                          itemBuilder: (context, index) {
                            final spot = parkingProvider.filteredParkingSpots[index];
                            final durum = spot['otopark_durumu'] ?? 'Bilinmiyor';
                            final batarya = spot['batarya_yuzdesi'] ?? -1;
                            final bool doluMu = durum == 'Dolu';
                            return ListTile(
                              leading: Icon(Icons.local_parking, color: doluMu ? Colors.red : Colors.green),
                              title: Text(spot['spot_id']),
                              subtitle: Text('Batarya: ${batarya >= 0 ? '%$batarya' : 'Bilinmiyor'}'),
                              trailing: Text(durum, style: TextStyle(color: doluMu ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Park Yeri Listesi'),
            actions: [
              // Disable refresh button while loading to prevent multiple requests
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: parkingProvider.isLoading ? null : parkingProvider.fetchParkingData,
              )
            ],
          ),
          body: body,
        );
      },
    );
  }
}