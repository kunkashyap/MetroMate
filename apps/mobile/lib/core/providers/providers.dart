import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final stationRepositoryProvider = Provider<StationRepository>((ref) {
  return StationRepository();
});

final journeyRepositoryProvider = Provider<JourneyRepository>((ref) {
  return JourneyRepository();
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository();
});

final crowdRepositoryProvider = Provider<CrowdRepository>((ref) {
  return CrowdRepository();
});

final assistantRepositoryProvider = Provider<AssistantRepository>((ref) {
  return AssistantRepository();
});

// ---------------------------------------------------------------------------
// Auth State
// ---------------------------------------------------------------------------

class AuthState {
  final User? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  bool get isAuthenticated => user != null;

  AuthState copyWith({User? user, bool? isLoading, String? error, bool clearUser = false}) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState(isLoading: true)) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final isAuth = await _repo.isAuthenticated();
      if (isAuth) {
        final user = await _repo.getMe();
        state = state.copyWith(user: user, isLoading: false);
      } else {
        state = state.copyWith(clearUser: true, isLoading: false);
      }
    } catch (_) {
      state = state.copyWith(clearUser: true, isLoading: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _repo.login(email, password);
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _repo.register(name, email, password);
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthNotifier(repo);
});

// ---------------------------------------------------------------------------
// Stations & Lines
// ---------------------------------------------------------------------------

final stationsListProvider = FutureProvider<List<Station>>((ref) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.listStations(limit: 100);
});

final metroLinesProvider = FutureProvider<List<MetroLine>>((ref) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.listLines();
});

final stationDetailsProvider = FutureProvider.family<Station, String>((ref, id) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.getStation(id);
});

final stationExitsProvider = FutureProvider.family<List<StationExit>, String>((ref, stationId) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.getExits(stationId);
});

final stationFacilitiesProvider = FutureProvider.family<List<StationFacility>, String>((ref, stationId) async {
  final repo = ref.watch(stationRepositoryProvider);
  return repo.getFacilities(stationId);
});

// ---------------------------------------------------------------------------
// Journey Planner State
// ---------------------------------------------------------------------------

final selectedFromStationProvider = StateProvider<Station?>((ref) => null);
final selectedToStationProvider = StateProvider<Station?>((ref) => null);
final selectedPreferenceProvider = StateProvider<String>((ref) => 'fastest');
final currentJourneyResultProvider = StateProvider<RouteResult?>((ref) => null);

final savedJourneysProvider = FutureProvider<List<SavedJourney>>((ref) async {
  final repo = ref.watch(journeyRepositoryProvider);
  return repo.listSaved();
});

// ---------------------------------------------------------------------------
// Community Reports & Crowd
// ---------------------------------------------------------------------------

final stationReportsProvider = FutureProvider.family<List<CommunityReport>, String?>((ref, stationId) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.listReports(stationId: stationId);
});

final stationCrowdProvider = FutureProvider.family<CrowdAggregate, String>((ref, stationId) async {
  final repo = ref.watch(crowdRepositoryProvider);
  return repo.getStationCrowd(stationId);
});
