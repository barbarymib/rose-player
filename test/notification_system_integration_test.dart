import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';
import 'package:rose_player/main.dart' as app;
import 'package:rose_player/presentation/screens/notification_demo_screen.dart';
import 'package:rose_player/presentation/screens/notification_settings_screen.dart';
import 'package:rose_player/presentation/screens/notification_history_screen.dart';
import 'package:rose_player/presentation/screens/notification_analytics_screen.dart';
import 'package:rose_player/presentation/widgets/notification_navigation_widget.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Notification System Integration Tests', () {
    testWidgets('Complete notification system integration', (WidgetTester tester) async {
      // Launch the app
      app.main();
      await tester.pumpAndSettle();

      // Test 1: Verify notification navigation widget is present
      expect(find.byType(NotificationNavigationWidget), findsOneWidget);
      
      // Test 2: Navigate to notification demo screen
      await tester.tap(find.byIcon(Icons.notifications));
      await tester.pumpAndSettle();
      
      // Verify we're on the demo screen
      expect(find.text('Notification System Demo'), findsOneWidget);
      
      // Test 3: Test local notification buttons
      expect(find.text('Send Download Start Notification'), findsOneWidget);
      expect(find.text('Send Download Progress Notification'), findsOneWidget);
      expect(find.text('Send Download Complete Notification'), findsOneWidget);
      expect(find.text('Send Content Update Notification'), findsOneWidget);
      expect(find.text('Send Recommendation Notification'), findsOneWidget);
      expect(find.text('Send Watch Party Notification'), findsOneWidget);
      expect(find.text('Send System Update Notification'), findsOneWidget);
      expect(find.text('Send Reminder Notification'), findsOneWidget);
      
      // Test 4: Test background task scheduling
      expect(find.text('Schedule Background Task'), findsOneWidget);
      expect(find.text('Trigger Sync Operation'), findsOneWidget);
      
      // Test 5: Navigate to notification settings
      await tester.pageBack();
      await tester.pumpAndSettle();
      
      // Navigate through drawer to settings
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      
      await tester.tap(find.text('Notification Settings'));
      await tester.pumpAndSettle();
      
      // Verify settings screen
      expect(find.text('Notification Settings'), findsOneWidget);
      expect(find.text('Enable Notifications'), findsOneWidget);
      expect(find.text('Push Notifications'), findsOneWidget);
      expect(find.text('Local Notifications'), findsOneWidget);
      expect(find.text('Download Notifications'), findsOneWidget);
      expect(find.text('Sync Notifications'), findsOneWidget);
      expect(find.text('Watch Party Notifications'), findsOneWidget);
      expect(find.text('Recommendation Notifications'), findsOneWidget);
      
      // Test 6: Test notification history
      await tester.pageBack();
      await tester.pumpAndSettle();
      
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      
      await tester.tap(find.text('Notification History'));
      await tester.pumpAndSettle();
      
      // Verify history screen
      expect(find.text('Notification History'), findsOneWidget);
      expect(find.byIcon(Icons.filter_list), findsOneWidget);
      expect(find.byIcon(Icons.sort), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      
      // Test 7: Test notification analytics
      await tester.pageBack();
      await tester.pumpAndSettle();
      
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      
      await tester.tap(find.text('Notification Analytics'));
      await tester.pumpAndSettle();
      
      // Verify analytics screen
      expect(find.text('Notification Analytics'), findsOneWidget);
      expect(find.text('Total Notifications'), findsOneWidget);
      expect(find.text('Read Notifications'), findsOneWidget);
      expect(find.text('Unread Notifications'), findsOneWidget);
      expect(find.text('Notification Types'), findsOneWidget);
      expect(find.text('Notification Priority'), findsOneWidget);
      expect(find.text('Notifications by Date'), findsOneWidget);
      expect(find.text('Hourly Distribution'), findsOneWidget);
      
      // Test 8: Test quick actions from navigation widget
      await tester.pageBack();
      await tester.pumpAndSettle();
      
      // Test notification icon with badge
      final notificationIcon = find.byKey(const ValueKey('notification_icon'));
      expect(notificationIcon, findsOneWidget);
      
      // Test quick settings
      final quickSettingsButton = find.byKey(const ValueKey('quick_settings_button'));
      if (quickSettingsButton.evaluate().isNotEmpty) {
        await tester.tap(quickSettingsButton);
        await tester.pumpAndSettle();
        
        // Verify quick settings dialog
        expect(find.text('Quick Notification Settings'), findsOneWidget);
        
        // Close dialog
        await tester.tap(find.text('CANCEL'));
        await tester.pumpAndSettle();
      }
      
      // Test 9: Test notification type filtering
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      
      await tester.tap(find.text('Notification History'));
      await tester.pumpAndSettle();
      
      // Test filter button
      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();
      
      // Verify filter dialog
      expect(find.text('Filter Notifications'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Content Update'), findsOneWidget);
      expect(find.text('Recommendation'), findsOneWidget);
      expect(find.text('Watch Party'), findsOneWidget);
      expect(find.text('System Update'), findsOneWidget);
      expect(find.text('Reminder'), findsOneWidget);
      
      // Close filter dialog
      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();
      
      // Test 10: Test notification sorting
      await tester.tap(find.byIcon(Icons.sort));
      await tester.pumpAndSettle();
      
      // Verify sort dialog
      expect(find.text('Sort Notifications'), findsOneWidget);
      expect(find.text('Date (Newest First)'), findsOneWidget);
      expect(find.text('Date (Oldest First)'), findsOneWidget);
      expect(find.text('Type'), findsOneWidget);
      expect(find.text('Priority'), findsOneWidget);
      
      // Close sort dialog
      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();
    });

    testWidgets('Notification system performance test', (WidgetTester tester) async {
      // Launch the app
      app.main();
      await tester.pumpAndSettle();

      // Measure time to navigate to notification demo
      final stopwatch = Stopwatch()..start();
      
      await tester.tap(find.byIcon(Icons.notifications));
      await tester.pumpAndSettle();
      
      stopwatch.stop();
      
      // Verify navigation performance (should complete within 2 seconds)
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));
      
      // Test rapid notification sending
      stopwatch.reset();
      stopwatch.start();
      
      // Send multiple notifications rapidly
      for (int i = 0; i < 5; i++) {
        await tester.tap(find.text('Send Download Start Notification'));
        await tester.pump();
      }
      
      stopwatch.stop();
      
      // Verify rapid notification performance
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });

    testWidgets('Notification system error handling test', (WidgetTester tester) async {
      // Launch the app
      app.main();
      await tester.pumpAndSettle();

      // Navigate to notification demo
      await tester.tap(find.byIcon(Icons.notifications));
      await tester.pumpAndSettle();
      
      // Test error scenarios by simulating invalid inputs
      // This would require mocking the notification service
      
      // Verify error handling UI elements are present
      expect(find.byType(SnackBar), findsNothing); // No errors should be shown initially
      
      // Test that the system gracefully handles rapid button presses
      for (int i = 0; i < 10; i++) {
        await tester.tap(find.text('Send Download Start Notification'));
        await tester.pump(const Duration(milliseconds: 50));
      }
      
      // System should not crash or show errors
      expect(find.text('Notification System Demo'), findsOneWidget);
    });
  });
}