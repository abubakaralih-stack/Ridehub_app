import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/services/api_service.dart';
import '../../../../features/auth/providers/auth_provider.dart';

/// State for the provider's bookings
class ProviderBookingsState {
  final bool isLoading;
  final String? error;
  final List<dynamic> bookings; // List of PENDING booking requests
  final Map<String, dynamic>? activeBooking; // SENIOR EDIT: Holds the current ongoing trip (accepted / in_progress)

  const ProviderBookingsState({
    this.isLoading = false,
    this.error,
    this.bookings = const [],
    this.activeBooking,
  });

  ProviderBookingsState copyWith({
    bool? isLoading,
    String? error,
    List<dynamic>? bookings,
    Map<String, dynamic>? activeBooking,
    bool clearActiveBooking = false, // Helper to reset the trip
  }) {
    return ProviderBookingsState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      bookings: bookings ?? this.bookings,
      activeBooking: clearActiveBooking ? null : (activeBooking ?? this.activeBooking),
    );
  }
}

/// Notifier for provider's bookings
class ProviderBookingsNotifier extends StateNotifier<ProviderBookingsState> {
  final ApiService _apiService;
  final Ref _ref;

  ProviderBookingsNotifier(this._apiService, this._ref) : super(const ProviderBookingsState());

  /// Fetch bookings for the current provider
  Future<void> fetchProviderBookings() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final authState = _ref.read(authProvider);
      if (!authState.isAuthenticated) {
        throw Exception('User not authenticated');
      }
      final response = await _apiService.get(
        '/bookings/my/provider',
      );

      final Map<String, dynamic> responseData = response.data as Map<String, dynamic>;
      final List<dynamic> bookings = responseData['bookings'] ?? [];

      // SENIOR ARCHITECT PATTERN:
      // Hatiin ang kinuhang bookings base sa estado para sa tamang pamamahala ng screen.
      final pendingBookings = bookings.where((b) => b['status'] == 'pending').toList();
      
      // Hanapin kung mayroon nang ongoing trip (accepted o in_progress)
      final active = bookings.firstWhere(
        (b) => b['status'] == 'accepted' || b['status'] == 'in_progress',
        orElse: () => null,
      );

      state = state.copyWith(
        isLoading: false,
        bookings: pendingBookings,
        activeBooking: active != null ? Map<String, dynamic>.from(active) : null,
      );
    } catch (e) {
      String errorMessage = 'Failed to fetch provider bookings';
      if (e is DioException) {
        if (e.response != null) {
          errorMessage = e.response?.data['message'] ?? e.message ?? errorMessage;
        } else {
          errorMessage = e.message ?? errorMessage;
        }
      } else {
        errorMessage = e.toString();
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      rethrow;
    }
  }

  /// Accept a booking for the current provider
  Future<void> acceptBooking(String bookingId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final authState = _ref.read(authProvider);
      if (!authState.isAuthenticated) {
        throw Exception('User not authenticated');
      }

      await _apiService.patch(
        '/bookings/$bookingId/status',
        data: {'status': 'accepted'},
      );

      // Hanapin ang booking card na tinanggap natin para gawing Active Booking
      final acceptedBooking = state.bookings.firstWhere(
        (b) {
          final id = b['_id'] ?? b['id'];
          return id == bookingId;
        },
        orElse: () => null,
      );

      // Tanggalin ang booking na ito sa listahan ng PENDING requests
      final updatedBookings = state.bookings.where((booking) {
        final id = booking['_id'] ?? booking['id'];
        return id != bookingId;
      }).toList();

      Map<String, dynamic>? activeTrip;
      if (acceptedBooking != null) {
        activeTrip = Map<String, dynamic>.from(acceptedBooking);
        activeTrip['status'] = 'accepted'; // Baguhin ang status sa lokal para sa UI
      }

      state = state.copyWith(
        isLoading: false,
        bookings: updatedBookings,
        activeBooking: activeTrip,
      );
    } catch (e) {
      String errorMessage = 'Failed to accept booking';
      if (e is DioException) {
        if (e.response != null) {
          errorMessage = e.response?.data['message'] ?? e.message ?? errorMessage;
        } else {
          errorMessage = e.message ?? errorMessage;
        }
      } else {
        errorMessage = e.toString();
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      rethrow;
    }
  }

  /// Reject a booking for the current provider
  Future<void> rejectBooking(String bookingId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final authState = _ref.read(authProvider);
      if (!authState.isAuthenticated) {
        throw Exception('User not authenticated');
      }

      await _apiService.patch(
        '/bookings/$bookingId/status',
        data: {'status': 'rejected'},
      );

      final updatedBookings = state.bookings.where((booking) {
        final id = booking['_id'] ?? booking['id'];
        return id != bookingId;
      }).toList();

      state = state.copyWith(
        isLoading: false,
        bookings: updatedBookings,
      );
    } catch (e) {
      String errorMessage = 'Failed to reject booking';
      if (e is DioException) {
        if (e.response != null) {
          errorMessage = e.response?.data['message'] ?? e.message ?? errorMessage;
        } else {
          errorMessage = e.message ?? errorMessage;
        }
      } else {
        errorMessage = e.toString();
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
      rethrow;
    }
  }

  /// SENIOR EDIT: Simulan ang biyahe kapag sumakay na si passenger (accepted -> in_progress)
  Future<void> startTrip(String bookingId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _apiService.patch(
        '/bookings/$bookingId/status',
        data: {'status': 'in_progress'},
      );

      if (state.activeBooking != null) {
        final updatedActive = Map<String, dynamic>.from(state.activeBooking!);
        updatedActive['status'] = 'in_progress';
        state = state.copyWith(isLoading: false, activeBooking: updatedActive);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  /// SENIOR EDIT: Tapusin ang biyahe kapag nakarating na sa dropoff (in_progress -> completed)
  Future<void> completeTrip(String bookingId, {double? fare}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _apiService.patch(
        '/bookings/$bookingId/status',
        data: {
          'status': 'completed',
          if (fare != null) 'fare': fare,
        },
      );

      // Linisin ang active booking state dahil tapos na ang biyahe
      state = state.copyWith(
        isLoading: false,
        clearActiveBooking: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }
}

/// Provider for ProviderBookingsNotifier
final providerBookingsProvider =
    StateNotifierProvider<ProviderBookingsNotifier, ProviderBookingsState>((ref) {
  final apiService = ApiService();
  return ProviderBookingsNotifier(apiService, ref);
});