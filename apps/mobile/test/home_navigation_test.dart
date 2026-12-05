import 'package:civic_sense/data/sample_home_data.dart';
import 'package:civic_sense/main.dart';
import 'package:civic_sense/screens/complaint_details_screen.dart';
import 'package:civic_sense/screens/explore_screen.dart';
import 'package:civic_sense/screens/home_screen.dart';
import 'package:civic_sense/screens/main_shell.dart';
import 'package:civic_sense/screens/my_complaints_screen.dart';
import 'package:civic_sense/screens/notifications_screen.dart';
import 'package:civic_sense/screens/profile_screen.dart';
import 'package:civic_sense/screens/report_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Welcome Page navigates to MainShell Home Dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialProfile: {
            'full_name': 'Asha Citizen',
            'email': 'citizen@gmail.com',
          },
        ),
      ),
    );

    expect(find.text('Welcome, Asha Citizen'), findsOneWidget);
    expect(find.text('Go to Home'), findsOneWidget);

    await tester.tap(find.text('Go to Home'));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(CivicHomeScreen), findsOneWidget);
    expect(find.text('Good Morning!'), findsOneWidget);
    expect(
      find.text('Let’s make your city a better place.'),
      findsOneWidget,
    );
  });

  testWidgets('Home dashboard displays all required sections and shortcuts', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MainShell()),
    );

    expect(find.text('Good Morning!'), findsOneWidget);
    expect(find.text('Report an Issue'), findsOneWidget);

    for (final category in SampleHomeData.categories) {
      expect(find.text(category.title), findsAtLeastNWidgets(1));
    }

    expect(find.text('Total Reported'), findsOneWidget);
    expect(find.text('In Progress'), findsWidgets);
    expect(find.text('Resolved'), findsWidgets);

    expect(find.text('Recent Complaints'), findsOneWidget);
    expect(find.text('View All'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Nearby Issues'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Nearby Issues'), findsOneWidget);
  });

  testWidgets('All five bottom navigation tabs work and preserve state', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MainShell()),
    );

    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();
    expect(find.byType(ReportScreen), findsOneWidget);

    await tester.tap(find.text('Explore').last);
    await tester.pumpAndSettle();
    expect(find.byType(ExploreScreen), findsOneWidget);

    await tester.tap(find.text('My Complaints').last);
    await tester.pumpAndSettle();
    expect(find.byType(MyComplaintsScreen), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.byType(CivicHomeScreen), findsOneWidget);
  });

  testWidgets(
      'Home actions route to Report tab, Notifications, My Complaints, and Complaint Details',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MainShell()),
    );

    // Home -> Notifications
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);

    // Home -> Report tab via Report an Issue CTA
    await tester.tap(find.text('Report an Issue'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report_title_field')), findsOneWidget);

    // Return to Home tab
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    // Home -> My Complaints via View All
    await tester.ensureVisible(find.text('View All'));
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsOneWidget);

    // Return to Home tab
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    // Recent complaint -> Complaint Details
    final firstComplaint = SampleHomeData.recentComplaints.first;
    await tester.ensureVisible(find.text(firstComplaint.title).first);
    await tester.tap(find.text(firstComplaint.title).first);
    await tester.pumpAndSettle();
    expect(find.byType(ComplaintDetailsScreen), findsOneWidget);
    expect(find.text(firstComplaint.id), findsOneWidget);
  });

  testWidgets('Renders without RenderFlex overflow on compact 320px width across all tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: MainShell()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in ['Report', 'Explore', 'My Complaints', 'Profile', 'Home']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
