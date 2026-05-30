import 'package:flutter/material.dart';

class AppConstants {
  // Primary color - you can adjust this to your brand color
  static const Color primaryColor = Color(0xFF0066CC);
  static const Color secondaryColor = Color(0xFF004C99);
  static const Color backgroundColor = Color(0xFFF5F5F5);
  static const Color errorColor = Colors.red;
  static const Color successColor = Colors.green;

  // Text styles
  static TextStyle headingStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: primaryColor,
  );

  static TextStyle subheadingStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: primaryColor,
  );

  static TextStyle bodyStyle = TextStyle(
    fontSize: 16,
    color: Colors.black87,
  );

  static TextStyle captionStyle = TextStyle(
    fontSize: 14,
    color: Colors.grey,
  );

  // Dimensions
  static const double padding = 16.0;
  static const double borderRadius = 12.0;

  // API base URL - update with your actual backend URL
  static const String apiBaseUrl = 'http://10.0.2.2:8000'; // For Android emulator
  // For iOS simulator: 'http://localhost:8000'
  // For web: 'http://localhost:8000'
}
