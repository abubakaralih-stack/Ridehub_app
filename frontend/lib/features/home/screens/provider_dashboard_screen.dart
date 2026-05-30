import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/provider_bookings_provider.dart';

class ProviderDashboardScreen extends ConsumerStatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  ConsumerState<ProviderDashboardScreen> createState() => _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends ConsumerState<ProviderDashboardScreen> {
  final Map<String, bool> _acceptLoading = {};
  final Map<String, bool> _rejectLoading = {};
  bool _actionLoading = false; // For ongoing trip actions

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(providerBookingsProvider.notifier).fetchProviderBookings();
    });
  }

  Future<void> _handleRefresh() async {
    await ref.read(providerBookingsProvider.notifier).fetchProviderBookings();
  }

  Future<void> _saveCompletedTrip(Map<String, dynamic> booking) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final timeFormatted = formatTimestamp(now);
    final route = '${booking['pickup_location'] ?? 'N/A'} -> ${booking['dropoff_location'] ?? 'N/A'}';
    final amount = _formatCurrency(booking['base_fare']);

    final tripData = {
      'date': timeFormatted,
      'route': route,
      'amount': amount,
    };

    final encodedTrip = jsonEncode(tripData);
    final completedList = prefs.getStringList('completed_trips_list') ?? [];
    completedList.add(encodedTrip);
    await prefs.setStringList('completed_trips_list', completedList);

    final currentBalance = prefs.getDouble('total_earnings_balance') ?? 0.0;
    final fareValue = (booking['base_fare'] ?? 0).toDouble();
    await prefs.setDouble('total_earnings_balance', currentBalance + fareValue);
  }

  String formatTimestamp(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateToCheck = DateTime(date.year, date.month, date.day);

    String dateStr;
    if (dateToCheck == today) {
      dateStr = 'Today';
    } else if (dateToCheck == yesterday) {
      dateStr = 'Yesterday';
    } else {
      dateStr = '${date.day} ${_getMonthAbbrev(date.month)} ${date.year}';
    }

    final hour = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final ampm = date.hour >= 12 ? 'PM' : 'AM';
    final minute = date.minute.toString().padLeft(2, '0');
    return '$dateStr, $hour:$minute $ampm';
  }

  String _getMonthAbbrev(int month) {
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month];
  }

  String? _getBookingId(Map<String, dynamic> booking) {
    return booking['_id'] ?? booking['id'];
  }

  String _formatCurrency(dynamic amount) {
    final value = amount ?? 0;
    return 'PHP ${value.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final providerBookingsState = ref.watch(providerBookingsProvider);

    // SENIOR LAYOUT ENGINE: 
    // Kung mayroon kasalukuyang biyahe si driver, ipakita agad ang Active Trip layout!
    if (providerBookingsState.activeBooking != null) {
      return _buildActiveTripScreen(providerBookingsState.activeBooking!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        elevation: 0,
      ),
      body: providerBookingsState.isLoading && providerBookingsState.bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : providerBookingsState.error != null
              ? _buildErrorState(providerBookingsState.error!)
              : providerBookingsState.bookings.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: _handleRefresh,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12.0),
                        itemCount: providerBookingsState.bookings.length,
                        itemBuilder: (context, index) {
                          final booking =
                              providerBookingsState.bookings[index] as Map<String, dynamic>;
                          final bookingId = _getBookingId(booking) ?? '';
                          final isAcceptLoading = _acceptLoading[bookingId] ?? false;
                          final isRejectLoading = _rejectLoading[bookingId] ?? false;

                          return _buildBookingCard(
                            booking,
                            bookingId,
                            isAcceptLoading,
                            isRejectLoading,
                          );
                        },
                      ),
                    ),
    );
  }

  // SENIOR WIDGET: Ang bagong view kapag may tinanggap na trip si Driver
  Widget _buildActiveTripScreen(Map<String, dynamic> booking) {
    final bookingId = _getBookingId(booking) ?? '';
    final status = booking['status'] ?? 'accepted';
    final isAcceptedState = status == 'accepted';

    final passengerName = booking['passenger_name'] ??
        booking['passenger']?['full_name'] ??
        'Unknown Passenger';
    final pickupLocation = booking['pickup_location'] ?? 'N/A';
    final dropoffLocation = booking['dropoff_location'] ?? 'N/A';
    final baseFare = _formatCurrency(booking['base_fare']);

    return Scaffold(
      appBar: AppBar(
        title: Text(isAcceptedState ? 'Heading to Passenger' : 'Ongoing Trip'),
        backgroundColor: isAcceptedState ? Colors.orange[700] : Colors.green[700],
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.blue.withValues(alpha: 0.1),
                    child: const Icon(Icons.person, size: 32, color: Colors.blue),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        passengerName,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isAcceptedState ? Colors.orange.withValues(alpha: 0.2) : Colors.green.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAcceptedState ? 'DRIVER ACCEPTED' : 'TRIP IN PROGRESS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isAcceptedState ? Colors.orange[800] : Colors.green[800],
                          ),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('TRIP DETAILS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const Divider(),
            const SizedBox(height: 8),
            _buildLocationRow(icon: Icons.radio_button_checked, color: Colors.green, label: 'Pickup Location', location: pickupLocation),
            const SizedBox(height: 16),
            _buildLocationRow(icon: Icons.location_on, color: Colors.red, label: 'Dropoff Location', location: dropoffLocation),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Est. Fare:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                Text(baseFare, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _actionLoading
                    ? null
                    : () async {
                        setState(() => _actionLoading = true);
                        try {
                          if (isAcceptedState) {
                            // Pag sumakay na, update to: in_progress
                            await ref.read(providerBookingsProvider.notifier).startTrip(bookingId);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Trip started! Drive safely.'), backgroundColor: Colors.green),
                              );
                            }
                          } else {
                            // Pag nakarating sa dropoff, update to: completed
                            await ref.read(providerBookingsProvider.notifier).completeTrip(bookingId);
                            await _saveCompletedTrip(booking);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Trip completed! Earnings updated.'), backgroundColor: Colors.blue),
                              );
                            }
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Action failed: $e'), backgroundColor: Colors.red),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _actionLoading = false);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isAcceptedState ? Colors.orange[700] : Colors.green[700],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _actionLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        isAcceptedState ? 'ARRIVED AT PICKUP' : 'COMPLETE TRIP',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppConstants.errorColor),
            const SizedBox(height: 16),
            Text(error, style: TextStyle(color: AppConstants.errorColor, fontSize: 16), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref.read(providerBookingsProvider.notifier).fetchProviderBookings();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        padding: const EdgeInsets.all(12.0),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_taxi, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 24),
                  Text(
                    'No incoming ride requests at the moment',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text('Stay tuned!', style: TextStyle(fontSize: 16, color: Colors.grey[500]), textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(
    Map<String, dynamic> booking,
    String bookingId,
    bool isAcceptLoading,
    bool isRejectLoading,
  ) {
    final passengerName = booking['passenger_name'] ?? booking['passenger']?['full_name'] ?? 'Unknown Passenger';
    final vehicleCategory = booking['vehicle_category'] ?? booking['transport']?['category'] ?? 'Standard';
    final serviceArea = booking['service_area'] ?? booking['transport']?['service_area'] ?? 'Area not specified';
    final baseFare = _formatCurrency(booking['base_fare']);
    final pickupLocation = booking['pickup_location'] ?? 'N/A';
    final dropoffLocation = booking['dropoff_location'] ?? 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppConstants.primaryColor.withValues(alpha: 0.1),
                  child: Icon(Icons.person, color: AppConstants.primaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(passengerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(vehicleCategory, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildLocationRow(icon: Icons.radio_button_checked, color: Colors.green, label: 'Pickup', location: pickupLocation),
            const SizedBox(height: 8),
            _buildLocationRow(icon: Icons.location_on, color: Colors.red, label: 'Dropoff', location: dropoffLocation),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Service Area: $serviceArea', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                Text(baseFare, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.primaryColor)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: isRejectLoading
                        ? null
                        : () async {
                            setState(() => _rejectLoading[bookingId] = true);
                            try {
                              await ref.read(providerBookingsProvider.notifier).rejectBooking(bookingId);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Ride request rejected'), backgroundColor: Colors.red),
                                );
                              }
                            } catch (_) {}
                            finally {
                              if (mounted) setState(() => _rejectLoading[bookingId] = false);
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: isRejectLoading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red))
                        : const Text('REJECT', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: ElevatedButton(
                    onPressed: isAcceptLoading
                        ? null
                        : () async {
                            setState(() => _acceptLoading[bookingId] = true);
                            try {
                              await ref.read(providerBookingsProvider.notifier).acceptBooking(bookingId);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Ride request accepted!'), backgroundColor: Colors.green),
                                );
                              }
                            } catch (_) {}
                            finally {
                              if (mounted) setState(() => _acceptLoading[bookingId] = false);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: isAcceptLoading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('ACCEPT', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required Color color,
    required String label,
    required String location,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        Expanded(child: Text(location, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}