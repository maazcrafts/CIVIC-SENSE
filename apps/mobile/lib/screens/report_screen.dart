import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../models/complaint_models.dart';
import '../models/report_draft.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import '../widgets/report_step_indicator.dart';
import 'ai_review_screen.dart';
import 'location_selection_screen.dart';
import 'photo_upload_screen.dart';

/// Step 1 of the Stage 2 civic issue reporting flow.
class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    this.selectedCategoryTitle,
    this.onBackToHome,
    this.onTrackComplaint,
  });

  final String? selectedCategoryTitle;
  final VoidCallback? onBackToHome;
  final ValueChanged<ComplaintItem>? onTrackComplaint;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  late ReportDraft _draft;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _draft = ReportDraft(
      category: ReportCategories.normalize(widget.selectedCategoryTitle),
    );
  }

  @override
  void didUpdateWidget(covariant ReportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCategoryTitle != oldWidget.selectedCategoryTitle &&
        widget.selectedCategoryTitle != null) {
      final normalized =
          ReportCategories.normalize(widget.selectedCategoryTitle);
      if (normalized != null && normalized != _draft.category) {
        setState(() {
          _draft.category = normalized;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _syncDraftFromControllers() {
    _draft.title = _titleController.text;
    _draft.description = _descriptionController.text;
  }

  void _resetAfterSubmission() {
    if (!mounted) return;
    setState(() {
      _draft.clear();
      _titleController.clear();
      _descriptionController.clear();
      _autovalidateMode = AutovalidateMode.disabled;
    });
    widget.onBackToHome?.call();
  }

  Future<void> _openPhotoUpload() async {
    _syncDraftFromControllers();
    final outcome = await Navigator.of(context).push<PhotoSelectionOutcome>(
      MaterialPageRoute(
        builder: (_) => PhotoUploadScreen(draft: _draft),
      ),
    );
    if (!mounted) return;
    if (outcome != null) {
      setState(() {
        _draft.photo = outcome.photo;
        _draft.visitedPhotoStep = true;
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _openLocationSelection() async {
    _syncDraftFromControllers();
    final selected = await Navigator.of(context).push<ReportLocation>(
      MaterialPageRoute(
        builder: (_) => LocationSelectionScreen(draft: _draft),
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() {
        _draft.location = selected;
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _onContinue() async {
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    _syncDraftFromControllers();

    if (!_draft.visitedPhotoStep && _draft.photo == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PhotoUploadScreen(
            draft: _draft,
            continueToLocation: true,
            onSubmissionComplete: _resetAfterSubmission,
            onTrackComplaint: widget.onTrackComplaint,
          ),
        ),
      );
      if (mounted) setState(() {});
      return;
    }

    if (_draft.location == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LocationSelectionScreen(
            draft: _draft,
            continueToReview: true,
            onSubmissionComplete: _resetAfterSubmission,
            onTrackComplaint: widget.onTrackComplaint,
          ),
        ),
      );
      if (mounted) setState(() {});
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiReviewScreen(
          draft: _draft,
          onSubmissionComplete: _resetAfterSubmission,
          onTrackComplaint: widget.onTrackComplaint,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Report an Issue', style: AppTextStyles.displayTitle),
              const SizedBox(height: 6),
              const Text(
                'Provide accurate details so municipal teams can resolve your civic concern quickly.',
                style: AppTextStyles.subtitle,
              ),
              const SizedBox(height: 16),
              const ReportStepIndicator(currentStep: 1),
              const SizedBox(height: 20),
              CivicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Issue Title'),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('report_title_field'),
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      maxLength: 80,
                      onChanged: (value) => _draft.title = value,
                      decoration: const InputDecoration(
                        hintText: 'e.g., Deep pothole near bus stop junction',
                        counterText: '',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Please enter an issue title';
                        }
                        if (trimmed.length < 5) {
                          return 'Title must be at least 5 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Category'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: const Key('report_category_dropdown'),
                      initialValue: _draft.category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        hintText: 'Select issue category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: ReportCategories.all
                          .map(
                            (category) => DropdownMenuItem<String>(
                              value: category,
                              child: Text(
                                category,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _draft.category = value);
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please select a category';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Priority'),
                    const SizedBox(height: 8),
                    _PrioritySelector(
                      selected: _draft.priority,
                      onChanged: (priority) {
                        setState(() => _draft.priority = priority);
                      },
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Issue Description'),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('report_description_field'),
                      controller: _descriptionController,
                      minLines: 4,
                      maxLines: 6,
                      maxLength: 400,
                      onChanged: (value) => _draft.description = value,
                      decoration: const InputDecoration(
                        hintText:
                            'Describe what happened, visible hazards, and nearby landmarks...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Please describe the issue';
                        }
                        if (trimmed.length < 15) {
                          return 'Please enter at least 15 characters';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              CivicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Evidence & Pinpoint Location',
                      style: AppTextStyles.sectionTitle,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Attach a photograph and confirm the exact street location.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 14),
                    _AttachmentTile(
                      icon: Icons.add_a_photo_outlined,
                      title: _draft.photo == null
                          ? 'Photograph'
                          : 'Photograph Attached',
                      subtitle: _draft.photo == null
                          ? 'Capture a photo or upload from gallery'
                          : _draft.photo!.name,
                      hasValue: _draft.photo != null,
                      buttonLabel: _draft.photo == null
                          ? 'Add Photograph'
                          : 'Change Photo',
                      onPressed: _openPhotoUpload,
                    ),
                    const SizedBox(height: 12),
                    _AttachmentTile(
                      icon: Icons.add_location_alt_outlined,
                      title: _draft.location == null
                          ? 'Location'
                          : 'Location Selected',
                      subtitle: _draft.location == null
                          ? 'Pin on map, search address, or use GPS'
                          : _draft.location!.address,
                      hasValue: _draft.location != null,
                      buttonLabel: _draft.location == null
                          ? 'Add Location'
                          : 'Change Location',
                      onPressed: _openLocationSelection,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              CivicPrimaryButton(
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: _onContinue,
              ),
              if (widget.onBackToHome != null) ...[
                const SizedBox(height: 10),
                CivicSecondaryButton(
                  label: 'Back to Home',
                  icon: Icons.home_outlined,
                  onPressed: widget.onBackToHome,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.navy,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  const _PrioritySelector({
    required this.selected,
    required this.onChanged,
  });

  final IssuePriority selected;
  final ValueChanged<IssuePriority> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: IssuePriority.values.map((priority) {
            final isSelected = priority == selected;
            final accentColor = switch (priority) {
              IssuePriority.low => AppColors.secondaryGrey,
              IssuePriority.medium => AppColors.teal,
              IssuePriority.high => AppColors.amber,
              IssuePriority.critical => const Color(0xFFB42318),
            };
            return SizedBox(
              width: itemWidth,
              child: Material(
                color: isSelected
                    ? accentColor.withValues(alpha: 0.12)
                    : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(priority),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? accentColor : AppColors.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: accentColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            priority.label,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.navy
                                  : AppColors.charcoal,
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.hasValue,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool hasValue;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasValue ? AppColors.tealTint : AppColors.lightBlueGrey,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasValue
              ? AppColors.teal.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.teal, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.teal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: AppColors.teal.withValues(alpha: 0.35),
                ),
              ),
            ),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}
