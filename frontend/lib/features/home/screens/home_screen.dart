import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../auth/providers/auth_provider.dart';
import '../screens/passenger_home_screen.dart';
import '../screens/provider_dashboard_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;
  bool _isProviderView = false;
  bool _showProviderProfile = false;

  Future<void> _executeCentralLogout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // IWAS BURA NG SASAKYAN: Tinanggal ang prefs.clear(). 
      // Ang binubura lang natin ay ang session tokens mo para manatili ang fleet list.
      await prefs.remove('token'); 
      await prefs.remove('user_role');
      await prefs.remove('isAuthenticated');

      try {
        ref.read(authProvider.notifier).logout();
      } catch (_) {
        ref.invalidate(authProvider);
      }

      if (!mounted) return;
      GoRouter.of(context).refresh();
      context.go('/login');
    } catch (e) {
      debugPrint("Logout error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (!authState.isAuthenticated) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppConstants.primaryColor)),
      );
    }

    List<BottomNavigationBarItem> navItems;
    List<Widget> tabViews;

    final isPassengerMode = authState.role == 'passenger' || (authState.role == 'both' && !_isProviderView);

    if (isPassengerMode) {
      navItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
        BottomNavigationBarItem(icon: Icon(Icons.bookmark), label: 'Bookings'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      ];
      tabViews = [
        const PassengerHomeScreen(), 
        const Center(child: Text('Active Bookings Tab - To be implemented')),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person, size: 80, color: Colors.grey),
              const SizedBox(height: 10),
              const Text('Passenger Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('passenger@ridehub.com', style: TextStyle(color: Colors.grey)), 
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _executeCentralLogout,
                icon: const Icon(Icons.logout),
                label: const Text('LOGOUT ACCOUNT'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
              )
            ],
          ),
        ),
      ];
    } else {
      navItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.directions_car), label: 'Fleet'),
        BottomNavigationBarItem(icon: Icon(Icons.pending_actions), label: 'Requests'),
        BottomNavigationBarItem(icon: Icon(Icons.attachment), label: 'Earnings'),
      ];
      tabViews = [
        const ProviderFleetTab(),       
        const ProviderDashboardScreen(), 
        const ProviderEarningsTab(),    
      ];
    }

    Widget currentBody = tabViews[_selectedIndex];
    if (!isPassengerMode && _showProviderProfile) {
      currentBody = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.account_circle, size: 80, color: AppConstants.primaryColor),
            const SizedBox(height: 10),
            const Text('Provider Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text('Status: Verified Driver', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _executeCentralLogout,
              icon: const Icon(Icons.logout),
              label: const Text('LOGOUT PROVIDER'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
            ),
            const SizedBox(height: 15),
            TextButton.icon(
              onPressed: () => setState(() => _showProviderProfile = false),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Dashboard'),
            )
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('RideHub', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: (!isPassengerMode && _showProviderProfile) 
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _showProviderProfile = false),
              )
            : null,
        actions: [
          if (authState.role == 'both' && !_showProviderProfile)
            IconButton(
              icon: Icon(_isProviderView ? Icons.person_outline : Icons.directions_car_outlined),
              tooltip: _isProviderView ? 'Switch to Passenger View' : 'Switch to Provider View',
              onPressed: () {
                setState(() {
                  _isProviderView = !_isProviderView;
                  _selectedIndex = 0;
                });
              },
            ),
          if (!isPassengerMode)
            IconButton(
              icon: const Icon(Icons.account_circle, size: 28),
              tooltip: 'Provider Profile',
              onPressed: () {
                setState(() {
                  _showProviderProfile = !_showProviderProfile;
                });
              },
            ),
        ],
      ),
      body: currentBody,
      bottomNavigationBar: (!isPassengerMode && _showProviderProfile)
          ? null 
          : BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                  _showProviderProfile = false;
                });
              },
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppConstants.primaryColor,
              unselectedItemColor: Colors.grey,
              items: navItems,
            ),
    );
  }
}

class ProviderFleetTab extends StatefulWidget {
  const ProviderFleetTab({Key? key}) : super(key: key);

  @override
  State<ProviderFleetTab> createState() => _ProviderFleetTabState();
}

class _ProviderFleetTabState extends State<ProviderFleetTab> {
  List<Map<String, dynamic>> _fleetList = [];
  bool _isOnline = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFleetFromStorage();
  }

  Future<void> _loadFleetFromStorage() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    
    final fleetStringList = prefs.getStringList('registered_fleet_list') ?? [];
    final savedOnlineStatus = prefs.getBool('driver_online_status') ?? false;

    List<Map<String, dynamic>> loadedFleet = [];
    for (var item in fleetStringList) {
      try {
        loadedFleet.add(jsonDecode(item));
      } catch (e) {
        debugPrint("Error parsing fleet item: $e");
      }
    }

    setState(() {
      _fleetList = loadedFleet;
      _isOnline = savedOnlineStatus;
      _isLoading = false;
    });
  }

  Future<void> _toggleOnlineStatus(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('driver_online_status', value);
    setState(() {
      _isOnline = value;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value ? 'You are now ONLINE and ready to accept trips!' : 'You are now OFFLINE.'),
        backgroundColor: value ? Colors.green : Colors.grey[800],
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppConstants.primaryColor));
    }

    if (_fleetList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.directions_car_filled_outlined, size: 70, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text(
                'No Active Vehicle Found',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              const SizedBox(height: 6),
              const Text(
                'Please add a vehicle to start receiving ride requests.',
                style: TextStyle(color: Colors.grey, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () async {
                  await GoRouter.of(context).push('/register-vehicle');
                  _loadFleetFromStorage(); // Re-fetch pagbalik
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Vehicle'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.borderRadius)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Ang pinakahuling nilagay mo sa listahan ang magiging Active Car sa taas
    final activeVehicle = _fleetList.last;
    final String activeMake = activeVehicle['make'] ?? '';
    final String activeModel = activeVehicle['model'] ?? '';
    final String activePlate = activeVehicle['plateNumber'] ?? 'No Plate';
    final String activeCapacity = activeVehicle['capacity']?.toString() ?? '4';

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Active Vehicle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isOnline ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.directions_car, 
                          size: 36, 
                          color: _isOnline ? Colors.green : Colors.grey
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$activeMake $activeModel'.trim(), 
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                            ),
                            const SizedBox(height: 4),
                            Text('Plate Number: $activePlate', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            Text('Capacity: $activeCapacity Passengers', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, thickness: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.circle, size: 12, color: _isOnline ? Colors.green : Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            _isOnline ? 'ONLINE' : 'OFFLINE',
                            style: TextStyle(fontWeight: FontWeight.bold, color: _isOnline ? Colors.green : Colors.grey),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: _isOnline,
                        activeColor: Colors.green,
                        onChanged: _toggleOnlineStatus,
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          
          // --- RECENT VEHICLES HISTORY LIST ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Registered Vehicles', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () async {
                  await GoRouter.of(context).push('/register-vehicle');
                  _loadFleetFromStorage();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add New'),
              )
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.builder(
              itemCount: _fleetList.length,
              itemBuilder: (context, index) {
                // I-reverse ang loop para ang pinakabagong gawa ang laging nasa taas
                final vehicle = _fleetList[(_fleetList.length - 1) - index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: const Icon(Icons.directions_car, color: AppConstants.primaryColor),
                    title: Text('${vehicle['make']} ${vehicle['model']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Plate: ${vehicle['plateNumber']} | Cap: ${vehicle['capacity']}'),
                    trailing: index == 0 
                      ? const Chip(
                          label: Text('Active', style: TextStyle(color: Colors.white, fontSize: 11)),
                          backgroundColor: Colors.green,
                          padding: EdgeInsets.zero,
                        )
                      : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProviderEarningsTab extends StatefulWidget {
  const ProviderEarningsTab({Key? key}) : super(key: key);

  @override
  State<ProviderEarningsTab> createState() => _ProviderEarningsTabState();
}

class _ProviderEarningsTabState extends State<ProviderEarningsTab> {
  double _totalBalance = 0.0;
  List<Map<String, dynamic>> _completedTrips = [];
  bool _isLoading = true;

  Future<void> refreshData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedBalance = prefs.getDouble('total_earnings_balance') ?? 0.0;
    final savedTrips = prefs.getStringList('completed_trips_list') ?? [];

    final trips = <Map<String, dynamic>>[];
    for (var trip in savedTrips) {
      try {
        trips.add(Map<String, dynamic>.from(jsonDecode(trip)));
      } catch (e) {
        debugPrint("Error parsing trip item: $e");
      }
    }

    setState(() {
      _totalBalance = savedBalance;
      _completedTrips = trips;
      _isLoading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    refreshData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    refreshData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppConstants.primaryColor));
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                          children: [
                            Text('Total Balance', style: TextStyle(color: Colors.grey, fontSize: 14)),
                            Icon(Icons.account_balance_wallet, color: Colors.green),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('PHP ${_totalBalance.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green[700])),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                          children: [
                            Text('Completed', style: TextStyle(color: Colors.grey, fontSize: 14)),
                            Icon(Icons.assignment_turned_in, color: AppConstants.primaryColor),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('${_completedTrips.length} Trips', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text('Recent Completed Trips', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            child: _completedTrips.isEmpty
                ? Center(
                    child: Text(
                      'No completed trips yet',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: _completedTrips.length,
                    itemBuilder: (context, index) {
                      final trip = _completedTrips[_completedTrips.length - 1 - index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.black12,
                            child: Icon(Icons.local_taxi, color: Colors.black87),
                          ),
                          title: Text(trip['route']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(trip['date']!, style: const TextStyle(fontSize: 12)),
                          trailing: Text(
                            '+ ${trip['amount']}', 
                            style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15)
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}