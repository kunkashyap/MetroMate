import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/network/api_client.dart';
import '../../core/config/app_config.dart';
import '../models/models.dart';

class AuthRepository {
  final ApiClient _client = ApiClient.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<User> register(String name, String email, String password) async {
    final response = await _client.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    await _saveTokens(data['access_token'], data['refresh_token']);
    return getMe();
  }

  Future<User> login(String email, String password) async {
    final response = await _client.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    await _saveTokens(data['access_token'], data['refresh_token']);
    return getMe();
  }

  Future<void> logout() async {
    final refresh = await _storage.read(key: AppConfig.refreshTokenKey);
    if (refresh != null) {
      try {
        await _client.post('/auth/logout', data: {'refresh_token': refresh});
      } catch (_) {}
    }
    await _storage.delete(key: AppConfig.accessTokenKey);
    await _storage.delete(key: AppConfig.refreshTokenKey);
  }

  Future<User> getMe() async {
    final response = await _client.get('/users/me');
    final data = response.data['data'] as Map<String, dynamic>;
    return User.fromJson(data);
  }

  Future<bool> isAuthenticated() async {
    final token = await _storage.read(key: AppConfig.accessTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> _saveTokens(String access, String refresh) async {
    await _storage.write(key: AppConfig.accessTokenKey, value: access);
    await _storage.write(key: AppConfig.refreshTokenKey, value: refresh);
  }
}

class StationRepository {
  final ApiClient _client = ApiClient.instance;

  Future<List<Station>> listStations({int limit = 50, int offset = 0}) async {
    final response = await _client.get('/stations', queryParameters: {
      'limit': limit,
      'offset': offset,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    final list = data['stations'] as List<dynamic>? ?? [];
    return list.map((s) => Station.fromJson(s as Map<String, dynamic>)).toList();
  }

  Future<List<Station>> searchStations(String query) async {
    if (query.trim().isEmpty) return [];
    final response = await _client.get('/stations/search', queryParameters: {
      'q': query,
    });
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((s) => Station.fromJson(s as Map<String, dynamic>)).toList();
  }

  Future<List<Station>> nearbyStations(double lat, double lng, {double radius = 5000}) async {
    final response = await _client.get('/stations/nearby', queryParameters: {
      'lat': lat,
      'lng': lng,
      'radius': radius,
    });
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((s) => Station.fromJson(s as Map<String, dynamic>)).toList();
  }

  Future<Station> getStation(String id) async {
    final response = await _client.get('/stations/$id');
    final data = response.data['data'] as Map<String, dynamic>;
    return Station.fromJson(data);
  }

  Future<List<StationExit>> getExits(String stationId) async {
    final response = await _client.get('/stations/$stationId/exits');
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => StationExit.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<StationFacility>> getFacilities(String stationId) async {
    final response = await _client.get('/stations/$stationId/facilities');
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((f) => StationFacility.fromJson(f as Map<String, dynamic>)).toList();
  }

  Future<List<MetroLine>> listLines() async {
    final response = await _client.get('/lines');
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((l) => MetroLine.fromJson(l as Map<String, dynamic>)).toList();
  }
}

class JourneyRepository {
  final ApiClient _client = ApiClient.instance;

  Future<RouteResult> planJourney(String fromId, String toId, {String preference = 'fastest'}) async {
    final response = await _client.post('/journeys/plan', data: {
      'from_station_id': fromId,
      'to_station_id': toId,
      'preference': preference,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    return RouteResult.fromJson(data);
  }

  Future<List<SavedJourney>> listSaved() async {
    final response = await _client.get('/journeys/saved');
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((j) => SavedJourney.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<SavedJourney> saveJourney(String fromId, String toId, String label) async {
    final response = await _client.post('/journeys/saved', data: {
      'source_station_id': fromId,
      'destination_station_id': toId,
      'label': label,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    return SavedJourney.fromJson(data);
  }

  Future<void> deleteSaved(String id) async {
    await _client.delete('/journeys/saved/$id');
  }
}

class ReportRepository {
  final ApiClient _client = ApiClient.instance;

  Future<List<CommunityReport>> listReports({String? stationId}) async {
    final params = stationId != null && stationId.isNotEmpty ? {'station_id': stationId} : null;
    final response = await _client.get('/reports', queryParameters: params);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((r) => CommunityReport.fromJson(r as Map<String, dynamic>)).toList();
  }

  Future<CommunityReport> createReport(String stationId, String category, String description) async {
    final response = await _client.post('/reports', data: {
      'station_id': stationId,
      'category': category,
      'description': description,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    return CommunityReport.fromJson(data);
  }

  Future<void> confirmReport(String reportId) async {
    await _client.post('/reports/$reportId/confirm');
  }

  Future<void> flagReport(String reportId) async {
    await _client.post('/reports/$reportId/flag');
  }
}

class CrowdRepository {
  final ApiClient _client = ApiClient.instance;

  Future<CrowdAggregate> getStationCrowd(String stationId) async {
    final response = await _client.get('/crowd/stations/$stationId');
    final data = response.data['data'] as Map<String, dynamic>;
    return CrowdAggregate.fromJson(data);
  }

  Future<void> submitCrowd(String stationId, String level) async {
    await _client.post('/crowd/reports', data: {
      'station_id': stationId,
      'crowd_level': level,
    });
  }
}

class AssistantRepository {
  final ApiClient _client = ApiClient.instance;

  Future<String> sendMessage(List<ChatMessage> history) async {
    final msgs = history.map((m) => {
      'role': m.role,
      'content': m.content,
    }).toList();

    final response = await _client.post('/assistant/chat', data: {
      'messages': msgs,
    });
    final data = response.data['data'] as Map<String, dynamic>;
    return data['message'] as String? ?? 'No response received.';
  }
}
