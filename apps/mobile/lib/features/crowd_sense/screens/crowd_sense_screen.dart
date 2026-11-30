import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class CrowdSenseScreen extends StatefulWidget {
  final String stationId;

  const CrowdSenseScreen({super.key, required this.stationId});

  @override
  State<CrowdSenseScreen> createState() => _CrowdSenseScreenState();
}

class _CrowdSenseScreenState extends State<CrowdSenseScreen> {
  final _crowdRepo = CrowdRepository();
  final _stationRepo = StationRepository();

  Station? _station;
  CrowdAggregate? _crowd;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCrowdData();
  }

  Future<void> _loadCrowdData() async {
    setState(() => _isLoading = true);
    try {
      final st = await _stationRepo.getStation(widget.stationId);
      final crowd = await _crowdRepo.getStationCrowd(widget.stationId);
      if (mounted) {
        setState(() {
          _station = st;
          _crowd = crowd;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showReportSheet() {
    String selectedLevel = 'moderate';
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Report Crowd Level', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text(
                    'How busy is ${_station?.displayName ?? "this station"} right now?',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildLevelOption('low', 'Low', Colors.green, selectedLevel, (v) => setSheetState(() => selectedLevel = v)),
                      _buildLevelOption('moderate', 'Moderate', Colors.amber.shade700, selectedLevel, (v) => setSheetState(() => selectedLevel = v)),
                      _buildLevelOption('high', 'High', Colors.orange, selectedLevel, (v) => setSheetState(() => selectedLevel = v)),
                      _buildLevelOption('very_high', 'Very High', Colors.red, selectedLevel, (v) => setSheetState(() => selectedLevel = v)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: 'Submit Commuter Update',
                    isLoading: isSubmitting,
                    onPressed: () async {
                      setSheetState(() => isSubmitting = true);
                      try {
                        await _crowdRepo.submitCrowd(widget.stationId, selectedLevel);
                        if (mounted) {
                          Navigator.pop(ctx);
                          _loadCrowdData();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(content: Text('Thank you! Your crowd report was recorded.')),
                          );
                        }
                      } catch (_) {
                        setSheetState(() => isSubmitting = false);
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLevelOption(String val, String label, Color color, String current, ValueChanged<String> onSelect) {
    final isSelected = val == current;
    return ChoiceChip(
      selected: isSelected,
      label: Text(label, style: TextStyle(color: isSelected ? Colors.white : color, fontWeight: FontWeight.bold)),
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.1),
      onSelected: (_) => onSelect(val),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInsufficient = _crowd?.status == 'insufficient_data';
    final level = _crowd?.mostCommonLevel ?? 'insufficient_data';

    Color gaugeColor = Colors.grey;
    String displayStatus = 'Not enough recent reports';

    if (!isInsufficient) {
      if (level == 'low') {
        gaugeColor = AppColors.success;
        displayStatus = 'Low Crowd';
      } else if (level == 'moderate') {
        gaugeColor = AppColors.warning;
        displayStatus = 'Moderate Crowd';
      } else if (level == 'high' || level == 'very_high') {
        gaugeColor = AppColors.error;
        displayStatus = level == 'very_high' ? 'Very High Crowd' : 'High Crowd';
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _station != null ? 'CrowdSense â€” ${_station!.displayName}' : 'CrowdSense',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: gaugeColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.groups, size: 40, color: gaugeColor),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          displayStatus,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: gaugeColor),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isInsufficient
                              ? 'At least 3 commuter reports in the last 2 hours are required to calculate crowd levels.'
                              : 'Aggregated from ${_crowd?.count ?? 0} independent commuter submissions.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                        ),
                        const Divider(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shield_outlined, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 6),
                            const Text(
                              'Community-Powered â€¢ No Train Sensor Claims',
                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  PrimaryButton(
                    text: 'Submit Live Crowd Status',
                    icon: Icons.add_circle_outline,
                    onPressed: _showReportSheet,
                  ),
                ],
              ),
            ),
    );
  }
}
