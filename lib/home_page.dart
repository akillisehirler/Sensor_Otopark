// lib/home_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensor/parking_drawer.dart';
import 'package:sensor/parking_provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final MapController _mapController = MapController();
  bool _isRouteLoading = false;
  List<LatLng> _routePoints = [];

  // Use environment variables for the OpenRouteService API key
  final String _apiKey = const String.fromEnvironment('FLUTTER_WEB_ORS_API_KEY');

  @override
  void initState() {
    super.initState();
    // Data is now fetched by ParkingProvider when it's created.
    // We can show an error if one occurred during the initial fetch.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ParkingProvider>(context, listen: false);
      if (provider.errorMessage != null) {
        _showErrorSnackbar(provider.errorMessage!);
      }
    });
  }

  void _showDetails(Map<String, dynamic> parkYeri) {
    final locationData = parkYeri['location'];
    if (locationData == null) return;
    final String spotId = parkYeri['spot_id'];
    final String durum = parkYeri['otopark_durumu'] ?? 'Bilinmiyor';
    final int batarya = parkYeri['batarya_yuzdesi'] ?? -1;
    final bool doluMu = durum == 'Dolu';

    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewPadding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(spotId, style: Theme.of(context).textTheme.headlineSmall),
            const Divider(),
            Text('Durum: $durum', style: TextStyle(color: doluMu ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
            if (batarya >= 0) Text('Batarya: %$batarya'),
            const SizedBox(height: 20),
            if (!doluMu)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _drawRoute(LatLng(locationData['lat'], locationData['lon']));
                },
                icon: const Icon(Icons.directions),
                label: const Text('Buraya Rota Çiz'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _drawRoute(LatLng destination) async {
    if (!mounted) return;

    if (_apiKey.isEmpty) {
      _showErrorSnackbar('OpenRouteService API anahtarı ayarlanmamış.');
      return;
    }

    setState(() { _isRouteLoading = true; _routePoints.clear(); });
    try {
      final position = await _getCurrentLocation();
      if (!mounted) return;

      final start = LatLng(position.latitude, position.longitude);
      final response = await http.post(
        Uri.parse('https://api.openrouteservice.org/v2/directions/driving-car/geojson'),
        headers: {'Content-Type': 'application/json', 'Authorization': _apiKey},
        body: jsonEncode({'coordinates': [[start.longitude, start.latitude], [destination.longitude, destination.latitude]]}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data['features'] as List?;
        if (features != null && features.isNotEmpty) {
          final geometry = features[0]['geometry'] as Map<String, dynamic>?;
          final coords = geometry?['coordinates'] as List?;
          if (coords != null && coords.isNotEmpty) {
            final points = coords.map((coord) => LatLng((coord[1] as num).toDouble(), (coord[0] as num).toDouble())).toList();
            setState(() => _routePoints = points);
            _mapController.fitCamera(CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.all(50.0)));
          } else {
             _showErrorSnackbar("Rota verisi formatı bozuk (koordinatlar bulunamadı).");
          }
        } else {
          _showErrorSnackbar("Bu konuma geçerli bir rota bulunamadı.");
        }
      } else {
        _showErrorSnackbar('Rota bilgisi alınamadı: ${response.body}');
      }
    } catch (e) {
      if (mounted) _showErrorSnackbar('Rota çizilirken hata oluştu: $e');
    } finally {
      if (mounted) setState(() => _isRouteLoading = false);
    }
  }

  Future<void> _centerOnUser() async {
    try {
      final position = await _getCurrentLocation();
      if (mounted) { _mapController.move(LatLng(position.latitude, position.longitude), 16.0); }
    } catch (e) {
      if (mounted) _showErrorSnackbar(e.toString());
    }
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Konum servisleri kapalı.');
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return Future.error('Konum izinleri reddedildi.');
    }
    if (permission == LocationPermission.deniedForever) return Future.error('Konum izinleri kalıcı olarak reddedildi.');
    return await Geolocator.getCurrentPosition();
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  Widget _buildMarkerIcon(String durum, String spotId) {
    final Color statusColor = durum == 'Dolu' ? Colors.red.shade700 : Colors.green.shade700;
    return Container(
      decoration: BoxDecoration(
        color: statusColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.0),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4.0, offset: Offset(0, 2))],
      ),
      child: Center(child: Text(spotId.replaceAll('P', ''), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold))),
    );
  }

  void _fitBoundsToAllMarkers() {
    final filteredParkingSpots = Provider.of<ParkingProvider>(context, listen: false).filteredParkingSpots;
    final points = filteredParkingSpots
        .where((spot) => spot['location'] != null)
        .map((spot) => LatLng(spot['location']['lat'], spot['location']['lon']))
        .toList();

    if (points.isNotEmpty) {
      final bounds = LatLngBounds.fromPoints(points);
      _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50.0)));
    } else {
      _showErrorSnackbar('Odaklanacak park yeri bulunamadı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ParkingProvider>(
      builder: (context, parkingProvider, child) {
        List<Marker> markers = parkingProvider.filteredParkingSpots
            .where((spot) => spot['location'] != null)
            .map((parkYeri) {
          final locationData = parkYeri['location']!;
          final String durum = parkYeri['otopark_durumu'] ?? 'Bilinmiyor';
          return Marker(
            point: LatLng(locationData['lat'], locationData['lon']),
            width: 50,
            height: 50,
            child: GestureDetector(onTap: () => _showDetails(parkYeri), child: _buildMarkerIcon(durum, parkYeri['spot_id'])),
          );
        }).toList();

        return Scaffold(
          appBar: AppBar(title: const Text('Otopark Haritası')),
          drawer: ParkingDrawer(
            spots: parkingProvider.allParkingSpots,
            currentFilter: parkingProvider.currentFilter,
            onFilterChanged: (filter) {
              Navigator.pop(context);
              parkingProvider.applyFilter(filter);
            },
            onSpotSelected: (spot) {
              final location = spot['location'];
              if (location != null) {
                _mapController.move(LatLng(location['lat'], location['lon']), 17.0);
              }
              Navigator.pop(context);
            },
          ),
          body: Stack(
            children: [
              parkingProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : FlutterMap(
                  mapController: _mapController,
                  options: const MapOptions(
                    initialCenter: LatLng(39.9128007232895, 32.75213083449466),
                    initialZoom: 17.0,
                    interactionOptions: InteractionOptions(
                      flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.sensor',
                    ),
                    PolylineLayer(polylines: [
                      if (_routePoints.isNotEmpty)
                        Polyline(points: _routePoints, strokeWidth: 5.0, color: Colors.blue),
                    ]),
                    MarkerLayer(markers: markers),
                  ],
              ),
              if (_isRouteLoading)
                const Center(child: CircularProgressIndicator()),
              Positioned(
                right: 16,
                top: 16,
                child: Column(
                  children: [
                    FloatingActionButton.small(
                      heroTag: "reset_rotation_button",
                      tooltip: 'Kuzeye Hizala',
                      onPressed: () { _mapController.rotate(0); },
                      child: const Icon(Icons.navigation_outlined),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: "fit_bounds_button",
                      tooltip: 'Tüm Park Yerlerini Göster',
                      onPressed: _fitBoundsToAllMarkers,
                      child: const Icon(Icons.zoom_out_map),
                    ),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            heroTag: "my_location_button",
            onPressed: _centerOnUser,
            child: const Icon(Icons.my_location),
          ),
        );
      },
    );
  }
}