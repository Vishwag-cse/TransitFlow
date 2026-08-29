/// App-wide color constants for consistent theming.

import 'package:flutter/material.dart';

class AppColors {
  AppColors._(); // prevent instantiation

  // Primary palette
  static const Color primary = Color(0xFF1565C0);       // Deep blue
  static const Color primaryLight = Color(0xFF1E88E5);  // Medium blue
  static const Color primaryDark = Color(0xFF0D47A1);   // Dark blue

  // Role colors
  static const Color studentColor = Colors.blue;
  static const Color driverColor = Colors.green;
  static const Color adminColor = Colors.deepOrange;

  // Status colors
  static const Color statusOnRoute = Colors.green;
  static const Color statusDelayed = Colors.orange;
  static const Color statusFull = Colors.red;
  static const Color statusIdle = Colors.blueGrey;

  // Neutral
  static const Color white = Colors.white;
  static const Color background = Color(0xFFF5F7FA);
}
