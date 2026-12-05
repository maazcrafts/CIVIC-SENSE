import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../data/sample_home_data.dart';
import '../models/complaint_models.dart';
import '../widgets/status_badge.dart';
import '../widgets/civic_card.dart';

/// Explore Nearby Issues screen with map-style interface and list view switching.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.onOpenComplaintDetails,
  });

  final ValueChanged<ComplaintItem> onOpenComplaintDetails;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  bool _isMapView = true;
  String _searchQuery = '';
  Set<String> _selectedCategories = {};

  @override
  Widget build(BuildContext context) {
    final allComplaints = <ComplaintItem>[
      ...SampleHomeData.nearbyIssues,
      ...SampleHomeData.myComplaints,
    ];

    final filteredComplaints = allComplaints.where((complaint) {
      // Category filter
      if (_selectedCategories.isNotEmpty) {
        final complaintCategory = complaint.category;
        if (!_selectedCategories.any((cat) => _matchesCategory(complaintCategory, cat))) {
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
      body: Column(
        children: [
          _buildSearchBar(),
          const SizedBox(height: 12),
          _buildCategoryFilters(),
          const SizedBox(height: 20),
          Expanded(
            child: _isMapView ? _buildMapView(filteredComplaints) : _buildListView(filteredComplaints),
          ),
        ],
      ),
      bottomNavigationBar: _buildViewToggle(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text('Explore Nearby Issues'),
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.navy,
      elevation: 0,
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: TextField(
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search civic issues...',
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

  Widget _buildCategoryFilters() {
    final allCategories = <String>{
      'Roads and Potholes',
      'Garbage',
      'Water Supply',
      'Streetlights',
      'Drainage',
      'Public Infrastructure',
    };

    return Padding(
      padding: AppSpacing.screenPadding,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: allCategories.map((category) {
            final isSelected = _selectedCategories.contains(category);
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(category),
                selected: isSelected,
                onSelected: (_) => setState(() {
                  if (isSelected) {
                    _selectedCategories.remove(category);
                  } else {
                    _selectedCategories.add(category);
                  }
                }),
                selectedColor: AppColors.teal,
                backgroundColor: AppColors.lightBlueGrey,
                labelStyle: TextStyle(
                  color: isSelected ? AppColors.white : AppColors.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                side: BorderSide.none,
                showCheckmark: false,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  List<Widget> _buildComplaintCards(List<ComplaintItem> complaints) {
    return complaints.map((complaint) => _buildComplaintCard(complaint)).toList();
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
                  complaint.title,
                  style: AppTextStyles.cardTitle,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: complaint.status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: AppColors.teal,
              ),
              const SizedBox(width: 4),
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

  Widget _buildMapView(List<ComplaintItem> complaints) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMapPlaceholder(),
          const SizedBox(height: 24),
          Text(
            'Active Nearby Reports (${complaints.length})',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 12),
          ..._buildComplaintCards(complaints),
        ],
      ),
    );
  }

  Widget _buildListView(List<ComplaintItem> complaints) {
    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'List View',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: 8),
          ..._buildComplaintCards(complaints),
        ],
      ),
    );
  }

  Widget _buildMapPlaceholder() {
    return CivicCard(
      backgroundColor: AppColors.lightBlueGrey,
      borderColor: AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.map_outlined,
                  size: 96,
                  color: AppColors.teal.withValues(alpha: 0.25),
                ),
                const Positioned(
                  top: 40,
                  left: 56,
                  child: _MapPin(color: AppColors.amber),
                ),
                const Positioned(
                  bottom: 40,
                  right: 60,
                  child: _MapPin(color: AppColors.teal),
                ),
                Positioned(
                  bottom: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Interactive Map View',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Switch to List View',
            style: AppTextStyles.cardTitle,
          ),
          const SizedBox(height: 4),
          const Text(
            'View complaints as a list with details and filters.',
            style: AppTextStyles.subtitle,
          ),
        ],
      ),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ViewToggleButton(
            isActive: _isMapView,
            label: 'Map',
            onTap: () => setState(() => _isMapView = true),
          ),
          _ViewToggleButton(
            isActive: !_isMapView,
            label: 'List',
            onTap: () => setState(() => _isMapView = false),
          ),
        ],
      ),
    );
  }
}

class _ViewToggleButton extends StatelessWidget {
  const _ViewToggleButton({
    required this.isActive,
    required this.label,
    required this.onTap,
  });

  final bool isActive;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg = isActive ? AppColors.teal : AppColors.white;
    final Color borderColor = isActive ? AppColors.teal : AppColors.border;
    final Color fg = isActive ? AppColors.white : AppColors.navy;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border(
              left: BorderSide(color: borderColor),
            ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: const BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(Icons.location_on_rounded, color: color, size: 22),
    );
  }
}

bool _matchesCategory(String complaintCategory, String filterCategory) {
  return complaintCategory.toLowerCase().contains(filterCategory.toLowerCase());
}