import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class ExitFinderScreen extends StatefulWidget {
  final String stationId;

  const ExitFinderScreen({super.key, required this.stationId});

  @override
  State<ExitFinderScreen> createState() => _ExitFinderScreenState();
}

class _ExitFinderScreenState extends State<ExitFinderScreen> {
  final _stationRepo = StationRepository();
  final _searchController = TextEditingController();

  Station? _station;
  List<StationExit> _allExits = [];
  List<StationExit> _filteredExits = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExits();
  }

  Future<void> _loadExits() async {
    try {
      final st = await _stationRepo.getStation(widget.stationId);
      final exits = await _stationRepo.getExits(widget.stationId);
      if (mounted) {
        setState(() {
          _station = st;
          _allExits = exits;
          _filteredExits = exits;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onFilter(String query) {
    final term = query.toLowerCase().trim();
    setState(() {
      if (term.isEmpty) {
        _filteredExits = _allExits;
      } else {
        _filteredExits = _allExits.where((e) {
          return e.nearbyLandmark.toLowerCase().contains(term) ||
              e.exitIdentifier.toLowerCase().contains(term) ||
              e.walkingNotes.toLowerCase().contains(term);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _station != null ? 'Exits â€” ${_station!.displayName}' : 'Exit Finder',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  SearchField(
                    controller: _searchController,
                    hintText: 'Enter landmark or place (e.g. Cyber Hub, Janpath)...',
                    onChanged: _onFilter,
                    onClear: () => _onFilter(''),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Select your target landmark to find the closest exit gate.',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _filteredExits.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.search_off,
                            title: 'No Matching Exits',
                            description: 'No known exit gates match this landmark.',
                          )
                        : ListView.separated(
                            itemCount: _filteredExits.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final ex = _filteredExits[index];
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.navyPrimary,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            ex.exitIdentifier,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        VerificationBadge(status: ex.verificationStatus),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      ex.nearbyLandmark,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    if (ex.walkingNotes.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        ex.walkingNotes,
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          ex.accessibilityStatus == 'accessible'
                                              ? Icons.accessible
                                              : Icons.not_accessible,
                                          size: 16,
                                          color: ex.accessibilityStatus == 'accessible'
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Accessibility: ${ex.accessibilityStatus.toUpperCase()}',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
