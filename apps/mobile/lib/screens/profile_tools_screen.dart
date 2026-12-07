import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../widgets/civic_buttons.dart';
import '../widgets/civic_card.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.profile});

  final Map<String, dynamic>? profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile?['full_name']?.toString() ?? 'Citizen Member');
    _email = TextEditingController(text: widget.profile?['email']?.toString() ?? 'citizen@civicconnect.gov');
    _phone = TextEditingController(text: widget.profile?['phone']?.toString() ?? '');
    _address = TextEditingController(text: widget.profile?['address']?.toString() ?? 'Sector 17, Vashi, Navi Mumbai');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: AppColors.lightBlueGrey,
                  child: Icon(Icons.person_rounded, size: 42, color: AppColors.teal),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile photo upload will be available in a future update.')),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Change photo'),
                ),
              ),
              const SizedBox(height: 16),
              _field('Full name', _name, validator: _required, icon: Icons.person_outline),
              _field(
                'Email address',
                _email,
                validator: (value) {
                  if (value == null || !RegExp(r'^[^@]+@[^@]+\\.[^@]+$').hasMatch(value.trim())) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
                keyboardType: TextInputType.emailAddress,
                icon: Icons.email_outlined,
              ),
              _field(
                'Mobile number',
                _phone,
                validator: (value) {
                  if (value == null || !RegExp(r'^\\+?[0-9 ]{10,14}$').hasMatch(value.trim())) {
                    return 'Enter a valid mobile number';
                  }
                  return null;
                },
                keyboardType: TextInputType.phone,
                icon: Icons.phone_outlined,
              ),
              _field('Address / neighbourhood', _address, validator: _required, icon: Icons.location_on_outlined),
              const SizedBox(height: 12),
              CivicCivicPrimaryButton(
                label: 'Save Changes',
                icon: Icons.check_rounded,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  Navigator.of(context).pop({
                    'full_name': _name.text.trim(),
                    'email': _email.text.trim(),
                    'phone': _phone.text.trim(),
                    'address': _address.text.trim(),
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    required String? Function(String?) validator,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.teal),
          filled: true,
          fillColor: AppColors.surfaceSoft,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class CivicSettingsScreen extends StatefulWidget {
  const CivicSettingsScreen({super.key});

  @override
  State<CivicSettingsScreen> createState() => _CivicSettingsScreenState();
}

class _CivicSettingsScreenState extends State<CivicSettingsScreen> {
  bool _push = true;
  bool _email = true;
  bool _sms = false;
  bool _location = true;
  String _language = 'English';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const Text('Preferences', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          CivicCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: AppColors.teal),
                  title: const Text('Language'),
                  subtitle: Text(_language),
                  trailing: DropdownButton<String>(
                    value: _language,
                    underline: const SizedBox.shrink(),
                    items: const ['English', 'हिन्दी', 'मराठी']
                        .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                        .toList(),
                    onChanged: (value) => setState(() => _language = value ?? _language),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _push,
                  onChanged: (value) => setState(() => _push = value),
                  activeColor: AppColors.teal,
                  title: const Text('Push notifications'),
                  subtitle: const Text('Complaint status and service updates'),
                ),
                SwitchListTile(
                  value: _email,
                  onChanged: (value) => setState(() => _email = value),
                  activeColor: AppColors.teal,
                  title: const Text('Email notifications'),
                ),
                SwitchListTile(
                  value: _sms,
                  onChanged: (value) => setState(() => _sms = value),
                  activeColor: AppColors.teal,
                  title: const Text('SMS notifications'),
                ),
                SwitchListTile(
                  value: _location,
                  onChanged: (value) => setState(() => _location = value),
                  activeColor: AppColors.teal,
                  title: const Text('Location access'),
                  subtitle: const Text('Use location when adding a complaint'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('Support & information', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          CivicCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy information',
                  onTap: () => _showInfo(context, 'Privacy information', 'Your profile and complaint information stays in this prototype on your device.'),
                ),
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.description_outlined,
                  title: 'Terms and conditions',
                  onTap: () => _showInfo(context, 'Terms and conditions', 'Terms for the CivicConnect demonstration will be published before production release.'),
                ),
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Help and support',
                  onTap: () => _showInfo(context, 'Help and support', 'For this prototype, contact your CivicConnect project team for assistance.'),
                ),
                const Divider(height: 1),
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About CivicConnect',
                  onTap: () => _showInfo(context, 'About CivicConnect', 'CivicConnect helps citizens report local civic issues and follow their resolution.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(child: Text('CivicConnect • Prototype UI', style: AppTextStyles.caption)),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.teal),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.secondaryGrey),
        onTap: onTap,
      );
}

class ComplaintFeedbackScreen extends StatefulWidget {
  const ComplaintFeedbackScreen({super.key, required this.complaintId});
  final String complaintId;

  @override
  State<ComplaintFeedbackScreen> createState() => _ComplaintFeedbackScreenState();
}

class _ComplaintFeedbackScreenState extends State<ComplaintFeedbackScreen> {
  int _rating = 0;
  bool? _resolved;
  final _comments = TextEditingController();

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Share Feedback')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Complaint ${widget.complaintId}', style: AppTextStyles.caption),
          const SizedBox(height: 18),
          const Text('How was your experience?', style: AppTextStyles.headline),
          const SizedBox(height: 8),
          const Text('Rate the resolution provided by the civic team.', style: AppTextStyles.subtitle),
          const SizedBox(height: 18),
          CivicCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) => IconButton(
                tooltip: '${index + 1} stars',
                onPressed: () => setState(() => _rating = index + 1),
                icon: Icon(Icons.star_rounded, size: 34, color: index < _rating ? AppColors.amber : AppColors.border),
              )),
            ),
          ),
          const SizedBox(height: 22),
          const Text('Was your problem resolved?', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              ChoiceChip(label: const Text('Yes'), selected: _resolved == true, onSelected: (_) => setState(() => _resolved = true)),
              ChoiceChip(label: const Text('No'), selected: _resolved == false, onSelected: (_) => setState(() => _resolved = false)),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _comments,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Additional feedback', hintText: 'Tell us what went well or what could improve...'),
          ),
          const SizedBox(height: 24),
          CivicPrimaryButton(
            label: 'Submit Feedback',
            icon: Icons.send_rounded,
            onPressed: () {
              if (_rating == 0 || _resolved == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add a star rating and select whether the issue was resolved.')));
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you. Your feedback has been saved locally.')));
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class ReopenComplaintScreen extends StatefulWidget {
  const ReopenComplaintScreen({super.key, required this.complaintId});
  final String complaintId;

  @override
  State<ReopenComplaintScreen> createState() => _ReopenComplaintScreenState();
}

class _ReopenComplaintScreenState extends State<ReopenComplaintScreen> {
  final _description = TextEditingController();
  String? _reason;
  bool _photoAttached = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reopen Complaint')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Complaint ${widget.complaintId}', style: AppTextStyles.caption),
          const SizedBox(height: 18),
          const Text('Tell us what is still wrong', style: AppTextStyles.headline),
          const SizedBox(height: 8),
          const Text('Choose a reason and explain why the issue needs another review.', style: AppTextStyles.subtitle),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            value: _reason,
            decoration: const InputDecoration(labelText: 'Reason for reopening'),
            items: const ['Issue not resolved', 'Issue has returned', 'Partial resolution', 'Incorrect resolution details', 'Other']
                .map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _reason = value),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _description,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Additional description', hintText: 'Describe what remains unresolved...'),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => setState(() => _photoAttached = !_photoAttached),
            icon: Icon(_photoAttached ? Icons.check_circle_outline : Icons.add_a_photo_outlined),
            label: Text(_photoAttached ? 'Demo photo attached — tap to remove' : 'Add new photograph'),
          ),
          const SizedBox(height: 24),
          CivicPrimaryButton(
            label: 'Submit Reopen Request',
            icon: Icons.restart_alt_rounded,
            onPressed: () {
              if (_reason == null || _description.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a reason and add a short description.')));
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reopen request saved locally for this prototype.')));
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
