import 'package:flutter/material.dart';

const Color _navy = Color(0xFF10213B);
const Color _teal = Color(0xFF118A87);
const Color _mint = Color(0xFFE7F5F3);
const Color _background = Color(0xFFF8FBFA);
const Color _muted = Color(0xFF657181);
const Color _border = Color(0xFFE3E9E9);

/// Citizen landing page shown after a successful authentication flow.
///
/// Complaint counts and activity are intentionally not fabricated. Connect
/// these sections to the authenticated citizen APIs when those endpoints are
/// ready.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _Header(
                    onNotifications: () => _showPending(context, 'Notifications'),
                    onProfile: () => _showPending(context, 'Profile'),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'YOUR CITY,\nYOUR VOICE.',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 30,
                      height: 1.08,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Small actions can make a big difference. Help make your neighbourhood better.',
                    style: TextStyle(color: _muted, fontSize: 14, height: 1.55),
                  ),
                  const SizedBox(height: 24),
                  _ReportIssuePanel(
                    onTap: () => _showPending(context, 'Complaint reporting'),
                  ),
                  const SizedBox(height: 30),
                  const _SectionHeading(
                    title: 'YOUR ACTIVITY',
                    subtitle: 'A quick look at your submitted complaints',
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Expanded(
                        child: _ActivityTile(
                          label: 'Submitted',
                          value: '—',
                          icon: Icons.outbox_outlined,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: _ActivityTile(
                          label: 'In progress',
                          value: '—',
                          icon: Icons.autorenew_rounded,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: _ActivityTile(
                          label: 'Resolved',
                          value: '—',
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: _SectionHeading(
                          title: 'RECENT COMPLAINTS',
                          subtitle: 'Follow the progress of your reports',
                        ),
                      ),
                      TextButton(
                        onPressed: () => _showPending(context, 'My complaints'),
                        child: const Text(
                          'View all',
                          style: TextStyle(
                            color: _teal,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const _EmptyComplaints(),
                  const SizedBox(height: 24),
                  const _FooterNote(),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const _HomeNavigationBar(),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onNotifications, required this.onProfile});

  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.location_city_rounded, color: _teal, size: 25),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CIVIC SENSE',
                style: TextStyle(
                  color: _navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.25,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Navi Mumbai',
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onNotifications,
          icon: const Icon(Icons.notifications_none_rounded, color: _navy),
        ),
        InkWell(
          onTap: onProfile,
          borderRadius: BorderRadius.circular(24),
          child: const CircleAvatar(
            radius: 19,
            backgroundColor: _mint,
            child: Icon(Icons.person_outline_rounded, color: _teal, size: 22),
          ),
        ),
      ],
    );
  }
}

class _ReportIssuePanel extends StatelessWidget {
  const _ReportIssuePanel({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _navy,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 18, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SPOT SOMETHING?\nSPEAK UP.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Report a civic issue in your area.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .78),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _teal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Report an issue',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 82,
                height: 102,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFFFFC66D),
                  size: 58,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _navy,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.05,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: _muted, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 13, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _teal, size: 19),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _EmptyComplaints extends StatelessWidget {
  const _EmptyComplaints();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: const Column(
        children: [
          Icon(Icons.assignment_outlined, color: _teal, size: 34),
          SizedBox(height: 10),
          Text(
            'Your complaints will appear here',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Once you submit a report, you can track its status and updates from this section.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 11, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.shield_outlined, color: _teal, size: 17),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Your reports are associated with your account so you can follow their progress.',
            style: TextStyle(color: _muted, fontSize: 10, height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _HomeNavigationBar extends StatelessWidget {
  const _HomeNavigationBar();

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      backgroundColor: Colors.white,
      elevation: 0,
      indicatorColor: _mint,
      selectedIndex: 0,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.assignment_outlined),
          label: 'Complaints',
        ),
        NavigationDestination(
          icon: Icon(Icons.notifications_none_rounded),
          label: 'Updates',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}

void _showPending(BuildContext context, String feature) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$feature will be connected in a later implementation step.')),
  );
}
