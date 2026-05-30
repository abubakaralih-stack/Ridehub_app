import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/booking_provider.dart';

class PassengerHomeScreen extends ConsumerStatefulWidget {
  const PassengerHomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PassengerHomeScreen> createState() => _PassengerHomeScreenState();
}

class _PassengerHomeScreenState extends ConsumerState<PassengerHomeScreen> {
  final _serviceAreaController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(bookingProvider.notifier).checkActiveBookingStatus();
        ref.read(bookingProvider.notifier).startStatusPolling();
      }
    });
  }

  @override
  void dispose() {
    _serviceAreaController.dispose();
    super.dispose();
  }

  /// SENIOR LOGOUT SYSTEM: Pinilit at selyadong pag-alis para walang routing loops!
  Future<void> _handleLogout() async {
    try {
      // 1. Patayin ang background checker timer
      ref.read(bookingProvider.notifier).stopStatusPolling();

      // 2. Burahin ang token sa local disk storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('access_token');
      await prefs.remove('token');
      await prefs.clear(); // Clean out everything sa token variables

      if (!mounted) return;

      // 3. Ipaalam sa user na naglo-logout na
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logging out successfully...'),
          backgroundColor: Colors.black87,
          duration: Duration(milliseconds: 500),
        ),
      );

      // 4. SENIOR BYPASS: Pwersahing mag-refresh ang GoRouter para mag-trigger ang redirect guard
      GoRouter.of(context).refresh();
      
      // 5. Itulak ang user papuntang login view
      context.go('/login');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error logging out: $e')),
        );
      }
    }
  }

  void _searchVehicles() {
    if (_formKey.currentState!.validate()) {
      final serviceArea = _serviceAreaController.text.trim();
      ref.read(bookingProvider.notifier).searchVehicles(
            serviceArea: serviceArea.isEmpty ? null : serviceArea,
            category: _selectedCategory,
          );
    }
  }

  void _bookNow(Map<String, dynamic> transport) {
    ref.read(bookingProvider.notifier).selectTransport(transport);
    context.go('/book-ride');
  }

  Widget _buildStatusTrackerCard(Map<String, dynamic> booking) {
    final status = (booking['status'] ?? 'pending').toString().toLowerCase();

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'pending':
        statusColor = Colors.orange;
        statusText = "Finding a driver for you... Please wait.";
        statusIcon = Icons.hourglass_top;
        break;
      case 'accepted':
        statusColor = Colors.blue;
        statusText = "Driver Accepted! Heading to your pickup location.";
        statusIcon = Icons.directions_car;
        break;
      case 'in_progress':
        statusColor = Colors.green;
        statusText = "Trip in Progress! Drive safely.";
        statusIcon = Icons.map;
        break;
      default:
        statusColor = Colors.grey;
        statusText = "Booking status: ${status.toUpperCase()}";
        statusIcon = Icons.info;
    }

    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: statusColor,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(statusIcon, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'ACTIVE TRIP STATUS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white54),
            const SizedBox(height: 4),
            Text(
              statusText,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'From: ${booking['pickup_location'] ?? 'N/A'}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            Text(
              'To: ${booking['dropoff_location'] ?? 'N/A'}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingProvider);
    final activeBooking = bookingState.activeBooking;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.padding),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (activeBooking != null) _buildStatusTrackerCard(activeBooking),

              TextFormField(
                controller: _serviceAreaController,
                decoration: const InputDecoration(
                  labelText: 'Service Area',
                  hintText: 'Enter Service Area (e.g., Manila, Boracay)',
                  prefixIcon: Icon(Icons.place),
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppConstants.primaryColor),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Vehicle Category',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: AppConstants.primaryColor),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Categories')),
                  DropdownMenuItem(value: 'motorcycle', child: Text('Motorcycle')),
                  DropdownMenuItem(value: 'jeepney', child: Text('Jeepney')),
                  DropdownMenuItem(value: 'tricycle', child: Text('Tricycle')),
                  DropdownMenuItem(value: 'private_car', child: Text('Private Car')),
                  DropdownMenuItem(value: 'boat', child: Text('Boat')),
                  DropdownMenuItem(value: 'ferry', child: Text('Ferry')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
              ),
              const SizedBox(height: 20),
              
               // SEARCH BUTTON
               ElevatedButton(
                 onPressed: bookingState.isLoading ? null : _searchVehicles,
                 style: ElevatedButton.styleFrom(
                   backgroundColor: AppConstants.primaryColor,
                   foregroundColor: Colors.white,
                   padding: const EdgeInsets.symmetric(vertical: 16),
                   shape: RoundedRectangleBorder(
                     borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                   ),
                   elevation: 0,
                 ),
                 child: bookingState.isLoading
                     ? const SizedBox(
                         height: 20,
                         width: 20,
                         child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                       )
                     : const Text(
                         'SEARCH',
                         style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                       ),
               ),
               const SizedBox(height: 16),

              // Dynamic Search Results Section
              Expanded(
                child: _buildResultSection(bookingState),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultSection(dynamic bookingState) {
    if (bookingState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppConstants.primaryColor),
      );
    }

    if (bookingState.error != null) {
      return Center(
        child: Text(
          'Error: ${bookingState.error}',
          style: const TextStyle(color: AppConstants.errorColor),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (bookingState.searchResults.isEmpty) {
      return const Center(
        child: Text(
          'No vehicles found.\nTry changing your search criteria.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: bookingState.searchResults.length,
      padding: const EdgeInsets.only(top: 8),
      itemBuilder: (context, index) {
        final transport = bookingState.searchResults[index] as Map<String, dynamic>;
        final transportId = transport['id']?.toString() ?? index.toString();

        return Card(
          key: ValueKey('transport_$transportId'),
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            leading: Icon(
              transport['transport_type'] == 'land'
                  ? Icons.directions_car
                  : Icons.directions_boat,
              size: 40,
              color: AppConstants.primaryColor,
            ),
            title: Text(
              transport['vehicle_name'] ?? 'Unnamed Vehicle',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Category: ${transport['category'] ?? 'N/A'}'),
                Text(
                  'Base Fare: ₱${(transport['base_fare'] is num ? (transport['base_fare'] as num).toDouble() : 0.0).toStringAsFixed(2)}',
                ),
                Text('Service Area: ${transport['service_area'] ?? 'N/A'}'),
              ],
            ),
            trailing: ElevatedButton(
              onPressed: () => _bookNow(transport),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('BOOK NOW'),
            ),
          ),
        );
      },
    );
  }
}