import 'dart:convert'; 
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import '../../../../core/constants/app_constants.dart';
import '../../home/providers/vehicle_provider.dart';

class RegisterVehicleScreen extends ConsumerStatefulWidget {
  const RegisterVehicleScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<RegisterVehicleScreen> createState() => _RegisterVehicleScreenState();
}

class _RegisterVehicleScreenState extends ConsumerState<RegisterVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vehicleNameController = TextEditingController();
  final _licensePlateController = TextEditingController(); 
  final _ageController = TextEditingController();
  final _serviceAreaController = TextEditingController();
  final _capacityController = TextEditingController();
  final _baseFareController = TextEditingController();
  
  final _licenseNumberController = TextEditingController(); 
  final _licenseExpiryController = TextEditingController(); 
  
  String? _selectedCategory; 
  DateTime? _selectedExpiryDate; 

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _licensePlateController.dispose();
    _ageController.dispose();
    _serviceAreaController.dispose();
    _capacityController.dispose();
    _baseFareController.dispose();
    _licenseNumberController.dispose(); 
    _licenseExpiryController.dispose(); 
    super.dispose();
  }

  Future<void> _selectExpiryDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedExpiryDate ?? DateTime.now().add(const Duration(days: 365)), 
      firstDate: DateTime.now(), 
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)), 
    );
    if (picked != null && picked != _selectedExpiryDate) {
      setState(() {
        _selectedExpiryDate = picked;
        _licenseExpiryController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final vehicleName = _vehicleNameController.text.trim();
      final licensePlate = _licensePlateController.text.trim();
      final age = int.tryParse(_ageController.text) ?? 0;
      final serviceArea = _serviceAreaController.text.trim();
      final capacity = int.tryParse(_capacityController.text) ?? 0;
      final baseFare = double.tryParse(_baseFareController.text) ?? 0.0;
      final category = _selectedCategory;
      
      final licenseNumber = _licenseNumberController.text.trim();
      final licenseExpiry = _licenseExpiryController.text.trim();

      if (age < 18) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You must be at least 18 years old to register a vehicle.'),
            backgroundColor: AppConstants.errorColor,
          ),
        );
        return;
      }

      if (category == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a vehicle category'),
            backgroundColor: AppConstants.errorColor,
          ),
        );
        return;
      }

      try {
        // 1. I-pasa sa backend mo
        await ref.read(vehicleProvider.notifier).registerVehicle(
          vehicleName: vehicleName,
          category: category,
          licensePlate: licensePlate,
          capacity: capacity,
          baseFare: baseFare,
          serviceArea: serviceArea,
          providerAge: age, 
          licenseNumber: licenseNumber, 
          licenseExpiry: licenseExpiry, 
        );
        
        // 2. GUARANTEED MATCH: I-save gamit ang string-list key name na kailangan ng HomeScreen
        final prefs = await SharedPreferences.getInstance();
        List<String> currentFleetList = prefs.getStringList('registered_fleet_list') ?? [];
        
        // Pagagandahin ang format ng category (e.g. private_car -> Private car)
        String formattedCategory = category.replaceAll('_', ' ');
        formattedCategory = formattedCategory[0].toUpperCase() + formattedCategory.substring(1);

        Map<String, dynamic> newVehicle = {
          'make': vehicleName,
          'model': '($formattedCategory)', 
          'plateNumber': licensePlate,
          'capacity': capacity,
        };

        // Idagdag sa history array list
        currentFleetList.add(jsonEncode(newVehicle));
        
        // Isave na ulit pabalik
        await prefs.setStringList('registered_fleet_list', currentFleetList);
        await prefs.setBool('driver_online_status', true); // I-auto-online natin agad pagka-add!

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vehicle registered and added to fleet!'),
            backgroundColor: AppConstants.successColor,
          ),
        );
        
        context.pop();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to register vehicle: $e'),
            backgroundColor: AppConstants.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Vehicle'),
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
                TextFormField(
                  controller: _vehicleNameController,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Name / Model',
                    prefixIcon: Icon(Icons.directions_car),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter the vehicle name';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Category',
                    prefixIcon: Icon(Icons.category),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'motorcycle', child: Text('Motorcycle')),
                    DropdownMenuItem(value: 'jeepney', child: Text('Jeepney')),
                    DropdownMenuItem(value: 'tricycle', child: Text('Tricycle')),
                    DropdownMenuItem(value: 'private_car', child: Text('Private Car')),
                    DropdownMenuItem(value: 'boat', child: Text('Boat')),
                    DropdownMenuItem(value: 'ferry', child: Text('Ferry')),
                  ],
                  onChanged: (value) => setState(() => _selectedCategory = value),
                  validator: (value) => value == null || value.isEmpty ? 'Please select a vehicle category' : null,
                ),
                const SizedBox(height: 24),
                
                const Text(
                  'Driver Profile Information',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                TextFormField(
                  controller: _ageController,
                  decoration: const InputDecoration(
                    labelText: 'Your Age',
                    prefixIcon: Icon(Icons.cake),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter your age';
                    final age = int.tryParse(value);
                    if (age == null) return 'Please enter a valid number';
                    if (age < 18) return 'You must be at least 18 years old';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _licenseNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Driver\'s License Number',
                    prefixIcon: Icon(Icons.badge),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter your driver\'s license number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _licenseExpiryController,
                  readOnly: true, 
                  onTap: () => _selectExpiryDate(context),
                  decoration: const InputDecoration(
                    labelText: 'License Expiry Date',
                    prefixIcon: Icon(Icons.calendar_today),
                    hintText: 'Select date',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please select license expiry date';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                
                const Text(
                  'Vehicle Specifications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                TextFormField(
                  controller: _licensePlateController,
                  decoration: const InputDecoration(
                    labelText: 'License Plate / Vehicle Number',
                    prefixIcon: Icon(Icons.confirmation_number),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter the plate number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _serviceAreaController,
                  decoration: const InputDecoration(
                    labelText: 'Service Area (e.g., Manila, Boracay)',
                    prefixIcon: Icon(Icons.place),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter the service area';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _capacityController,
                  decoration: const InputDecoration(
                    labelText: 'Capacity (number of passengers)',
                    prefixIcon: Icon(Icons.people),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter the capacity';
                    final capacity = int.tryParse(value);
                    if (capacity == null) return 'Please enter a valid number';
                    if (capacity < 1) return 'Capacity must be at least 1';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _baseFareController,
                  decoration: const InputDecoration(
                    labelText: 'Base Fare',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(14.0),
                      child: Text('₱', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Please enter the base fare';
                    final fare = double.tryParse(value);
                    if (fare == null) return 'Please enter a valid number';
                    if (fare <= 0) return 'Base fare must be greater than 0';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: vehicleState.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                    ),
                    elevation: 0,
                  ),
                  child: vehicleState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'REGISTER VEHICLE',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.5),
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