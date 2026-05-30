import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/features/auth/screens/login_screen.dart';
import 'package:frontend/features/auth/screens/register_screen.dart';
import 'package:frontend/features/home/screens/home_screen.dart';
import 'package:frontend/features/home/screens/book_ride_screen.dart';
import 'package:frontend/features/home/screens/register_vehicle_screen.dart';
import 'package:frontend/features/home/screens/provider_dashboard_screen.dart'; 
import 'package:frontend/features/splash/screens/splash_screen.dart';

class PassengerDashboardPlaceholder extends StatelessWidget {
  const PassengerDashboardPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Passenger Dashboard')),
      body: const Center(child: Text('Passenger Dashboard - To be implemented')),
    );
  }
}

class AdminDashboardPlaceholder extends StatelessWidget {
  const AdminDashboardPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      body: const Center(child: Text('Admin Dashboard - To be implemented')),
    );
  }
}

final GoRouter router = GoRouter(
  initialLocation: '/',
  
  /// SENIOR GLOBAL GUARD SYSTEM: Binabantayan ang pagbabago ng token session
  redirect: (context, state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('access_token') ?? prefs.getString('token');

      final bool isLoggedIn = token != null && token.isNotEmpty;
      final String currentLocation = state.matchedLocation;

      // Mga open paths na hindi nangangailangan ng authorization login token
      final bool isAuthRoute = currentLocation == '/login' || 
                               currentLocation == '/register' || 
                               currentLocation == '/';

      // Kaso A: Walang token pero nagtatangkang pumasok sa secured screens tuland ng /home
      if (!isLoggedIn && !isAuthRoute) {
        return '/login';
      }

      // Kaso B: May active token session pa pero bumibisita sa login/register/splash pages
      if (isLoggedIn && isAuthRoute) {
        return '/home';
      }
    } catch (e) {
      debugPrint("Router global guard validation error: $e");
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/register-vehicle',
      builder: (context, state) => const RegisterVehicleScreen(),
    ),
    GoRoute(
      path: '/book-ride',
      builder: (context, state) => const BookRideScreen(),
    ),
    GoRoute(
      path: '/passenger/dashboard',
      builder: (context, state) => const PassengerDashboardPlaceholder(),
    ),
    GoRoute(
      path: '/provider/dashboard',
      builder: (context, state) => const ProviderDashboardScreen(), 
    ),
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) => const AdminDashboardPlaceholder(),
    ),
  ],
);