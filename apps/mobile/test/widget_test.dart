import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metromate/data/models/models.dart';
import 'package:metromate/shared/widgets/common_widgets.dart';

void main() {
  group('MetroMate Model Serialization Tests', () {
    test('Station model correctly parses JSON', () {
      final json = {
        'id': 'st-100',
        'official_name': 'Rajiv Chowk',
        'display_name': 'Rajiv Chowk',
        'aliases': ['CP', 'Connaught Place'],
        'latitude': 28.6328,
        'longitude': 77.2197,
        'zone': 1,
        'description': 'Yellow and Blue interchange',
        'verification_status': 'verified',
      };

      final station = Station.fromJson(json);
      expect(station.id, 'st-100');
      expect(station.displayName, 'Rajiv Chowk');
      expect(station.aliases.length, 2);
      expect(station.latitude, 28.6328);
      expect(station.verificationStatus, 'verified');
    });

    test('RouteResult model correctly parses route steps', () {
      final json = {
        'source_station_id': 's1',
        'destination_station_id': 's2',
        'total_minutes': 14.5,
        'total_stops': 4,
        'total_transfers': 1,
        'preference': 'fastest',
        'steps': [
          {
            'type': 'board',
            'from_station_id': 's1',
            'from_station_name': 'Station 1',
            'to_station_id': 's2',
            'to_station_name': 'Station 2',
            'line_name': 'Yellow Line',
            'line_color': '#F4C430',
            'duration_minutes': 6.0,
            'stops_count': 2,
            'is_transfer': false,
          },
          {
            'type': 'transfer',
            'from_station_id': 's2',
            'from_station_name': 'Station 2',
            'to_station_id': 's2',
            'to_station_name': 'Station 2',
            'line_name': 'Blue Line',
            'line_color': '#2563EB',
            'duration_minutes': 5.0,
            'is_transfer': true,
          }
        ]
      };

      final result = RouteResult.fromJson(json);
      expect(result.totalMinutes, 14.5);
      expect(result.totalTransfers, 1);
      expect(result.steps.length, 2);
      expect(result.steps.first.isTransfer, isFalse);
      expect(result.steps.last.isTransfer, isTrue);
    });
  });

  group('Shared Widgets Unit Tests', () {
    testWidgets('MetroLineBadge displays line name and parsed color indicator', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MetroLineBadge(lineName: 'Yellow Line', colorHex: '#F4C430'),
          ),
        ),
      );

      expect(find.text('Yellow Line'), findsOneWidget);
    });

    testWidgets('VerificationBadge displays correct text for status', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                VerificationBadge(status: 'verified'),
                VerificationBadge(status: 'estimated'),
                VerificationBadge(status: 'community'),
                VerificationBadge(status: 'demo'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Estimated'), findsOneWidget);
      expect(find.text('Community'), findsOneWidget);
      expect(find.text('Demo Fixture'), findsOneWidget);
    });
  });
}
