import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../data/civic_issue_repository.dart';
import '../models/complaint_models.dart';
import '../models/report_draft.dart';
import '../services/civic_api_service.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';
import '../widgets/report_step_indicator.dart';
import '../widgets/status_badge.dart';
import 'submission_success_screen.dart';

/// Step 4 of the reporting flow: frontend-only simulated AI pre-check before submission.
class AiReviewScreen extends StatefulWidget {
  const AiReviewScreen({
    super.key,
    required this.draft,
    this.onSubmissionComplete,
    this.onTrackComplaint,
  });

  final ReportDraft draft;
  final VoidCallback? onSubmissionComplete;
  final ValueChanged<ComplaintItem>? onTrackComplaint;

  @override
  State<AiReviewScreen> createState() => _AiReviewScreenState();
}

class _AiReviewScreenState extends State<AiReviewScreen> {
  late AiReviewResult _aiResult;
  bool _appliedSuggestions = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _aiResult = LocalCivicIssueRepository.instance.simulateAiReview(widget.draft);
  }

  void _applyAiSuggestions() {
    setState(() {
      widget.draft.category = _aiResult.suggestedCategory;
      widget.draft.priority = _aiResult.suggestedPriority;
      _appliedSuggestions = true;
    });
  }

  Future<void> _submitComplaint() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      // Success is shown only after the authenticated API confirms the database commit.
      final submitted = await CivicApiService.instance.submitComplaint(widget.draft);
      LocalCivicIssueRepository.instance.recordServerComplaint(submitted);
      widget.onSubmissionComplete?.call();
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => SubmissionSuccessScreen(
            complaint: submitted,
            onTrackComplaint: widget.onTrackComplaint,
          ),
        ),
        (route) => route.isFirst,
      );
    } on CivicApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final similar = _aiResult.similarComplaint;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('AI Pre-Submission Review'),
        leading: IconButton(
          tooltip: 'Go Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ReportStepIndicator(currentStep: 4),
              const SizedBox(height: 18),
              const Text(
                'Review Your Issue Report',
                style: AppTextStyles.headline,
              ),
              const SizedBox(height: 6),
              CivicCard(
                backgroundColor: AppColors.lightBlueGrey,
                borderColor: AppColors.teal.withValues(alpha: 0.2),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                showShadow: false,
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 18,
                      color: AppColors.teal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Frontend AI Simulation Preview — sample routing & duplicate suggestions are generated locally.',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _CitizenDraftSummaryCard(draft: draft),
              const SizedBox(height: 16),
              CivicCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.tealTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.psychology_alt_outlined,
                            color: AppColors.teal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Simulated AI Suggestions',
                                style: AppTextStyles.sectionTitle,
                              ),
                              Text(
                                'Sample automated triage preview',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _SuggestionRow(
                      label: 'Suggested issue category',
                      value: _aiResult.suggestedCategory,
                      icon: Icons.category_outlined,
                    ),
                    const SizedBox(height: 10),
                    _SuggestionRow(
                      label: 'Suggested department',
                      value: _aiResult.suggestedDepartment,
                      icon: Icons.account_balance_outlined,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.flag_outlined,
                          size: 17,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Suggested priority',
                            style: AppTextStyles.caption,
                          ),
                        ),
                        PriorityBadge(priority: _aiResult.suggestedPriority),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _aiResult.confidenceNote,
                      style: AppTextStyles.caption,
                    ),
                    if (!_appliedSuggestions &&
                        (_aiResult.suggestedCategory != draft.category ||
                            _aiResult.suggestedPriority != draft.priority)) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _applyAiSuggestions,
                          icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                          label: const Text('Apply suggested category & priority'),
                        ),
                      ),
                    ] else if (_appliedSuggestions) ...[
                      const SizedBox(height: 10),
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: AppColors.teal,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Suggested category & priority applied',
                            style: TextStyle(
                              color: AppColors.teal,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              CivicCard(
                backgroundColor: _aiResult.possibleDuplicate
                    ? AppColors.amberTint
                    : AppColors.surfaceSoft,
                borderColor: _aiResult.possibleDuplicate
                    ? AppColors.amber.withValues(alpha: 0.45)
                    : AppColors.border,
                showShadow: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _aiResult.possibleDuplicate
                              ? Icons.content_copy_rounded
                              : Icons.verified_outlined,
                          size: 20,
                          color: _aiResult.possibleDuplicate
                              ? const Color(0xFFB37416)
                              : AppColors.teal,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Possible duplicate complaint',
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _aiResult.possibleDuplicate
                                ? 'Match Found'
                                : 'Low Risk',
                            style: TextStyle(
                              color: _aiResult.possibleDuplicate
                                  ? const Color(0xFFB37416)
                                  : AppColors.teal,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (similar != null) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Similar existing complaint',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  similar.id,
                                  style: const TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Spacer(),
                                StatusBadge(status: similar.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              similar.title,
                              style: AppTextStyles.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              similar.location,
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: CivicSecondaryButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CivicSecondaryButton(
                      label: 'Go Back',
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CivicPrimaryButton(
                label: 'Submit Complaint',
                icon: Icons.send_rounded,
                onPressed: _isSubmitting ? null : _submitComplaint,
                loading: _isSubmitting,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CitizenDraftSummaryCard extends StatelessWidget {
  const _CitizenDraftSummaryCard({required this.draft});

  final ReportDraft draft;

  @override
  Widget build(BuildContext context) {
    return CivicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your Complaint Summary',
                  style: AppTextStyles.sectionTitle,
                ),
              ),
              PriorityBadge(priority: draft.priority),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            draft.title.trim().isEmpty ? 'Untitled Issue' : draft.title.trim(),
            style: AppTextStyles.cardTitle,
          ),
          const SizedBox(height: 6),
          Text(
            draft.description.trim(),
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 12),
          _SuggestionRow(
            label: 'Category',
            value: draft.category ?? ReportCategories.other,
            icon: Icons.label_outline_rounded,
          ),
          const SizedBox(height: 8),
          _SuggestionRow(
            label: 'Location',
            value: draft.location?.address ?? 'Not specified',
            icon: Icons.location_on_outlined,
          ),
          if (draft.photo != null) ...[
            const SizedBox(height: 8),
            _SuggestionRow(
              label: 'Photograph',
              value: draft.photo!.name,
              icon: Icons.photo_outlined,
            ),
          ],
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.teal),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(value, style: AppTextStyles.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
