import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/booking_provider.dart';

class BookRideScreen extends ConsumerStatefulWidget {
  const BookRideScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<BookRideScreen> createState() => _BookRideScreenState();
}

class _BookRideScreenState extends ConsumerState<BookRideScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pickupController = TextEditingController();
  final _dropoffController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _pickupController.dispose();
    _dropoffController.dispose();
    super.dispose();
  }

  void _confirmBooking() {
    if (_formKey.currentState!.validate() && !_isSubmitting) {
      final pickup = _pickupController.text.trim();
      final dropoff = _dropoffController.text.trim();

      final selectedTransport = ref.read(bookingProvider).selectedTransport;
      if (selectedTransport == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: No transport selected. Please go back and select a vehicle.'),
            backgroundColor: AppConstants.errorColor,
          ),
        );
        return;
      }

      final transportId = selectedTransport['_id'] ?? selectedTransport['id'];
      final providerId = selectedTransport['provider_id'];

      if (transportId == null || providerId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: Invalid transport data.'),
            backgroundColor: AppConstants.errorColor,
          ),
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      ref.read(bookingProvider.notifier).createBooking(
        pickup: pickup,
        dropoff: dropoff,
      ).then((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking confirmed!'),
              backgroundColor: AppConstants.successColor,
            ),
          );
          _pickupController.clear();
          _dropoffController.clear();
          
          // SENIOR FIX: Gagamit ng .go('/home') imbes na .pop() para iwas "There is nothing to pop" crash
          context.go('/home'); 
        }
      }).catchError((e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to confirm booking: $e'),
              backgroundColor: AppConstants.errorColor,
            ),
          );
        }
      }).whenComplete(() {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingProvider);
    final selectedTransport = bookingState.selectedTransport;

    if (selectedTransport == null) {
      return const Scaffold(
        body: Center(
          child: Text('Error: No transport selected. Please go back and select a vehicle.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Ride'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.padding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: Icon(
                      selectedTransport['transport_type'] == 'land'
                          ? Icons.directions_car
                          : Icons.directions_boat,
                      size: 40,
                      color: AppConstants.primaryColor,
                    ),
                    title: Text(
                      selectedTransport['vehicle_name'] ?? 'Unnamed Vehicle',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Category: ${selectedTransport['category'] ?? 'N/A'}'),
                        Text('Base Fare: ₱${(selectedTransport['base_fare'] is num ? (selectedTransport['base_fare'] as num).toDouble() : 0.0).toStringAsFixed(2)}'),
                        Text('Service Area: ${selectedTransport['service_area'] ?? 'N/A'}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _pickupController,
                  decoration: const InputDecoration(
                    labelText: 'Pickup Location',
                    prefixIcon: Icon(Icons.pin_drop),
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppConstants.primaryColor),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter the pickup location';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _dropoffController,
                  decoration: const InputDecoration(
                    labelText: 'Dropoff Location',
                    prefixIcon: Icon(Icons.pin_drop),
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppConstants.primaryColor),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter the dropoff location';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _confirmBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'CONFIRM BOOKING',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}