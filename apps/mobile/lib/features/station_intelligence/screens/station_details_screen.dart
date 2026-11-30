import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/network/realtime_client.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class StationDetailsScreen extends StatefulWidget {
  final String stationId;

  const StationDetailsScreen({super.key, required this.stationId});

  @override
  State<StationDetailsScreen> createState() => _StationDetailsScreenState();
}

class _StationDetailsScreenState extends State<StationDetailsScreen> with SingleTickerProviderStateMixin {
  final _stationRepo = StationRepository();
  final _crowdRepo = CrowdRepository();
  final _reportRepo = ReportRepository();

  late TabController _tabController;

  Station? _station;
  List<StationExit> _exits = [];
  List<StationFacility> _facilities = [];
  CrowdAggregate? _crowd;
  List<CommunityReport> _reports = [];

  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadStationData();
    _initRealtime();
  }

  void _initRealtime() {
    final client = RealtimeClient.instance;
    client.connect(stationId: widget.stationId);
    _realtimeSub = client.events.listen((event) {
      if (!mounted) return;
      if (event.stationId != null && event.stationId != widget.stationId) return;

      if (event.eventType.startsWith('report')) {
        _reportRepo.listReports(stationId: widget.stationId).then((updated) {
          if (mounted) setState(() => _reports = updated);
        }).catchError((_) {});
      } else if (event.eventType.startsWith('crowd')) {
        _crowdRepo.getStationCrowd(widget.stationId).then((updated) {
          if (mounted) setState(() => _crowd = updated);
        }).catchError((_) {});
      }
    });
  }

  Future<void> _loadStationData() async {
    setState(() => _isLoading = true);
    try {
      final st = await _stationRepo.getStation(widget.stationId);
      final exits = await _stationRepo.getExits(widget.stationId);
      final facilities = await _stationRepo.getFacilities(widget.stationId);
      final crowd = await _crowdRepo.getStationCrowd(widget.stationId).catchError((_) => CrowdAggregate(
            stationId: widget.stationId,
            status: 'insufficient_data',
            mostCommonLevel: 'insufficient_information',
            count: 0,
          ));
      final reports = await _reportRepo.listReports(stationId: widget.stationId).catchError((_) => <CommunityReport>[]);

      if (mounted) {
        setState(() {
          _station = st;
          _exits = exits;
          _facilities = facilities;
          _crowd = crowd;
          _reports = reports;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    RealtimeClient.instance.disconnect();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Loading Station...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _station == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Station Details')),
        body: ErrorStateView(
          message: _errorMessage ?? 'Station not found',
          onRetry: _loadStationData,
        ),
      );
    }

    final st = _station!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(st.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.navyPrimary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.tealAccent,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Exits'),
            Tab(text: 'Facilities'),
            Tab(text: 'Reports'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(st),
          _buildExitsTab(),
          _buildFacilitiesTab(),
          _buildReportsTab(),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/crowd/${st.id}'),
                icon: const Icon(Icons.people_outline, size: 18),
                label: const Text('CrowdSense'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => context.push('/journey?from=${st.id}'),
                icon: const Icon(Icons.navigation, size: 18),
                label: const Text('Navigate Here'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(Station st) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(st.officialName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    VerificationBadge(status: st.verificationStatus),
                  ],
                ),
                const SizedBox(height: 10),
                if (st.description.isNotEmpty)
                  Text(st.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4)),
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text('Coordinates: ${st.latitude.toStringAsFixed(4)}, ${st.longitude.toStringAsFixed(4)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Connected Lines
          if (st.lines.isNotEmpty) ...[
            const Text('Connected Metro Lines', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: st.lines.map((l) => MetroLineBadge(lineName: l.lineName, colorHex: l.officialColor)).toList(),
            ),
            const SizedBox(height: 20),
          ],

          // Crowd Level Summary
          const Text('Current Crowd Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.groups, color: AppColors.tealAccent, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _crowd?.status == 'insufficient_data'
                            ? 'Not enough recent commuter reports'
                            : 'Crowd Level: ${_crowd?.mostCommonLevel.toUpperCase()}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_crowd?.count ?? 0} reports in the last 2 hours',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                VerificationBadge(status: 'community'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExitsTab() {
    if (_exits.isEmpty) {
      return const EmptyStateView(
        icon: Icons.meeting_room_outlined,
        title: 'No Exits Cataloged',
        description: 'Exit information for this station is currently being verified.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _exits.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final ex = _exits[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.navyPrimary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(ex.exitIdentifier, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navyPrimary)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ex.nearbyLandmark, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    if (ex.walkingNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(ex.walkingNotes, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          ex.accessibilityStatus == 'accessible' ? Icons.accessible : Icons.not_accessible,
                          size: 14,
                          color: ex.accessibilityStatus == 'accessible' ? AppColors.success : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(ex.accessibilityStatus.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        VerificationBadge(status: ex.verificationStatus),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFacilitiesTab() {
    if (_facilities.isEmpty) {
      return const EmptyStateView(
        icon: Icons.elevator_outlined,
        title: 'No Facilities Cataloged',
        description: 'Facility operating statuses are currently under survey.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _facilities.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final f = _facilities[index];
        IconData iconData = Icons.help_outline;
        if (f.facilityType == 'lift') iconData = Icons.elevator;
        if (f.facilityType == 'escalator') iconData = Icons.escalator;
        if (f.facilityType == 'toilet') iconData = Icons.wc;
        if (f.facilityType == 'atm') iconData = Icons.atm;
        if (f.facilityType == 'parking') iconData = Icons.local_parking;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Icon(iconData, color: AppColors.navyPrimary, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.facilityType.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    if (f.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(f.description, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
              VerificationBadge(status: f.verificationStatus),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: PrimaryButton(
            text: 'Report Station Issue',
            icon: Icons.report_problem_outlined,
            onPressed: () => context.push('/reports/new?station_id=${widget.stationId}'),
          ),
        ),
        Expanded(
          child: _reports.isEmpty
              ? const EmptyStateView(
                  icon: Icons.verified_user_outlined,
                  title: 'No Recent Issues',
                  description: 'All facilities and platforms are reported clear.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final r = _reports[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(r.category.replaceAll('_', ' ').toUpperCase(),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              VerificationBadge(status: r.status),
                            ],
                          ),
                          if (r.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(r.description, style: const TextStyle(fontSize: 13)),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${r.confirmationCount} commuters confirmed',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              TextButton(
                                onPressed: () async {
                                  await _reportRepo.confirmReport(r.id);
                                  _loadStationData();
                                },
                                child: const Text('Confirm', style: TextStyle(fontSize: 11, color: AppColors.tealAccent)),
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
    );
  }
}
