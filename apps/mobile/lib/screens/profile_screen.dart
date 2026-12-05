import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../main.dart' show LoginScreen;
import '../services/auth_service.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';

/// Placeholder screen for the Profile tab showing citizen account summary and settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.initialProfile});

  final Map<String, dynamic>? initialProfile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not complete logout. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileName =
        (widget.initialProfile?['full_name'] as String?)?.trim();
    final displayName = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (AuthService.currentUserDisplayName ?? 'Citizen Member');
    final profileEmail = (widget.initialProfile?['email'] as String?)?.trim();
    final displayEmail = (profileEmail != null && profileEmail.isNotEmpty)
        ? profileEmail
        : (AuthService.currentUserEmail ?? 'citizen@civicconnect.gov');

    return SafeArea(
      child: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profile', style: AppTextStyles.displayTitle),
            const SizedBox(height: 6),
            const Text(
              'Manage your citizen identity, ward details, and notification preferences.',
              style: AppTextStyles.subtitle,
            ),
            const SizedBox(height: 20),
            CivicCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.lightBlueGrey,
                    child: Icon(
                      Icons.person_rounded,
                      size: 30,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName, style: AppTextStyles.sectionTitle),
                        const SizedBox(height: 2),
                        Text(
                          displayEmail,
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tealTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Verified Citizen',
                            style: TextStyle(
                              color: AppColors.teal,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CivicCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.location_city_outlined,
                    title: 'Saved Ward & Neighbourhood',
                    subtitle: 'Profile preferences coming in Stage 4',
                    onTap: () => _showComingSoon(context, 'Saved locations'),
                  ),
                  const Divider(),
                  _ProfileTile(
                    icon: Icons.notifications_outlined,
                    title: 'Notification Preferences',
                    subtitle: 'SMS & push alerts configuration',
                    onTap: () =>
                        _showComingSoon(context, 'Notification preferences'),
                  ),
                  const Divider(),
                  _ProfileTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Civic Helpline & FAQ',
                    subtitle: 'Municipal support directory',
                    onTap: () => _showComingSoon(context, 'Civic helpline'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            CivicSecondaryButton(
              label: _signingOut ? 'Signing out...' : 'Log Out',
              icon: Icons.logout_rounded,
              onPressed: _signingOut ? null : _signOut,
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label will be available in a future stage.')),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.lightBlueGrey,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.teal, size: 20),
      ),
      title: Text(title, style: AppTextStyles.bodyMedium),
      subtitle: Text(subtitle, style: AppTextStyles.caption),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.secondaryGrey,
      ),
    );
  }
}
