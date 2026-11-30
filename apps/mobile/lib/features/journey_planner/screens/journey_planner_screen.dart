import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class JourneyPlannerScreen extends StatefulWidget {
  final String? initialFromId;
  final String? initialToId;

  const JourneyPlannerScreen({
    super.key,
    this.initialFromId,
    this.initialToId,
  });

  @override
  State<JourneyPlannerScreen> createState() => _JourneyPlannerScreenState();
}

class _JourneyPlannerScreenState extends State<JourneyPlannerScreen> {
  final _stationRepo = StationRepository();
  final _journeyRepo = JourneyRepository();

  Station? _sourceStation;
  Station? _destStation;
  String _selectedPreference = 'fastest';
  bool _isLoading = false;
  String? _errorMessage;

  List<Station> _allStations = [];

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      final list = await _stationRepo.listStations(limit: 100);
      if (mounted) {
        setState(() {
          _allStations = list;
          if (widget.initialFromId != null) {
            _sourceStation = list.firstWhere((s) => s.id == widget.initialFromId, orElse: () => list.first);
          }
          if (widget.initialToId != null) {
            _destStation = list.firstWhere((s) => s.id == widget.initialToId, orElse: () => list.last);
          }
        });
      }
    } catch (_) {}
  }

  void _showStationPicker(bool isSource) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        String filter = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _allStations.where((s) {
              final term = filter.toLowerCase();
              return s.displayName.toLowerCase().contains(term) ||
                  s.officialName.toLowerCase().contains(term);
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isSource ? 'Select Origin Station' : 'Select Destination Station',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search station name...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onChanged: (val) {
                          setModalState(() => filter = val);
                        },
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final st = filtered[i];
                            return ListTile(
                              leading: const Icon(Icons.subway, color: AppColors.tealAccent, size: 20),
                              title: Text(st.displayName, style: const TextStyle(fontSize: 14)),
                              subtitle: Text('Zone ${st.zone}', style: const TextStyle(fontSize: 12)),
                              onTap: () {
                                setState(() {
                                  if (isSource) {
                                    _sourceStation = st;
                                  } else {
                                    _destStation = st;
                                  }
                                });
                                Navigator.pop(ctx);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _swapStations() {
    setState(() {
      final temp = _sourceStation;
      _sourceStation = _destStation;
      _destStation = temp;
    });
  }

  Future<void> _handlePlan() async {
    if (_sourceStation == null || _destStation == null) {
      setState(() => _errorMessage = 'Please select both origin and destination stations');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _journeyRepo.planJourney(
        _sourceStation!.id,
        _destStation!.id,
        preference: _selectedPreference,
      );

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RouteResultsScreen(
            result: result,
            sourceStation: _sourceStation!,
            destStation: _destStation!,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Journey Planner', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Station Selector Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildStationRow(
                    label: 'From',
                    icon: Icons.trip_origin,
                    iconColor: AppColors.tealAccent,
                    station: _sourceStation,
                    onTap: () => _showStationPicker(true),
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 24),
                      Container(height: 20, width: 2, color: Colors.grey.shade300),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.swap_vert, color: AppColors.navyPrimary),
                        tooltip: 'Swap stations',
                        onPressed: _swapStations,
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                  _buildStationRow(
                    label: 'To',
                    icon: Icons.location_on,
                    iconColor: AppColors.error,
                    station: _destStation,
                    onTap: () => _showStationPicker(false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Route Preferences
            const Text('Routing Preference', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildPreferenceChip('fastest', 'Fastest', Icons.speed),
                const SizedBox(width: 8),
                _buildPreferenceChip('fewest_interchanges', 'Fewer Changes', Icons.sync_alt),
                const SizedBox(width: 8),
                _buildPreferenceChip('accessible', 'Accessible', Icons.accessible),
              ],
            ),
            const SizedBox(height: 24),

            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            PrimaryButton(
              text: 'Find Optimal Route',
              icon: Icons.alt_route,
              isLoading: _isLoading,
              onPressed: _handlePlan,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStationRow({
    required String label,
    required IconData icon,
    required Color iconColor,
    required Station? station,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(
                    station?.displayName ?? 'Tap to select station',
                    style: TextStyle(
                      fontWeight: station != null ? FontWeight.bold : FontWeight.normal,
                      color: station != null ? AppColors.textPrimary : Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferenceChip(String mode, String label, IconData icon) {
    final isSelected = _selectedPreference == mode;
    return Expanded(
      child: ChoiceChip(
        selected: isSelected,
        label: Column(
          children: [
            Icon(icon, size: 18, color: isSelected ? Colors.white : AppColors.navyPrimary),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: isSelected ? Colors.white : AppColors.navyPrimary)),
          ],
        ),
        selectedColor: AppColors.navyPrimary,
        backgroundColor: Colors.white,
        onSelected: (_) => setState(() => _selectedPreference = mode),
      ),
    );
  }
}
