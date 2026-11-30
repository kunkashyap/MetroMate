import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_assistant/screens/ai_assistant_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/community_reports/screens/new_report_screen.dart';
import '../../features/community_reports/screens/reports_list_screen.dart';
import '../../features/crowd_sense/screens/crowd_sense_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/journey_planner/screens/journey_planner_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/station_intelligence/screens/exit_finder_screen.dart';
import '../../features/station_intelligence/screens/station_details_screen.dart';
import '../../features/station_intelligence/screens/station_explorer_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/auth/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/auth/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/journey',
      builder: (context, state) {
        final fromId = state.uri.queryParameters['from'];
        final toId = state.uri.queryParameters['to'];
        return JourneyPlannerScreen(initialFromId: fromId, initialToId: toId);
      },
    ),
    GoRoute(
      path: '/explore',
      builder: (context, state) => const StationExplorerScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/station/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return StationDetailsScreen(stationId: id);
      },
    ),
    GoRoute(
      path: '/station/:id/exits',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return ExitFinderScreen(stationId: id);
      },
    ),
    GoRoute(
      path: '/crowd/:stationId',
      builder: (context, state) {
        final stationId = state.pathParameters['stationId']!;
        return CrowdSenseScreen(stationId: stationId);
      },
    ),
    GoRoute(
      path: '/reports',
      builder: (context, state) {
        final stationId = state.uri.queryParameters['station_id'];
        return ReportsListScreen(stationId: stationId);
      },
    ),
    GoRoute(
      path: '/reports/new',
      builder: (context, state) {
        final stationId = state.uri.queryParameters['station_id'];
        return NewReportScreen(initialStationId: stationId);
      },
    ),
    GoRoute(
      path: '/assistant',
      builder: (context, state) => const AIAssistantScreen(),
    ),
  ],
);
