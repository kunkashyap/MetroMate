import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class StationExplorerScreen extends StatefulWidget {
  const StationExplorerScreen({super.key});

  @override
  State<StationExplorerScreen> createState() => _StationExplorerScreenState();
}

class _StationExplorerScreenState extends State<StationExplorerScreen> {
  final _stationRepo = StationRepository();
  final MapController _mapController = MapController();

  List<Station> _stations = [];
  bool _isLoading = true;

  // Center of Delhi / Rajiv Chowk
  static const LatLng _delhiCenter = LatLng(28.6328, 77.2197);

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      final list = await _stationRepo.listStations(limit: 50);
      if (mounted) {
        setState(() {
          _stations = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showStationSheet(Station st) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(st.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  VerificationBadge(status: st.verificationStatus),
                ],
              ),
              const SizedBox(height: 6),
              Text(st.officialName, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 12),
              if (st.description.isNotEmpty)
                Text(st.description, style: const TextStyle(fontSize: 13, height: 1.4), maxLines: 2),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push('/journey?to=${st.id}');
                      },
                      child: const Text('Directions'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push('/station/${st.id}');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('View Station'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delhi Metro Map', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: _delhiCenter,
              initialZoom: 12.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.metromate.delhi',
              ),
              MarkerLayer(
                markers: _stations.map((st) {
                  return Marker(
                    point: LatLng(st.latitude, st.longitude),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: () => _showStationSheet(st),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.navyPrimary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.subway, color: AppColors.tealAccent, size: 22),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          if (_isLoading)
            const Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Text('Loading station locations...', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          // OpenStreetMap Attribution
          Positioned(
            bottom: 4,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              color: Colors.white.withValues(alpha: 0.85),
              child: const Text(
                'Â© OpenStreetMap contributors',
                style: TextStyle(fontSize: 9, color: Colors.black87),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
