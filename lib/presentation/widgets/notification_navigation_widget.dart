import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/injection_container.dart';
import 'package:badges/badges.dart' as badges;

/// Navigation widget for notification system
class NotificationNavigationWidget extends StatelessWidget {
  final bool showUnreadBadge;
  final bool showQuickActions;
  final VoidCallback? onNotificationTap;

  const NotificationNavigationWidget({
    super.key,
    this.showUnreadBadge = true,
    this.showQuickActions = true,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationNavigationCubit(
        notificationService: sl<NotificationService>(),
        analyticsManager: sl<AnalyticsManager>(),
      ),
      child: _NotificationNavigationView(
        showUnreadBadge: showUnreadBadge,
        showQuickActions: showQuickActions,
        onNotificationTap: onNotificationTap,
      ),
    );
  }
}

/// Cubit for managing notification navigation state
class NotificationNavigationCubit extends Cubit<NotificationNavigationState> {
  final NotificationService _notificationService;
  final AnalyticsManager _analyticsManager;

  NotificationNavigationCubit({
    required NotificationService notificationService,
    required AnalyticsManager analyticsManager,
  }) : _notificationService = notificationService,
       _analyticsManager = analyticsManager,
       super(const NotificationNavigationState()) {
    _loadUnreadCount();
    _subscribeToUpdates();
  }

  /// Load unread notification count
  Future<void> _loadUnreadCount() async {
    try {
      final unreadCount = await _notificationService.getUnreadNotificationCount();
      emit(state.copyWith(unreadCount: unreadCount));
    } catch (e) {
      emit(state.copyWith(unreadCount: 0));
    }
  }

  /// Subscribe to notification updates
  void _subscribeToUpdates() {
    _notificationService.notificationStream.listen((notification) {
      _loadUnreadCount();
    });
  }

  /// Navigate to notification demo
  void navigateToDemo(BuildContext context) {
    _analyticsManager.trackEvent('notification_demo_accessed');
    Navigator.pushNamed(context, '/notification_demo');
  }

  /// Navigate to notification settings
  void navigateToSettings(BuildContext context) {
    _analyticsManager.trackEvent('notification_settings_accessed');
    Navigator.pushNamed(context, '/notification_settings');
  }

  /// Navigate to notification history
  void navigateToHistory(BuildContext context) {
    _analyticsManager.trackEvent('notification_history_accessed');
    Navigator.pushNamed(context, '/notification_history');
  }

  /// Navigate to notification analytics
  void navigateToAnalytics(BuildContext context) {
    _analyticsManager.trackEvent('notification_analytics_accessed');
    Navigator.pushNamed(context, '/notification_analytics');
  }

  /// Show notification quick actions
  void showQuickActions(BuildContext context) {
    _analyticsManager.trackEvent('notification_quick_actions_shown');
    
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.notifications_active),
            title: const Text('Test Notification'),
            subtitle: const Text('Send a test notification'),
            onTap: () {
              Navigator.pop(context);
              _sendTestNotification();
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Quick Settings'),
            subtitle: const Text('Toggle notification types'),
            onTap: () {
              Navigator.pop(context);
              _showQuickSettings(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('View History'),
            subtitle: const Text('Recent notifications'),
            onTap: () {
              Navigator.pop(context);
              navigateToHistory(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.analytics),
            title: const Text('View Analytics'),
            subtitle: const Text('Notification statistics'),
            onTap: () {
              Navigator.pop(context);
              navigateToAnalytics(context);
            },
          ),
        ],
      ),
    );
  }

  /// Send test notification
  void _sendTestNotification() {
    _notificationService.showLocalNotification(
      title: 'Test Notification',
      body: 'This is a test notification from the navigation widget',
      type: NotificationType.info,
      priority: NotificationPriority.normal,
    );
    
    _analyticsManager.trackEvent('test_notification_sent');
  }

  /// Show quick settings
  void _showQuickSettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Notification Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Push Notifications'),
              subtitle: const Text('Receive push notifications'),
              value: true, // This would come from settings
              onChanged: (value) {
                // Toggle push notifications
              },
            ),
            SwitchListTile(
              title: const Text('Download Notifications'),
              subtitle: const Text('Notifications for downloads'),
              value: true, // This would come from settings
              onChanged: (value) {
                // Toggle download notifications
              },
            ),
            SwitchListTile(
              title: const Text('Recommendation Notifications'),
              subtitle: const Text('Content recommendations'),
              value: true, // This would come from settings
              onChanged: (value) {
                // Toggle recommendation notifications
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              navigateToSettings(context);
            },
            child: const Text('Full Settings'),
          ),
        ],
      ),
    );
  }
}

/// State for notification navigation
class NotificationNavigationState {
  final int unreadCount;
  final bool isLoading;

  const NotificationNavigationState({
    this.unreadCount = 0,
    this.isLoading = false,
  });

  NotificationNavigationState copyWith({
    int? unreadCount,
    bool? isLoading,
  }) {
    return NotificationNavigationState(
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// View for notification navigation
class _NotificationNavigationView extends StatelessWidget {
  final bool showUnreadBadge;
  final bool showQuickActions;
  final VoidCallback? onNotificationTap;

  const _NotificationNavigationView({
    required this.showUnreadBadge,
    required this.showQuickActions,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationNavigationCubit, NotificationNavigationState>(
      builder: (context, state) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showUnreadBadge)
              badges.Badge(
                badgeContent: Text(
                  state.unreadCount.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
                showBadge: state.unreadCount > 0,
                position: badges.BadgePosition.topEnd(top: -8, end: -8),
                child: _buildNotificationIcon(context),
              )
            else
              _buildNotificationIcon(context),
            if (showQuickActions) ...[
              const SizedBox(width: 8),
              _buildQuickActionsButton(context),
            ],
          ],
        );
      },
    );
  }

  Widget _buildNotificationIcon(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.notifications),
      onPressed: () {
        if (onNotificationTap != null) {
          onNotificationTap!();
        } else {
          context.read<NotificationNavigationCubit>().navigateToHistory(context);
        }
      },
      tooltip: 'Notifications',
    );
  }

  Widget _buildQuickActionsButton(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.more_vert),
      onPressed: () => context.read<NotificationNavigationCubit>().showQuickActions(context),
      tooltip: 'Notification Actions',
    );
  }
}

/// Notification navigation drawer item
class NotificationNavigationDrawerItem extends StatelessWidget {
  final VoidCallback? onTap;

  const NotificationNavigationDrawerItem({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationNavigationCubit(
        notificationService: sl<NotificationService>(),
        analyticsManager: sl<AnalyticsManager>(),
      ),
      child: BlocBuilder<NotificationNavigationCubit, NotificationNavigationState>(
        builder: (context, state) {
          return ListTile(
            leading: badges.Badge(
              badgeContent: Text(
                state.unreadCount.toString(),
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
              showBadge: state.unreadCount > 0,
              position: badges.BadgePosition.topEnd(top: -8, end: -8),
              child: const Icon(Icons.notifications),
            ),
            title: const Text('Notifications'),
            subtitle: Text(
              state.unreadCount > 0 
                  ? '$state.unreadCount unread notifications'
                  : 'No unread notifications',
            ),
            onTap: onTap ?? () {
              context.read<NotificationNavigationCubit>().navigateToHistory(context);
            },
          );
        },
      ),
    );
  }
}

/// Notification navigation bottom navigation item
class NotificationNavigationBottomItem extends StatelessWidget {
  final bool isSelected;
  final VoidCallback? onTap;

  const NotificationNavigationBottomItem({
    super.key,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationNavigationCubit(
        notificationService: sl<NotificationService>(),
        analyticsManager: sl<AnalyticsManager>(),
      ),
      child: BlocBuilder<NotificationNavigationCubit, NotificationNavigationState>(
        builder: (context, state) {
          return badges.Badge(
            badgeContent: Text(
              state.unreadCount.toString(),
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            showBadge: state.unreadCount > 0,
            position: badges.BadgePosition.topEnd(top: -8, end: -8),
            child: IconButton(
              icon: Icon(
                Icons.notifications,
                color: isSelected 
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
              onPressed: onTap ?? () {
                context.read<NotificationNavigationCubit>().navigateToHistory(context);
              },
              tooltip: 'Notifications',
            ),
          );
        },
      ),
    );
  }
}