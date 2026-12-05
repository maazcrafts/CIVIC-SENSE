import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/complaint_models.dart';
import 'complaint_details_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'my_complaints_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'report_screen.dart';

/// Root authenticated shell hosting the persistent 5-tab bottom navigation bar
/// while preserving each tab's state and handling Android back navigation.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.initialProfile,
    this.initialIndex = 0,
  });

  final Map<String, dynamic>? initialProfile;
  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _selectedIndex;
  String? _selectedReportCategory;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, 4);
  }

  void _selectTab(int index, {String? reportCategory}) {
    if (index == _selectedIndex && reportCategory == null) return;
    setState(() {
      _selectedIndex = index;
      if (reportCategory != null) {
        _selectedReportCategory = reportCategory;
      }
    });
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  void _openComplaintDetails(ComplaintItem complaint) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComplaintDetailsScreen(complaint: complaint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      CivicHomeScreen(
        onReportIssue: () => _selectTab(1),
        onCategorySelected: (category) =>
            _selectTab(1, reportCategory: category.title),
        onOpenNotifications: _openNotifications,
        onViewAllComplaints: () => _selectTab(3),
        onExploreNearby: () => _selectTab(2),
        onOpenComplaintDetails: _openComplaintDetails,
      ),
      ReportScreen(
        selectedCategoryTitle: _selectedReportCategory,
        onBackToHome: () => _selectTab(0),
        onTrackComplaint: _openComplaintDetails,
      ),
      ExploreScreen(
        onOpenComplaintDetails: _openComplaintDetails,
      ),
      MyComplaintsScreen(
        onOpenComplaintDetails: _openComplaintDetails,
      ),
      ProfileScreen(
        initialProfile: widget.initialProfile,
      ),
    ];

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: IndexedStack(
          index: _selectedIndex,
          children: List.generate(
            pages.length,
            (index) => _TabTransitionWrapper(
              isActive: _selectedIndex == index,
              child: pages[index],
            ),
          ),
        ),
        bottomNavigationBar: _CivicBottomNavBar(
          selectedIndex: _selectedIndex,
          onSelect: _selectTab,
        ),
      ),
    );
  }
}

class _TabTransitionWrapper extends StatelessWidget {
  const _TabTransitionWrapper({
    required this.isActive,
    required this.child,
  });

  final bool isActive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !isActive,
      child: AnimatedOpacity(
        opacity: isActive ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}

class _NavItemSpec {
  const _NavItemSpec({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _CivicBottomNavBar extends StatelessWidget {
  const _CivicBottomNavBar({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const List<_NavItemSpec> _items = [
    _NavItemSpec(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavItemSpec(
      label: 'Report',
      icon: Icons.add_circle_outline_rounded,
      activeIcon: Icons.add_circle_rounded,
    ),
    _NavItemSpec(
      label: 'Explore',
      icon: Icons.map_outlined,
      activeIcon: Icons.map_rounded,
    ),
    _NavItemSpec(
      label: 'My Complaints',
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
    ),
    _NavItemSpec(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isSelected = index == selectedIndex;
              final color =
                  isSelected ? AppColors.teal : AppColors.secondaryGrey;

              return Expanded(
                child: Semantics(
                  selected: isSelected,
                  button: true,
                  label: item.label,
                  child: InkWell(
                    onTap: () => onSelect(index),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 6,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.lightBlueGrey
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 22,
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: color,
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
