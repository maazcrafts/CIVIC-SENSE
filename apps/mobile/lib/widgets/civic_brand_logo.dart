import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// CivicConnect brand mark combining smart-city architecture with civic location focus.
class CivicConnectLogo extends StatelessWidget {
  const CivicConnectLogo({
    super.key,
    this.size = 42,
    this.showWordmark = true,
    this.subtitle,
  });

  final double size;
  final bool showWordmark;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.lightBlueGrey,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: AppColors.teal.withValues(alpha: 0.16),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.location_city_rounded,
            size: size * 0.56,
            color: AppColors.navy,
          ),
          Positioned(
            right: size * 0.12,
            bottom: size * 0.14,
            child: Container(
              padding: EdgeInsets.all(size * 0.04),
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_on_rounded,
                size: size * 0.28,
                color: AppColors.teal,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                  children: [
                    TextSpan(
                      text: 'Civic',
                      style: TextStyle(color: AppColors.navy),
                    ),
                    TextSpan(
                      text: 'Connect',
                      style: TextStyle(color: AppColors.teal),
                    ),
                  ],
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondaryGrey,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
