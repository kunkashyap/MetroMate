// MetroMate Data Models

class User {
  final String id;
  final String name;
  final String email;
  final String role;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
  };
}

class MetroLine {
  final String id;
  final String lineName;
  final String lineCode;
  final String officialColor;
  final String status;

  MetroLine({
    required this.id,
    required this.lineName,
    required this.lineCode,
    required this.officialColor,
    required this.status,
  });

  factory MetroLine.fromJson(Map<String, dynamic> json) {
    return MetroLine(
      id: json['id'] as String? ?? '',
      lineName: json['line_name'] as String? ?? '',
      lineCode: json['line_code'] as String? ?? '',
      officialColor: json['official_color'] as String? ?? '#2563EB',
      status: json['status'] as String? ?? 'operational',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'line_name': lineName,
    'line_code': lineCode,
    'official_color': officialColor,
    'status': status,
  };
}

class Station {
  final String id;
  final String officialName;
  final String displayName;
  final List<String> aliases;
  final double latitude;
  final double longitude;
  final int zone;
  final String description;
  final String verificationStatus;
  final List<MetroLine> lines;

  Station({
    required this.id,
    required this.officialName,
    required this.displayName,
    required this.aliases,
    required this.latitude,
    required this.longitude,
    required this.zone,
    required this.description,
    required this.verificationStatus,
    this.lines = const [],
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    var rawLines = json['lines'] as List<dynamic>? ?? [];
    List<MetroLine> parsedLines = rawLines
        .map((l) => MetroLine.fromJson(l as Map<String, dynamic>))
        .toList();

    var rawAliases = json['aliases'] as List<dynamic>? ?? [];
    List<String> parsedAliases = rawAliases.map((a) => a.toString()).toList();

    return Station(
      id: json['id'] as String? ?? '',
      officialName: json['official_name'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      aliases: parsedAliases,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      zone: int.tryParse(json['zone']?.toString() ?? '') ?? 1,
      description: json['description'] as String? ?? '',
      verificationStatus: json['verification_status'] as String? ?? 'demo',
      lines: parsedLines,
    );
  }
}

class StationExit {
  final String id;
  final String stationId;
  final String exitIdentifier;
  final double? latitude;
  final double? longitude;
  final String nearbyLandmark;
  final String walkingNotes;
  final String accessibilityStatus;
  final String verificationStatus;

  StationExit({
    required this.id,
    required this.stationId,
    required this.exitIdentifier,
    this.latitude,
    this.longitude,
    required this.nearbyLandmark,
    required this.walkingNotes,
    required this.accessibilityStatus,
    required this.verificationStatus,
  });

  factory StationExit.fromJson(Map<String, dynamic> json) {
    return StationExit(
      id: json['id'] as String? ?? '',
      stationId: json['station_id'] as String? ?? '',
      exitIdentifier: json['exit_identifier'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      nearbyLandmark: json['nearby_landmark'] as String? ?? '',
      walkingNotes: json['walking_notes'] as String? ?? '',
      accessibilityStatus: json['accessibility_status'] as String? ?? 'unknown',
      verificationStatus: json['verification_status'] as String? ?? 'demo',
    );
  }
}

class StationFacility {
  final String id;
  final String stationId;
  final String facilityType;
  final double? latitude;
  final double? longitude;
  final String description;
  final String operatingStatus;
  final String verificationStatus;

  StationFacility({
    required this.id,
    required this.stationId,
    required this.facilityType,
    this.latitude,
    this.longitude,
    required this.description,
    required this.operatingStatus,
    required this.verificationStatus,
  });

  factory StationFacility.fromJson(Map<String, dynamic> json) {
    return StationFacility(
      id: json['id'] as String? ?? '',
      stationId: json['station_id'] as String? ?? '',
      facilityType: json['facility_type'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      description: json['description'] as String? ?? '',
      operatingStatus: json['operating_status'] as String? ?? 'unknown',
      verificationStatus: json['verification_status'] as String? ?? 'demo',
    );
  }
}

class RouteStep {
  final String type; // board, ride, transfer, exit
  final String fromStationId;
  final String fromStationName;
  final String toStationId;
  final String toStationName;
  final String? lineId;
  final String? lineName;
  final String? lineColor;
  final String? direction;
  final double durationMinutes;
  final int stopsCount;
  final bool isTransfer;

  RouteStep({
    required this.type,
    required this.fromStationId,
    required this.fromStationName,
    required this.toStationId,
    required this.toStationName,
    this.lineId,
    this.lineName,
    this.lineColor,
    this.direction,
    required this.durationMinutes,
    this.stopsCount = 0,
    required this.isTransfer,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    return RouteStep(
      type: json['type'] as String? ?? 'ride',
      fromStationId: json['from_station_id'] as String? ?? '',
      fromStationName: json['from_station_name'] as String? ?? '',
      toStationId: json['to_station_id'] as String? ?? '',
      toStationName: json['to_station_name'] as String? ?? '',
      lineId: json['line_id'] as String?,
      lineName: json['line_name'] as String?,
      lineColor: json['line_color'] as String?,
      direction: json['direction'] as String?,
      durationMinutes: (json['duration_minutes'] as num?)?.toDouble() ?? 0.0,
      stopsCount: (json['stops_count'] as num?)?.toInt() ?? 0,
      isTransfer: json['is_transfer'] as bool? ?? false,
    );
  }
}

class RouteResult {
  final String sourceStationId;
  final String destinationStationId;
  final double totalMinutes;
  final int totalStops;
  final int totalTransfers;
  final int fareINR;
  final List<RouteStep> steps;
  final String preference;

  RouteResult({
    required this.sourceStationId,
    required this.destinationStationId,
    required this.totalMinutes,
    required this.totalStops,
    required this.totalTransfers,
    this.fareINR = 0,
    required this.steps,
    required this.preference,
  });

  factory RouteResult.fromJson(Map<String, dynamic> json) {
    var rawSteps = json['steps'] as List<dynamic>? ?? [];
    List<RouteStep> parsedSteps = rawSteps
        .map((s) => RouteStep.fromJson(s as Map<String, dynamic>))
        .toList();

    return RouteResult(
      sourceStationId: json['source_station_id'] as String? ?? '',
      destinationStationId: json['destination_station_id'] as String? ?? '',
      totalMinutes: (json['total_minutes'] as num?)?.toDouble() ?? 0.0,
      totalStops: (json['total_stops'] as num?)?.toInt() ?? 0,
      totalTransfers: (json['total_transfers'] as num?)?.toInt() ?? 0,
      fareINR: (json['fare_inr'] as num?)?.toInt() ?? 0,
      steps: parsedSteps,
      preference: json['preference'] as String? ?? 'fastest',
    );
  }
}

class CommunityReport {
  final String id;
  final String? userId;
  final String stationId;
  final String category;
  final String description;
  final String status;
  final int confirmationCount;
  final DateTime createdAt;

  CommunityReport({
    required this.id,
    this.userId,
    required this.stationId,
    required this.category,
    required this.description,
    required this.status,
    required this.confirmationCount,
    required this.createdAt,
  });

  factory CommunityReport.fromJson(Map<String, dynamic> json) {
    return CommunityReport(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String?,
      stationId: json['station_id'] as String? ?? '',
      category: json['category'] as String? ?? 'other',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      confirmationCount: (json['confirmation_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CrowdAggregate {
  final String stationId;
  final String status;
  final String mostCommonLevel;
  final int count;
  final DateTime? lastReportedAt;

  CrowdAggregate({
    required this.stationId,
    required this.status,
    required this.mostCommonLevel,
    required this.count,
    this.lastReportedAt,
  });

  factory CrowdAggregate.fromJson(Map<String, dynamic> json) {
    return CrowdAggregate(
      stationId: json['station_id'] as String? ?? '',
      status: json['status'] as String? ?? 'insufficient_data',
      mostCommonLevel: json['most_common_level'] as String? ?? 'insufficient_information',
      count: (json['count'] as num?)?.toInt() ?? 0,
      lastReportedAt: json['last_reported_at'] != null
          ? DateTime.tryParse(json['last_reported_at'].toString())
          : null,
    );
  }
}

class SavedJourney {
  final String id;
  final String sourceStationId;
  final String destinationStationId;
  final String label;
  final String sourceName;
  final String destinationName;

  SavedJourney({
    required this.id,
    required this.sourceStationId,
    required this.destinationStationId,
    required this.label,
    required this.sourceName,
    required this.destinationName,
  });

  factory SavedJourney.fromJson(Map<String, dynamic> json) {
    var src = json['source_station'] as Map<String, dynamic>?;
    var dst = json['destination_station'] as Map<String, dynamic>?;

    return SavedJourney(
      id: json['id'] as String? ?? '',
      sourceStationId: json['source_station_id'] as String? ?? '',
      destinationStationId: json['destination_station_id'] as String? ?? '',
      label: json['label'] as String? ?? 'Saved Route',
      sourceName: src?['display_name'] as String? ?? 'Origin',
      destinationName: dst?['display_name'] as String? ?? 'Destination',
    );
  }
}

class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });
}
