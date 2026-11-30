import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class RouteResultsScreen extends StatefulWidget {
  final RouteResult result;
  final Station sourceStation;
  final Station destStation;

  const RouteResultsScreen({
    super.key,
    required this.result,
    required this.sourceStation,
    required this.destStation,
  });

  @override
  State<RouteResultsScreen> createState() => _RouteResultsScreenState();
}

class _RouteResultsScreenState extends State<RouteResultsScreen> {
  final _journeyRepo = JourneyRepository();
  bool _isSaving = false;
  bool _isSaved = false;

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    try {
      final label = '${widget.sourceStation.displayName} to ${widget.destStation.displayName}';
      await _journeyRepo.saveJourney(widget.sourceStation.id, widget.destStation.id, label);
      if (mounted) {
        setState(() {
          _isSaved = true;
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Journey saved to your profile!')),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Planned Journey', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          IconButton(
            icon: Icon(_isSaved ? Icons.bookmark : Icons.bookmark_border),
            tooltip: 'Save Route',
            onPressed: _isSaving || _isSaved ? null : _handleSave,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Journey Overview Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Estimated Time', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            '${r.totalMinutes.toInt()} mins',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppColors.navyPrimary),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text('Interchanges', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            '${r.totalTransfers}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.navyPrimary),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text('Stops', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            '${r.totalStops}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.navyPrimary),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Est. Fare', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(
                            'â‚¹${r.fareINR > 0 ? r.fareINR : '--'}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.tealAccent),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Data freshness: Static operational schedule & transfer model. Times are estimated.',
                          style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                        ),
                      ),
                      VerificationBadge(status: 'estimated'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text('Step-by-Step Directions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 14),

            // Steps Timeline
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: r.steps.length,
              itemBuilder: (context, index) {
                final step = r.steps[index];
                return _buildTimelineStep(step, index == r.steps.length - 1);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineStep(RouteStep step, bool isLast) {
    IconData icon;
    Color iconColor;

    if (step.type == 'board') {
      icon = Icons.trip_origin;
      iconColor = AppColors.tealAccent;
    } else if (step.type == 'transfer') {
      icon = Icons.swap_horiz;
      iconColor = AppColors.warning;
    } else if (step.type == 'exit') {
      icon = Icons.location_on;
      iconColor = AppColors.error;
    } else {
      icon = Icons.train;
      iconColor = AppColors.navySecondary;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: Colors.grey.shade300,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        step.type == 'transfer' ? 'Transfer Station' : step.fromStationName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(width: 8),
                      if (step.lineName != null && step.lineColor != null)
                        MetroLineBadge(lineName: step.lineName!, colorHex: step.lineColor!),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (step.type == 'board' || step.type == 'ride') ...[
                    Text(
                      'Ride ${step.stopsCount} stops towards ${step.toStationName} (~${step.durationMinutes.toInt()} mins)',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ] else if (step.type == 'transfer') ...[
                    Text(
                      'Change to ${step.lineName ?? "next line"} (~${step.durationMinutes.toInt()} min walk/transfer)',
                      style: const TextStyle(color: AppColors.warning, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ] else if (step.type == 'exit') ...[
                    Text(
                      'Arrived at ${step.toStationName}. Follow exit signs to destination.',
                      style: const TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
