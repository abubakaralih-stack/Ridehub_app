import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../../../core/services/api_service.dart';
import '../../../../features/auth/providers/auth_provider.dart';

/// State for the vehicle provider
class VehicleState {
  final bool isLoading;
  final String? error;
  final bool isSuccess; // To indicate if the registration was successful

  const VehicleState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
  });

  VehicleState copyWith({
    bool? isLoading,
    String? error,
    bool? isSuccess,
  }) {
    return VehicleState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

/// Notifier for vehicle operations
class VehicleNotifier extends StateNotifier<VehicleState> {
  final ApiService _apiService;
  final Ref _ref;

  VehicleNotifier(this._apiService, this._ref) : super(const VehicleState());

  /// Register a new vehicle/transport for the current provider
  Future<void> registerVehicle({
    required String vehicleName,
    required String category, // e.g., 'motorcycle', 'jeepney', 'tricycle', 'boat'
    required String licensePlate,
    required int capacity,
    required double baseFare,
    required String serviceArea,
    required int providerAge, // Age of the provider (for driver profile)
    required String licenseNumber, // <--- IDINAGDAG PARA DYNAMIC NA GALING SA UI
    required String licenseExpiry, // <--- IDINAGDAG PARA DYNAMIC NA GALING SA UI
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final authState = _ref.read(authProvider);
      if (!authState.isAuthenticated) {
        throw Exception('User not authenticated');
      }

      // Step 1: Submit driver profile gamit ang HTTP JSON BODY (Senior Approach)
      try {
        await _apiService.post(
          '/transports/driver-profile',
          // BINAGO MULA queryParameters PATUNGONG data (JSON Body payload)
          data: {
            'age': providerAge,
            'license_number': licenseNumber, // Galing na sa tunay na input field mo boss
            'license_expiry': licenseExpiry, // Galing na sa tunay na input field mo boss
          },
        );
      } on DioException catch (e) {
        // Saluhin ang profile validation kung mayroon na sa database
        if (e.response != null &&
            (e.response?.data['detail'] == 'Driver profile already submitted' || 
             e.response?.statusCode == 400)) {
          print('Driver profile already exists or submitted. Proceeding to vehicle registration...');
        } else {
          rethrow;
        }
      }

      // Step 2: Determine transport_type based on category
      String transportType;
      String lowerCategory = category.toLowerCase().replaceAll(' ', '_');

      if (lowerCategory == 'motorcycle' ||
          lowerCategory == 'jeepney' ||
          lowerCategory == 'tricycle' ||
          lowerCategory == 'private_car') {
        transportType = 'land';
      } else if (lowerCategory == 'boat' || lowerCategory == 'ferry') {
        transportType = 'water';
      } else {
        throw Exception('Invalid category: $category');
      }

      // Prepare the data for the POST request to register the vehicle
      final vehicleData = {
        'vehicle_name': vehicleName,
        'category': lowerCategory, // Siniguradong lowercase para sa Enum mo
        'transport_type': transportType,
        'plate_number': licensePlate,
        'capacity': capacity,
        'base_fare': baseFare,
        'description': 'Registered via RideHub app',
        'service_area': serviceArea,
      };

      // Make the POST request to the backend to register the vehicle
      await _apiService.post(
        '/transports/', 
        data: vehicleData,
      );

      state = state.copyWith(isLoading: false, isSuccess: true);
    } catch (e) {
      String errorMessage = 'Failed to register vehicle';
      if (e is DioException) {
        if (e.response != null) {
          errorMessage = e.response?.data['detail'] ?? e.response?.data['message'] ?? e.message ?? errorMessage;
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
}

/// Provider for VehicleNotifier
final vehicleProvider = StateNotifierProvider<VehicleNotifier, VehicleState>((ref) {
  final apiService = ApiService();
  return VehicleNotifier(apiService, ref);
});