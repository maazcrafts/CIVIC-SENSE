import 'package:flutter/material.dart';

/// Core brand and semantic color tokens for the CivicConnect Smart City / GovTech UI.
class AppColors {
  AppColors._();

  // Exact required palette
  static const Color white = Color(0xFFFFFFFF);
  static const Color navy = Color(0xFF142B4A);
  static const Color teal = Color(0xFF168C8C);
  static const Color lightBlueGrey = Color(0xFFEAF2F3);
  static const Color amber = Color(0xFFE6A23C);
  static const Color charcoal = Color(0xFF344054);
  static const Color secondaryGrey = Color(0xFF667085);

  // Subtle supporting surfaces and borders derived from the core palette
  static const Color surfaceSoft = Color(0xFFF7FAFB);
  static const Color border = Color(0xFFE2EAEC);
  static const Color divider = Color(0xFFEDF2F4);
  static const Color shadow = Color(0x14142B4A);

  // Status badge surfaces
  static const Color tealTint = Color(0xFFE6F4F4);
  static const Color amberTint = Color(0xFFFDF4E7);
  static const Color navyTint = Color(0xFFEBF0F5);
  static const Color resolvedGreen = Color(0xFF15803D);
  static const Color resolvedTint = Color(0xFFEAF7EE);
}
