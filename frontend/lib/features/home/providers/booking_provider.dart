import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../../../core/services/api_service.dart';
import '../../../../features/auth/providers/auth_provider.dart';

/// State for the booking provider
class BookingState {
  final bool isLoading;
  final String? error;
  final List<dynamic> searchResults;
  final bool isBookingSuccess;
  final dynamic? selectedTransport;
  final Map<String, dynamic>? activeBooking; 

  const BookingState({
    this.isLoading = false,
    this.error,
    this.searchResults = const [],
    this.isBookingSuccess = false,
    this.selectedTransport,
    this.activeBooking,
  });

  BookingState copyWith({
    bool? isLoading,
    String? error,
    List<dynamic>? searchResults,
    bool? isBookingSuccess,
    dynamic? selectedTransport,
    Map<String, dynamic>? activeBooking,
  }) {
    return BookingState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      searchResults: searchResults ?? this.searchResults,
      isBookingSuccess: isBookingSuccess ?? this.isBookingSuccess,
      selectedTransport: selectedTransport ?? this.selectedTransport,
      activeBooking: activeBooking ?? this.activeBooking,
    );
  }
}

/// Notifier for booking operations
class BookingNotifier extends StateNotifier<BookingState> {
  final ApiService _apiService;
  final Ref _ref;
  Timer? _statusTimer; 

  BookingNotifier(this._apiService, this._ref) : super(const BookingState());

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  /// Search for vehicles based on service area and/or category
  Future<void> searchVehicles({String? serviceArea, String? category}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final queryParams = <String, dynamic>{};
      if (serviceArea != null && serviceArea.isNotEmpty) queryParams['service_area'] = serviceArea;
      if (category != null && category.isNotEmpty) queryParams['category'] = category;

      final response = await _apiService.get('/transports/search', queryParameters: queryParams);
      final Map<String, dynamic> responseData = response.data as Map<String, dynamic>;
      final List<dynamic> results = responseData['results'] ?? [];

      state = state.copyWith(isLoading: false, searchResults: results);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  void selectTransport(dynamic transport) {
    state = state.copyWith(selectedTransport: transport);
  }

  /// Create a booking for the selected transport
  Future<void> createBooking({required String pickup, required String dropoff}) async {
    if (state.selectedTransport == null) throw Exception('No transport selected for booking');

    state = state.copyWith(isLoading: true, error: null, isBookingSuccess: false);
    try {
      final authState = _ref.read(authProvider);
      final prefs = await SharedPreferences.getInstance();
      final token = authState.token ?? prefs.getString('access_token') ?? prefs.getString('token');

      if (token == null || token.isEmpty) throw Exception('Authentication token not found.');

      final transport = state.selectedTransport as Map<String, dynamic>;
      final transportId = transport['_id'] ?? transport['id'];
      final providerId = transport['provider_id'];

      final bookingData = {
        'transport_id': transportId,
        'provider_id': providerId,
        'pickup_location': pickup,
        'dropoff_location': dropoff,
        'scheduled_time': null,
        'notes': "",
      };

      // 1. I-post ang booking sa backend
      await _apiService.post(
        '/bookings/',
        data: bookingData,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      // 2. SENIOR FIX: Imbes na piliting i-cast ang response map, ituturing nating success ang network hit
      state = state.copyWith(
        isLoading: false,
        isBookingSuccess: true,
      );

      // 3. SENIOR FIX: Agad na hihilingin ang totoong active booking para makuha ang tamang Map structure
      await checkActiveBookingStatus();

      // 4. Simulan ang polling tracker loop
      startStatusPolling();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  /// Paulit-ulit na titingnan ang backend kada 4 na segundo
  void startStatusPolling() {
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      await checkActiveBookingStatus();
    });
  }

  /// Kanselahin ang pag-polling kapag tapos na ang biyahe
  void stopStatusPolling() {
    _statusTimer?.cancel();
    _statusTimer = null; 
  }

  /// Kunin ang pinakabagong update ng active booking mula sa backend
  Future<void> checkActiveBookingStatus() async {
    try {
      final authState = _ref.read(authProvider);
      final prefs = await SharedPreferences.getInstance();
      final token = authState.token ?? prefs.getString('access_token') ?? prefs.getString('token');

      if (token == null) return;

      final response = await _apiService.get(
        '/bookings/active',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data != null) { 
        final data = response.data as Map<String, dynamic>;
        
        if (data['status'] == 'completed' || data['status'] == 'cancelled' || data['status'] == 'rejected') {
          stopStatusPolling();
          state = state.copyWith(activeBooking: null, isBookingSuccess: false);
        } else {
          state = state.copyWith(activeBooking: data);
        }
      } else {
        stopStatusPolling();
        state = state.copyWith(activeBooking: null);
      }
    } catch (e) {
      print("Error polling booking status: $e");
    }
  }
}

/// Provider for BookingNotifier
final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>((ref) {
  final apiService = ApiService();
  return BookingNotifier(apiService, ref);
});