import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/localization/app_localizations.dart';
import 'package:rose_player/presentation/widgets/common/custom_app_bar.dart';

/// Model for notification history item
class NotificationHistoryItem {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final NotificationPriority priority;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, dynamic> data;

  const NotificationHistoryItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.priority,
    required this.timestamp,
    this.isRead = false,
    this.data = const {},
  });

  /// Create a copy with updated fields
  NotificationHistoryItem copyWith({
    String? id,
    String? title,
    String? body,
    NotificationType? type,
    NotificationPriority? priority,
    DateTime? timestamp,
    bool? isRead,
    Map<String, dynamic>? data,
  }) {
    return NotificationHistoryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      data: data ?? this.data,
    );
  }
}

/// Cubit for managing notification history state
class NotificationHistoryCubit extends Cubit<NotificationHistoryState> {
  final NotificationService _notificationService;
  final AnalyticsManager _analyticsManager;

  NotificationHistoryCubit({
    required NotificationService notificationService,
    required AnalyticsManager analyticsManager,
  }) : _notificationService = notificationService,
       _analyticsManager = analyticsManager,
       super(const NotificationHistoryState()) {
    _loadNotificationHistory();
  }

  /// Load notification history
  Future<void> _loadNotificationHistory() async {
    try {
      emit(state.copyWith(isLoading: true, error: null));

      final notifications = await _notificationService.getNotificationHistory();
      
      final historyItems = notifications.map((notification) => 
        NotificationHistoryItem(
          id: notification.id,
          title: notification.title,
          body: notification.body,
          type: notification.type,
          priority: notification.priority,
          timestamp: notification.timestamp,
          isRead: notification.isRead,
          data: notification.data,
        )
      ).toList();

      emit(state.copyWith(
        notifications: historyItems,
        isLoading: false,
        error: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: 'Failed to load notification history',
      ));
    }
  }

  /// Refresh notification history
  Future<void> refreshNotificationHistory() async {
    await _loadNotificationHistory();
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationService.markNotificationAsRead(notificationId);
      
      final updatedNotifications = state.notifications.map((notification) =>
        notification.id == notificationId
            ? notification.copyWith(isRead: true)
            : notification
      ).toList();

      emit(state.copyWith(notifications: updatedNotifications));
      
      _analyticsManager.trackUserInteraction(
        interactionType: 'notification_marked_read',
        interactionTarget: notificationId,
      );
    } catch (e) {
      // Handle error silently
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      await _notificationService.markAllNotificationsAsRead();
      
      final updatedNotifications = state.notifications.map((notification) =>
        notification.copyWith(isRead: true)
      ).toList();

      emit(state.copyWith(notifications: updatedNotifications));
      
      _analyticsManager.trackUserInteraction(
        interactionType: 'all_notifications_marked_read',
        interactionTarget: 'all',
      );
    } catch (e) {
      // Handle error silently
    }
  }

  /// Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);
      
      final updatedNotifications = state.notifications
          .where((notification) => notification.id != notificationId)
          .toList();

      emit(state.copyWith(notifications: updatedNotifications));
      
      _analyticsManager.trackUserInteraction(
        interactionType: 'notification_deleted',
        interactionTarget: notificationId,
      );
    } catch (e) {
      emit(state.copyWith(error: 'Failed to delete notification'));
    }
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    try {
      await _notificationService.clearNotificationHistory();
      
      emit(state.copyWith(notifications: []));
      
      _analyticsManager.trackUserInteraction(
        interactionType: 'all_notifications_cleared',
        interactionTarget: 'all',
      );
    } catch (e) {
      emit(state.copyWith(error: 'Failed to clear notifications'));
    }
  }

  /// Filter notifications by type
  void filterByType(NotificationType? type) {
    emit(state.copyWith(selectedFilter: type));
  }

  /// Toggle filter between read/unread
  void toggleReadFilter() {
    emit(state.copyWith(
      showOnlyUnread: !state.showOnlyUnread,
    ));
  }

  /// Sort notifications
  void sortNotifications(NotificationSortBy sortBy) {
    emit(state.copyWith(sortBy: sortBy));
  }
}

/// State for notification history
class NotificationHistoryState {
  final List<NotificationHistoryItem> notifications;
  final bool isLoading;
  final String? error;
  final NotificationType? selectedFilter;
  final bool showOnlyUnread;
  final NotificationSortBy sortBy;

  const NotificationHistoryState({
    this.notifications = const [],
    this.isLoading = false,
    this.error,
    this.selectedFilter,
    this.showOnlyUnread = false,
    this.sortBy = NotificationSortBy.timestampDesc,
  });

  NotificationHistoryState copyWith({
    List<NotificationHistoryItem>? notifications,
    bool? isLoading,
    String? error,
    NotificationType? selectedFilter,
    bool? showOnlyUnread,
    NotificationSortBy? sortBy,
  }) {
    return NotificationHistoryState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      showOnlyUnread: showOnlyUnread ?? this.showOnlyUnread,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  /// Get filtered and sorted notifications
  List<NotificationHistoryItem> get filteredNotifications {
    var filtered = notifications;

    // Apply type filter
    if (selectedFilter != null) {
      filtered = filtered.where((n) => n.type == selectedFilter).toList();
    }

    // Apply read/unread filter
    if (showOnlyUnread) {
      filtered = filtered.where((n) => !n.isRead).toList();
    }

    // Apply sorting
    switch (sortBy) {
      case NotificationSortBy.timestampAsc:
        filtered.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        break;
      case NotificationSortBy.timestampDesc:
        filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        break;
      case NotificationSortBy.priorityAsc:
        filtered.sort((a, b) => a.priority.index.compareTo(b.priority.index));
        break;
      case NotificationSortBy.priorityDesc:
        filtered.sort((a, b) => b.priority.index.compareTo(a.priority.index));
        break;
    }

    return filtered;
  }

  /// Get unread count
  int get unreadCount => notifications.where((n) => !n.isRead).length;
}

/// Sort options for notifications
enum NotificationSortBy {
  timestampAsc,
  timestampDesc,
  priorityAsc,
  priorityDesc,
}

/// Notification history screen
class NotificationHistoryScreen extends StatelessWidget {
  const NotificationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationHistoryCubit(
        notificationService: NotificationService(),
        analyticsManager: AnalyticsManager(),
      ),
      child: const _NotificationHistoryView(),
    );
  }
}

class _NotificationHistoryView extends StatelessWidget {
  const _NotificationHistoryView();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Notification History',
        showBackButton: true,
        actions: [
          BlocBuilder<NotificationHistoryCubit, NotificationHistoryState>(
            builder: (context, state) {
              return Row(
                children: [
                  if (state.unreadCount > 0)
                    Badge(
                      label: Text(state.unreadCount.toString()),
                      child: IconButton(
                        icon: const Icon(Icons.mark_email_read),
                        onPressed: () {
                          context.read<NotificationHistoryCubit>().markAllAsRead();
                        },
                        tooltip: 'Mark all as read',
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.filter_list),
                    onPressed: () => _showFilterDialog(context, state),
                    tooltip: 'Filter notifications',
                  ),
                  IconButton(
                    icon: const Icon(Icons.sort),
                    onPressed: () => _showSortDialog(context, state),
                    tooltip: 'Sort notifications',
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'clear_all') {
                        _showClearAllDialog(context);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'clear_all',
                        child: Text('Clear All'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationHistoryCubit, NotificationHistoryState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    state.error!,
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<NotificationHistoryCubit>().refreshNotificationHistory();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state.filteredNotifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    state.selectedFilter != null || state.showOnlyUnread
                        ? Icons.filter_list_off
                        : Icons.notifications_none,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.selectedFilter != null || state.showOnlyUnread
                        ? 'No notifications match your filters'
                        : 'No notifications yet',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'When you receive notifications, they will appear here',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (state.selectedFilter != null || state.showOnlyUnread) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<NotificationHistoryCubit>().filterByType(null);
                      },
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear Filters'),
                    ),
                  ],
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => context.read<NotificationHistoryCubit>().refreshNotificationHistory(),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: state.filteredNotifications.length,
              itemBuilder: (context, index) {
                final notification = state.filteredNotifications[index];
                return _NotificationItemWidget(
                  notification: notification,
                  onTap: () {
                    if (!notification.isRead) {
                      context.read<NotificationHistoryCubit>().markAsRead(notification.id);
                    }
                  },
                  onDelete: () {
                    context.read<NotificationHistoryCubit>().deleteNotification(notification.id);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// Show filter dialog
  void _showFilterDialog(BuildContext context, NotificationHistoryState state) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Notifications'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('All Types'),
              leading: Radio<NotificationType?>(
                value: null,
                groupValue: state.selectedFilter,
                onChanged: (value) {
                  Navigator.pop(context);
                  context.read<NotificationHistoryCubit>().filterByType(value);
                },
              ),
              onTap: () {
                Navigator.pop(context);
                context.read<NotificationHistoryCubit>().filterByType(null);
              },
            ),
            ...NotificationType.values.map((type) => ListTile(
              title: Text(_getTypeDisplayName(type)),
              leading: Radio<NotificationType?>(
                value: type,
                groupValue: state.selectedFilter,
                onChanged: (value) {
                  Navigator.pop(context);
                  context.read<NotificationHistoryCubit>().filterByType(value);
                },
              ),
              onTap: () {
                Navigator.pop(context);
                context.read<NotificationHistoryCubit>().filterByType(type);
              },
            )).toList(),
            const Divider(),
            SwitchListTile(
              title: const Text('Show only unread'),
              value: state.showOnlyUnread,
              onChanged: (value) {
                Navigator.pop(context);
                context.read<NotificationHistoryCubit>().toggleReadFilter();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Show sort dialog
  void _showSortDialog(BuildContext context, NotificationHistoryState state) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sort Notifications'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: NotificationSortBy.values.map((sortBy) => ListTile(
            title: Text(_getSortDisplayName(sortBy)),
            leading: Radio<NotificationSortBy>(
              value: sortBy,
              groupValue: state.sortBy,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null) {
                  context.read<NotificationHistoryCubit>().sortNotifications(value);
                }
              },
            ),
            onTap: () {
              Navigator.pop(context);
              context.read<NotificationHistoryCubit>().sortNotifications(sortBy);
            },
          )).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Show clear all dialog
  void _showClearAllDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Notifications'),
        content: const Text('Are you sure you want to clear all notification history? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<NotificationHistoryCubit>().clearAllNotifications();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications cleared')),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  /// Get type display name
  String _getTypeDisplayName(NotificationType type) {
    switch (type) {
      case NotificationType.general:
        return 'General';
      case NotificationType.download:
        return 'Downloads';
      case NotificationType.sync:
        return 'Sync';
      case NotificationType.recommendation:
        return 'Recommendations';
      case NotificationType.watchParty:
        return 'Watch Party';
      case NotificationType.system:
        return 'System';
    }
  }

  /// Get sort display name
  String _getSortDisplayName(NotificationSortBy sortBy) {
    switch (sortBy) {
      case NotificationSortBy.timestampAsc:
        return 'Oldest First';
      case NotificationSortBy.timestampDesc:
        return 'Newest First';
      case NotificationSortBy.priorityAsc:
        return 'Priority (Low to High)';
      case NotificationSortBy.priorityDesc:
        return 'Priority (High to Low)';
    }
  }
}

/// Notification item widget
class _NotificationItemWidget extends StatelessWidget {
  final NotificationHistoryItem notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NotificationItemWidget({
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeFormat = DateFormat('MMM d, h:mm a');
    
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: theme.colorScheme.error,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Notification'),
            content: const Text('Are you sure you want to delete this notification?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ?? false;
      },
      onDismissed: (direction) {
        onDelete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification deleted')),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ListTile(
          leading: _buildNotificationIcon(context),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  notification.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
              ),
              if (!notification.isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notification.body),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    _getTypeIcon(notification.type),
                    size: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _getTypeDisplayName(notification.type),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    timeFormat.format(notification.timestamp),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
          onTap: onTap,
          trailing: IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showNotificationOptions(context),
          ),
        ),
      ),
    );
  }

  /// Build notification icon
  Widget _buildNotificationIcon(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getPriorityColor(theme);
    
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        _getTypeIcon(notification.type),
        color: color,
        size: 24,
      ),
    );
  }

  /// Get priority color
  Color _getPriorityColor(ThemeData theme) {
    switch (notification.priority) {
      case NotificationPriority.low:
        return theme.colorScheme.onSurface.withOpacity(0.6);
      case NotificationPriority.normal:
        return theme.colorScheme.primary;
      case NotificationPriority.high:
        return theme.colorScheme.tertiary;
      case NotificationPriority.critical:
        return theme.colorScheme.error;
    }
  }

  /// Get type icon
  IconData _getTypeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.general:
        return Icons.notifications;
      case NotificationType.download:
        return Icons.download;
      case NotificationType.sync:
        return Icons.sync;
      case NotificationType.recommendation:
        return Icons.recommend;
      case NotificationType.watchParty:
        return Icons.group;
      case NotificationType.system:
        return Icons.settings;
    }
  }

  /// Get type display name
  String _getTypeDisplayName(NotificationType type) {
    switch (type) {
      case NotificationType.general:
        return 'General';
      case NotificationType.download:
        return 'Download';
      case NotificationType.sync:
        return 'Sync';
      case NotificationType.recommendation:
        return 'Recommendation';
      case NotificationType.watchParty:
        return 'Watch Party';
      case NotificationType.system:
        return 'System';
    }
  }

  /// Show notification options
  void _showNotificationOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!notification.isRead)
            ListTile(
              leading: const Icon(Icons.mark_email_read),
              title: const Text('Mark as read'),
              onTap: () {
                Navigator.pop(context);
                onTap();
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete),
            title: const Text('Delete'),
            onTap: () {
              Navigator.pop(context);
              onDelete();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notification deleted')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('Details'),
            onTap: () {
              Navigator.pop(context);
              _showNotificationDetails(context);
            },
          ),
        ],
      ),
    );
  }

  /// Show notification details
  void _showNotificationDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notification.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(notification.body),
              const SizedBox(height: 16),
              Text(
                'Type: ${_getTypeDisplayName(notification.type)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Priority: ${notification.priority.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Time: ${DateFormat('MMM d, y h:mm a').format(notification.timestamp)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (notification.data.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Additional Data:',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  notification.data.toString(),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}