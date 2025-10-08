import 'package:flutter/material.dart';
import 'package:rose_player/core/localization/app_localizations.dart';

class RetryWidget extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;
  final IconData? icon;
  final Color? iconColor;
  final Color? backgroundColor;
  final bool showGradient;

  const RetryWidget({
    Key? key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.icon,
    this.iconColor,
    this.backgroundColor,
    this.showGradient = true,
  }) : super(key: key);

  factory RetryWidget.networkError({
    required BuildContext context,
    required VoidCallback onRetry,
    String? customMessage,
  }) {
    final localizations = AppLocalizations.of(context);
    return RetryWidget(
      title: localizations.networkError,
      message: customMessage ?? localizations.networkErrorMessage,
      onRetry: onRetry,
      icon: Icons.wifi_off,
      iconColor: Colors.red,
      backgroundColor: Colors.red.shade50,
    );
  }

  factory RetryWidget.serverError({
    required BuildContext context,
    required VoidCallback onRetry,
    String? customMessage,
  }) {
    final localizations = AppLocalizations.of(context);
    return RetryWidget(
      title: localizations.serverError,
      message: customMessage ?? localizations.tryAgainLater,
      onRetry: onRetry,
      icon: Icons.cloud_off,
      iconColor: Colors.orange,
      backgroundColor: Colors.orange.shade50,
    );
  }

  factory RetryWidget.genericError({
    required BuildContext context,
    required VoidCallback onRetry,
    String? customTitle,
    String? customMessage,
  }) {
    final localizations = AppLocalizations.of(context);
    return RetryWidget(
      title: customTitle ?? localizations.error,
      message: customMessage ?? localizations.tryAgainLater,
      onRetry: onRetry,
      icon: Icons.error_outline,
      iconColor: Colors.red,
      backgroundColor: Colors.red.shade50,
    );
  }

  factory RetryWidget.emptyState({
    required BuildContext context,
    required VoidCallback onRetry,
    String? customTitle,
    String? customMessage,
    IconData? customIcon,
  }) {
    final localizations = AppLocalizations.of(context);
    return RetryWidget(
      title: customTitle ?? localizations.noContentAvailable,
      message: customMessage ?? localizations.tapToRefresh,
      onRetry: onRetry,
      icon: customIcon ?? Icons.inbox_outlined,
      iconColor: Colors.grey,
      backgroundColor: Colors.grey.shade50,
      showGradient: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor ?? Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        gradient: showGradient
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (backgroundColor ?? Theme.of(context).cardColor).withOpacity(0.8),
                  (backgroundColor ?? Theme.of(context).cardColor).withOpacity(0.6),
                ],
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon ?? Icons.error_outline,
            size: 64,
            color: iconColor ?? Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineSmall?.color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(localizations.retry),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
          ),
        ],
      ),
    );
  }
}

class RetryWidgetWithAnimation extends StatefulWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;
  final IconData? icon;
  final Color? iconColor;
  final Color? backgroundColor;

  const RetryWidgetWithAnimation({
    Key? key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.icon,
    this.iconColor,
    this.backgroundColor,
  }) : super(key: key);

  @override
  State<RetryWidgetWithAnimation> createState() => _RetryWidgetWithAnimationState();
}

class _RetryWidgetWithAnimationState extends State<RetryWidgetWithAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: RetryWidget(
              title: widget.title,
              message: widget.message,
              onRetry: widget.onRetry,
              icon: widget.icon,
              iconColor: widget.iconColor,
              backgroundColor: widget.backgroundColor,
            ),
          ),
        );
      },
    );
  }
}