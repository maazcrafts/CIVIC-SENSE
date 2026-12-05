import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography scale tailored for clean Smart City / GovTech hierarchy.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle displayTitle = TextStyle(
    color: AppColors.navy,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.4,
  );

  static const TextStyle headline = TextStyle(
    color: AppColors.navy,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.2,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.navy,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle cardTitle = TextStyle(
    color: AppColors.navy,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.charcoal,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    color: AppColors.charcoal,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle subtitle = TextStyle(
    color: AppColors.secondaryGrey,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.secondaryGrey,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const TextStyle statValue = TextStyle(
    color: AppColors.navy,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.15,
  );

  static const TextStyle button = TextStyle(
    color: AppColors.white,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
  );
}
