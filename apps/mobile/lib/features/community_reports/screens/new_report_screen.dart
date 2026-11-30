import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/common_widgets.dart';

class NewReportScreen extends StatefulWidget {
  final String? initialStationId;

  const NewReportScreen({super.key, this.initialStationId});

  @override
  State<NewReportScreen> createState() => _NewReportScreenState();
}

class _NewReportScreenState extends State<NewReportScreen> {
  final _stationRepo = StationRepository();
  final _reportRepo = ReportRepository();
  final _descriptionController = TextEditingController();

  List<Station> _stations = [];
  Station? _selectedStation;
  String _selectedCategory = 'broken_lift';
  bool _isLoading = false;
  String? _errorMessage;

  final List<Map<String, dynamic>> _categories = [
    {'id': 'broken_lift', 'label': 'Broken Lift', 'icon': Icons.elevator},
    {'id': 'broken_escalator', 'label': 'Broken Escalator', 'icon': Icons.escalator},
    {'id': 'crowded_platform', 'label': 'Crowded Platform', 'icon': Icons.groups},
    {'id': 'heavy_queue', 'label': 'Heavy Queue at AFC / Tokens', 'icon': Icons.access_time},
    {'id': 'blocked_entrance', 'label': 'Blocked Entry Gate', 'icon': Icons.do_not_disturb_on},
    {'id': 'cleanliness', 'label': 'Cleanliness / Washroom Issue', 'icon': Icons.cleaning_services},
    {'id': 'facility_issue', 'label': 'Other Facility Issue', 'icon': Icons.report_problem},
  ];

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
          _stations = list;
          if (widget.initialStationId != null) {
            _selectedStation = list.firstWhere((s) => s.id == widget.initialStationId, orElse: () => list.first);
          } else if (list.isNotEmpty) {
            _selectedStation = list.first;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _submitReport() async {
    if (_selectedStation == null) {
      setState(() => _errorMessage = 'Please select a station');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _reportRepo.createReport(
        _selectedStation!.id,
        _selectedCategory,
        _descriptionController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted! Thank you for helping commuters.')),
      );
      context.pop();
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Report Station Issue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Station', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Station>(
                  isExpanded: true,
                  value: _selectedStation,
                  items: _stations.map((s) {
                    return DropdownMenuItem<Station>(
                      value: s,
                      child: Text(s.displayName, style: const TextStyle(fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedStation = val),
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text('Issue Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((c) {
                final isSelected = _selectedCategory == c['id'];
                return ChoiceChip(
                  selected: isSelected,
                  avatar: Icon(c['icon'] as IconData, size: 16, color: isSelected ? Colors.white : AppColors.navyPrimary),
                  label: Text(c['label'] as String, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : AppColors.navyPrimary)),
                  selectedColor: AppColors.navyPrimary,
                  backgroundColor: Colors.grey.shade100,
                  onSelected: (_) => setState(() => _selectedCategory = c['id'] as String),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            const Text('Details (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'e.g. Lift on Gate 2 platform level is not operational.',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),

            if (_errorMessage != null) ...[
              Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              const SizedBox(height: 12),
            ],

            PrimaryButton(
              text: 'Submit Commuter Report',
              isLoading: _isLoading,
              onPressed: _submitReport,
            ),
          ],
        ),
      ),
    );
  }
}
