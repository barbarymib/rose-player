import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rose_player/core/localization/app_localizations.dart';

enum FeedbackType { success, error, warning, info }

class FeedbackService {
  static final FeedbackService _instance = FeedbackService._internal();
  factory FeedbackService() => _instance;
  FeedbackService._internal();

  static FeedbackService get instance => _instance;

  void showSuccess(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    bool isPersistent = false,
  }) {
    _showFeedback(
      context,
      message,
      FeedbackType.success,
      duration: duration ?? const Duration(seconds: 3),
      actionLabel: actionLabel,
      onAction: onAction,
      isPersistent: isPersistent,
    );
  }

  void showError(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    bool isPersistent = false,
  }) {
    _showFeedback(
      context,
      message,
      FeedbackType.error,
      duration: duration ?? const Duration(seconds: 5),
      actionLabel: actionLabel,
      onAction: onAction,
      isPersistent: isPersistent,
    );
  }

  void showWarning(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    bool isPersistent = false,
  }) {
    _showFeedback(
      context,
      message,
      FeedbackType.warning,
      duration: duration ?? const Duration(seconds: 4),
      actionLabel: actionLabel,
      onAction: onAction,
      isPersistent: isPersistent,
    );
  }

  void showInfo(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
    bool isPersistent = false,
  }) {
    _showFeedback(
      context,
      message,
      FeedbackType.info,
      duration: duration ?? const Duration(seconds: 3),
      actionLabel: actionLabel,
      onAction: onAction,
      isPersistent: isPersistent,
    );
  }

  void _showFeedback(
    BuildContext context,
    String message,
    FeedbackType type, {
    required Duration duration,
    String? actionLabel,
    VoidCallback? onAction,
    bool isPersistent = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (type) {
      case FeedbackType.success:
        backgroundColor = Colors.green;
        textColor = Colors.white;
        icon = Icons.check_circle;
        break;
      case FeedbackType.error:
        backgroundColor = Colors.red;
        textColor = Colors.white;
        icon = Icons.error;
        break;
      case FeedbackType.warning:
        backgroundColor = Colors.orange;
        textColor = Colors.white;
        icon = Icons.warning;
        break;
      case FeedbackType.info:
        backgroundColor = Colors.blue;
        textColor = Colors.white;
        icon = Icons.info;
        break;
    }

    final snackBar = SnackBar(
      content: Row(
        children: [
          Icon(icon, color: textColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: textColor),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      duration: isPersistent ? const Duration(days: 1) : duration,
      action: actionLabel != null
          ? SnackBarAction(
              label: actionLabel,
              textColor: textColor,
              onPressed: onAction ?? () {},
            )
          : null,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.all(16),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  void showCustomSnackBar(
    BuildContext context, {
    required Widget content,
    Duration? duration,
    Color? backgroundColor,
    SnackBarAction? action,
    bool isPersistent = false,
    ShapeBorder? shape,
    EdgeInsetsGeometry? margin,
    SnackBarBehavior? behavior,
  }) {
    final snackBar = SnackBar(
      content: content,
      duration: isPersistent ? const Duration(days: 1) : (duration ?? const Duration(seconds: 3)),
      backgroundColor: backgroundColor,
      action: action,
      behavior: behavior ?? SnackBarBehavior.floating,
      shape: shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: margin ?? const EdgeInsets.all(16),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  void hideCurrentSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  void hideAllSnackBars(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
  }

  // Haptic feedback methods
  void successHaptic() {
    HapticFeedback.mediumImpact();
  }

  void errorHaptic() {
    HapticFeedback.heavyImpact();
  }

  void warningHaptic() {
    HapticFeedback.lightImpact();
  }

  void selectionHaptic() {
    HapticFeedback.selectionClick();
  }

  // Combined methods with haptic feedback
  void showSuccessWithHaptic(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    successHaptic();
    showSuccess(context, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showErrorWithHaptic(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    errorHaptic();
    showError(context, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showWarningWithHaptic(
    BuildContext context,
    String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    warningHaptic();
    showWarning(context, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }
}

extension FeedbackExtension on BuildContext {
  void showSuccess(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showSuccess(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showError(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showError(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showWarning(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showWarning(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showInfo(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showInfo(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showSuccessWithHaptic(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showSuccessWithHaptic(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showErrorWithHaptic(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showErrorWithHaptic(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void showWarningWithHaptic(String message, {
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    FeedbackService.instance.showWarningWithHaptic(this, message,
        duration: duration, actionLabel: actionLabel, onAction: onAction);
  }

  void hideCurrentSnackBar() {
    FeedbackService.instance.hideCurrentSnackBar(this);
  }

  void hideAllSnackBars() {
    FeedbackService.instance.hideAllSnackBars(this);
  }
}

// Toast-style feedback widget
class ToastWidget extends StatelessWidget {
  final String message;
  final FeedbackType type;
  final Duration duration;
  final VoidCallback? onDismiss;

  const ToastWidget({
    Key? key,
    required this.message,
    required this.type,
    this.duration = const Duration(seconds: 3),
    this.onDismiss,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (type) {
      case FeedbackType.success:
        backgroundColor = Colors.green;
        textColor = Colors.white;
        icon = Icons.check_circle;
        break;
      case FeedbackType.error:
        backgroundColor = Colors.red;
        textColor = Colors.white;
        icon = Icons.error;
        break;
      case FeedbackType.warning:
        backgroundColor = Colors.orange;
        textColor = Colors.white;
        icon = Icons.warning;
        break;
      case FeedbackType.info:
        backgroundColor = Colors.blue;
        textColor = Colors.white;
        icon = Icons.info;
        break;
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 12),
          Text(
            message,
            style: TextStyle(color: textColor, fontSize: 14),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: 12),
            GestureDetector(
              onTap: onDismiss,
              child: Icon(Icons.close, color: textColor, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}