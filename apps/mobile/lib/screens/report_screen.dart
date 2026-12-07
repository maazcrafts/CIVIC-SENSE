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

/// Step 1 of the citizen issue-reporting flow.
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
        setState(() => _draft.category = normalized);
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
      MaterialPageRoute(builder: (_) => PhotoUploadScreen(draft: _draft)),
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
    if (selected != null) setState(() => _draft.location = selected);
    else setState(() {});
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
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tealTint,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.campaign_rounded,
                                  size: 14, color: AppColors.teal),
                              SizedBox(width: 6),
                              Text(
                                'CITIZEN SERVICES',
                                style: TextStyle(
                                  color: AppColors.teal,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Report an Issue',
                          style: AppTextStyles.displayTitle,
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Help us make your neighbourhood better. Share the details and we’ll route it to the right team.',
                          style: AppTextStyles.subtitle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.navyTint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.assignment_add,
                      color: AppColors.navy,
                      size: 25,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CivicCard(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                backgroundColor: AppColors.surfaceSoft,
                showShadow: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.route_rounded,
                            size: 17, color: AppColors.teal),
                        SizedBox(width: 7),
                        Text(
                          'YOUR REPORTING JOURNEY',
                          style: TextStyle(
                            color: AppColors.secondaryGrey,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const ReportStepIndicator(currentStep: 1),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SectionHeading(
                number: '01',
                title: 'Issue information',
                subtitle: 'Tell us what needs attention.',
                icon: Icons.edit_note_rounded,
              ),
              const SizedBox(height: 12),
              CivicCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Issue title', required: true),
                    const SizedBox(height: 7),
                    TextFormField(
                      key: const Key('report_title_field'),
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      maxLength: 80,
                      onChanged: (value) => _draft.title = value,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Large pothole near the bus stop',
                        counterText: '',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return 'Please enter an issue title';
                        if (trimmed.length < 5) {
                          return 'Title must be at least 5 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 17),
                    const _FieldLabel('Issue category', required: true),
                    const SizedBox(height: 7),
                    DropdownButtonFormField<String>(
                      key: const Key('report_category_dropdown'),
                      initialValue: _draft.category,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      decoration: InputDecoration(
                        hintText: 'Choose the type of issue',
                        prefixIcon: Icon(
                          _categoryIcon(_draft.category),
                          color: AppColors.teal,
                        ),
                      ),
                      items: ReportCategories.all.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Row(
                            children: [
                              Icon(_categoryIcon(category),
                                  size: 19, color: AppColors.teal),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(category,
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _draft.category = value),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please select a category';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 17),
                    const _FieldLabel('How urgent is this?', required: true),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose the level that best describes the impact.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 10),
                    _PrioritySelector(
                      selected: _draft.priority,
                      onChanged: (priority) =>
                          setState(() => _draft.priority = priority),
                    ),
                    const SizedBox(height: 18),
                    const _FieldLabel('Description', required: true),
                    const SizedBox(height: 7),
                    TextFormField(
                      key: const Key('report_description_field'),
                      controller: _descriptionController,
                      minLines: 4,
                      maxLines: 6,
                      maxLength: 400,
                      onChanged: (value) => _draft.description = value,
                      decoration: const InputDecoration(
                        hintText:
                            'Describe the problem, where it is happening, and how it affects people...',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return 'Please describe the issue';
                        if (trimmed.length < 15) {
                          return 'Please enter at least 15 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 2),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline_rounded,
                            size: 15, color: AppColors.amber),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Tip: Mention a nearby landmark to help the response team find the issue faster.',
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SectionHeading(
                number: '02',
                title: 'Evidence & location',
                subtitle: 'Add a photo and pinpoint where it happened.',
                icon: Icons.add_a_photo_outlined,
              ),
              const SizedBox(height: 12),
              CivicCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _AttachmentTile(
                      icon: Icons.photo_camera_back_rounded,
                      title: _draft.photo == null
                          ? 'Add a photograph'
                          : 'Photo attached',
                      subtitle: _draft.photo == null
                          ? 'Show the issue clearly · JPG, PNG or WebP'
                          : _draft.photo!.name,
                      hasValue: _draft.photo != null,
                      buttonLabel:
                          _draft.photo == null ? 'Add photo' : 'Change',
                      onPressed: _openPhotoUpload,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    _AttachmentTile(
                      icon: Icons.location_on_rounded,
                      title: _draft.location == null
                          ? 'Confirm issue location'
                          : 'Location added',
                      subtitle: _draft.location == null
                          ? 'Use GPS or select a point on the map'
                          : _draft.location!.address,
                      hasValue: _draft.location != null,
                      buttonLabel:
                          _draft.location == null ? 'Add location' : 'Change',
                      onPressed: _openLocationSelection,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.navyTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.verified_user_outlined,
                        color: AppColors.navy, size: 19),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your report is linked to your account. Your contact details are not displayed publicly.',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              CivicPrimaryButton(
                label: 'Continue to review',
                icon: Icons.arrow_forward_rounded,
                height: 56,
                onPressed: _onContinue,
              ),
              if (widget.onBackToHome != null) ...[
                const SizedBox(height: 10),
                CivicSecondaryButton(
                  label: 'Save and return home',
                  icon: Icons.home_outlined,
                  onPressed: widget.onBackToHome,
                ),
              ],
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'You can review all details before submitting.',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _categoryIcon(String? category) {
  switch (category) {
    case ReportCategories.roadsAndPotholes:
      return Icons.construction_rounded;
    case ReportCategories.garbageAndSanitation:
      return Icons.delete_sweep_rounded;
    case ReportCategories.waterSupply:
      return Icons.water_drop_rounded;
    case ReportCategories.drainage:
      return Icons.waves_rounded;
    case ReportCategories.streetlights:
      return Icons.lightbulb_outline_rounded;
    case ReportCategories.publicInfrastructure:
      return Icons.account_balance_rounded;
    case ReportCategories.other:
      return Icons.more_horiz_rounded;
    default:
      return Icons.category_outlined;
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String number;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.tealTint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.teal, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.sectionTitle),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTextStyles.caption),
            ],
          ),
        ),
        Text(
          number,
          style: const TextStyle(
            color: AppColors.teal,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: Color(0xFFB42318),
              fontWeight: FontWeight.w800,
            ),
          ),
      ],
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
        final itemWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: IssuePriority.values.map((priority) {
            final isSelected = priority == selected;
            final color = switch (priority) {
              IssuePriority.low => const Color(0xFF667085),
              IssuePriority.medium => AppColors.teal,
              IssuePriority.high => const Color(0xFFD58A19),
              IssuePriority.critical => const Color(0xFFB42318),
            };
            final icon = switch (priority) {
              IssuePriority.low => Icons.keyboard_arrow_down_rounded,
              IssuePriority.medium => Icons.remove_rounded,
              IssuePriority.high => Icons.keyboard_arrow_up_rounded,
              IssuePriority.critical => Icons.priority_high_rounded,
            };
            return SizedBox(
              width: itemWidth,
              child: Material(
                color: isSelected ? color.withValues(alpha: 0.09) : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: () => onChanged(priority),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isSelected ? color : AppColors.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, color: color, size: 19),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            priority.label,
                            style: TextStyle(
                              color: AppColors.navy,
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(Icons.check_circle_rounded,
                              color: color, size: 16),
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
    final accent = hasValue ? AppColors.resolvedGreen : AppColors.teal;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: hasValue ? AppColors.resolvedTint : AppColors.tealTint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            hasValue ? Icons.check_circle_rounded : icon,
            color: accent,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.bodyMedium),
              const SizedBox(height: 3),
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
        OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.teal,
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            side: BorderSide(color: AppColors.teal.withValues(alpha: 0.35)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          child: Text(buttonLabel),
        ),
      ],
    );
  }
}
