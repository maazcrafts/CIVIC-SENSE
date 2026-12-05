import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Compact 4-step progress header used across the Stage 2 issue reporting flow.
class ReportStepIndicator extends StatelessWidget {
  const ReportStepIndicator({
    super.key,
    required this.currentStep,
  });

  /// 1-based index: 1=Details, 2=Photo, 3=Location, 4=AI Review.
  final int currentStep;

  static const List<String> _labels = [
    'Details',
    'Photo',
    'Location',
    'AI Review',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.lightBlueGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(_labels.length, (index) {
          final stepNum = index + 1;
          final isCurrent = stepNum == currentStep;
          final isCompleted = stepNum < currentStep;

          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent || isCompleted
                              ? AppColors.teal
                              : AppColors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCurrent || isCompleted
                                ? AppColors.teal
                                : AppColors.border,
                          ),
                        ),
                        child: isCompleted
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppColors.white,
                              )
                            : Text(
                                '$stepNum',
                                style: TextStyle(
                                  color: isCurrent
                                      ? AppColors.white
                                      : AppColors.secondaryGrey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _labels[index],
                          maxLines: 1,
                          style: TextStyle(
                            color: isCurrent
                                ? AppColors.navy
                                : isCompleted
                                    ? AppColors.teal
                                    : AppColors.secondaryGrey,
                            fontSize: 11,
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (index < _labels.length - 1)
                  Container(
                    width: 12,
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    color: isCompleted ? AppColors.teal : AppColors.border,
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
