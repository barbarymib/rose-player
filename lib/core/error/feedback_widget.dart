import 'package:flutter/material.dart';
import 'package:rose_player/core/error/error_handler.dart';
import 'package:rose_player/core/localization/app_localizations.dart';

class FeedbackWidget extends StatefulWidget {
  final Widget child;

  const FeedbackWidget({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<FeedbackWidget> createState() => _FeedbackWidgetState();
}

class _FeedbackWidgetState extends State<FeedbackWidget> with TickerProviderStateMixin {
  final ErrorHandler _errorHandler = ErrorHandler();
  OverlayEntry? _currentOverlay;
  Timer? _dismissTimer;
  AnimationController? _animationController;
  
  @override
  void initState() {
    super.initState();
    _setupErrorHandling();
  }

  void _setupErrorHandling() {
    _errorHandler.errorStream.listen(_showError);
    _errorHandler.successStream.listen(_showSuccess);
    _errorHandler.infoStream.listen(_showInfo);
    _errorHandler.warningStream.listen(_showWarning);
  }

  void _showError(AppError error) {
    _showFeedback(
      title: error.title ?? AppLocalizations.of(context).error,
      message: error.message,
      icon: Icons.error_outline,
      backgroundColor: Colors.red.shade600,
      actionLabel: error.actionLabel,
      onAction: error.onAction,
      autoDismissDuration: error.autoDismissDuration ?? const Duration(seconds: 5),
    );
  }

  void _showSuccess(String message) {
    _showFeedback(
      title: AppLocalizations.of(context).success,
      message: message,
      icon: Icons.check_circle_outline,
      backgroundColor: Colors.green.shade600,
      autoDismissDuration: const Duration(seconds: 3),
    );
  }

  void _showInfo(String message) {
    if (message.startsWith('LOADING:')) {
      _showLoading(message.substring(8));
      return;
    } else if (message == 'HIDE_LOADING') {
      _hideLoading();
      return;
    }

    _showFeedback(
      title: AppLocalizations.of(context).info,
      message: message,
      icon: Icons.info_outline,
      backgroundColor: Colors.blue.shade600,
      autoDismissDuration: const Duration(seconds: 4),
    );
  }

  void _showWarning(String message) {
    _showFeedback(
      title: AppLocalizations.of(context).warning,
      message: message,
      icon: Icons.warning_amber_outlined,
      backgroundColor: Colors.orange.shade600,
      autoDismissDuration: const Duration(seconds: 4),
    );
  }

  void _showLoading(String message) {
    _hideCurrentOverlay();
    
    final overlay = Overlay.of(context);
    if (overlay == null) return;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _currentOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 20,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(
                parent: _animationController!,
                curve: Curves.easeOutBack,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade800.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_currentOverlay!);
    _animationController!.forward();
  }

  void _hideLoading() {
    _hideCurrentOverlay();
  }

  void _showFeedback({
    required String title,
    required String message,
    required IconData icon,
    required Color backgroundColor,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration autoDismissDuration,
  }) {
    _hideCurrentOverlay();
    
    final overlay = Overlay.of(context);
    if (overlay == null) return;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _currentOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 20,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(
                parent: _animationController!,
                curve: Curves.easeOutBack,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(icon, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (actionLabel != null) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        _hideCurrentOverlay();
                        if (onAction != null) {
                          onAction();
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: Text(actionLabel),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_currentOverlay!);
    _animationController!.forward();

    // Auto-dismiss timer
    _dismissTimer = Timer(autoDismissDuration, () {
      _hideCurrentOverlay();
    });
  }

  void _hideCurrentOverlay() {
    _dismissTimer?.cancel();
    if (_currentOverlay != null) {
      _animationController?.reverse().then((_) {
        _currentOverlay?.remove();
        _currentOverlay = null;
        _animationController?.dispose();
        _animationController = null;
      });
    }
  }

  @override
  void dispose() {
    _hideCurrentOverlay();
    _dismissTimer?.cancel();
    _animationController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}