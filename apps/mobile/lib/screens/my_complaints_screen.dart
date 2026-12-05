import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../data/civic_issue_repository.dart';
import '../data/sample_home_data.dart';
import '../models/complaint_models.dart';
import '../widgets/civic_card.dart';
import '../widgets/status_badge.dart';

/// My Complaints screen - complaint management and tracking.
class MyComplaintsScreen extends StatefulWidget {
  const MyComplaintsScreen({
    super.key,
    required this.onOpenComplaintDetails,
  });

  final ValueChanged<ComplaintItem> onOpenComplaintDetails;

  @override
  State<MyComplaintsScreen> createState() => _MyComplaintsScreenState();
}

class _MyComplaintsScreenState extends State<MyComplaintsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';

  static const List<String> _filters = [
    'All',
    'Submitted',
    'Under Review',
    'Assigned',
    'In Progress',
    'Resolved',
    'Reopened',
  ];

  @override
  Widget build(BuildContext context) {
    final allComplaints = List<ComplaintItem>.from(LocalCivicIssueRepository.instance.myComplaints);

    final filteredComplaints = allComplaints.where((complaint) {
      // Filter by status
      if (_selectedFilter != 'All') {
        if (complaint.status.label != _selectedFilter) {
          return false;
        }
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final lowerQuery = _searchQuery.toLowerCase();
        if (!complaint.title.toLowerCase().contains(lowerQuery) &&
            !complaint.category.toLowerCase().contains(lowerQuery) &&
            !complaint.location.toLowerCase().contains(lowerQuery)) {
          return false;
        }
      }

      return true;
    }).toList();

    return Scaffold(
      appBar: _buildAppBar(),
      body: ListenableBuilder(
        listenable: LocalCivicIssueRepository.instance,
        builder: (context, _) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: AppSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildSearchBar(),
                  const SizedBox(height: 16),
                  _buildFilterChips(),
                  const SizedBox(height: 16),
                  if (filteredComplaints.isEmpty)
                    _buildEmptyState()
                  else
                    ...filteredComplaints.map(
                      (complaint) => _buildComplaintCard(complaint),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text('My Complaints'),
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.navy,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        'My Complaints',
        style: AppTextStyles.displayTitle,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextField(
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search complaints...',
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.secondaryGrey),
          filled: true,
          fillColor: AppColors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            borderSide: BorderSide(color: AppColors.teal, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: _filters.map((filter) {
          final selected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) =>
                  setState(() => _selectedFilter = filter),
              selectedColor: AppColors.teal,
              backgroundColor: AppColors.lightBlueGrey,
              labelStyle: TextStyle(
                color: selected ? AppColors.white : AppColors.navy,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              side: BorderSide.none,
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return CivicCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Text(
            'No complaints match this filter.',
            style: AppTextStyles.subtitle,
          ),
        ),
      ),
    );
  }

  Widget _buildComplaintCard(ComplaintItem complaint) {
    return CivicCard(
      onTap: () => widget.onOpenComplaintDetails(complaint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  complaint.id,
                  style: const TextStyle(
                    color: AppColors.teal,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: complaint.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(complaint.title, style: AppTextStyles.cardTitle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.category_outlined,
                    size: 14,
                    color: AppColors.secondaryGrey,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      complaint.category,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: AppColors.secondaryGrey,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    complaint.date,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppColors.teal,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  complaint.location,
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
