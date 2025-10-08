import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Handles TV remote control input and navigation
class TvRemoteHandler {
  static final TvRemoteHandler _instance = TvRemoteHandler._internal();
  factory TvRemoteHandler() => _instance;
  TvRemoteHandler._internal();

  final Map<String, VoidCallback> _keyHandlers = {};
  bool _isEnabled = true;

  /// Enable/disable remote handling
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
  }

  /// Register a key handler
  void registerKeyHandler(String key, VoidCallback handler) {
    _keyHandlers[key] = handler;
  }

  /// Unregister a key handler
  void unregisterKeyHandler(String key) {
    _keyHandlers.remove(key);
  }

  /// Clear all key handlers
  void clearKeyHandlers() {
    _keyHandlers.clear();
  }

  /// Handle raw key events
  bool handleKeyEvent(RawKeyEvent event) {
    if (!_isEnabled) return false;
    
    if (event is RawKeyDownEvent) {
      final keyLabel = event.logicalKey.keyLabel;
      final debugName = event.logicalKey.debugName;
      
      // Map common TV remote keys
      String? mappedKey;
      
      // Directional keys
      if (keyLabel == 'Arrow Up' || debugName?.contains('ARROW_UP') == true) {
        mappedKey = 'DPAD_UP';
      } else if (keyLabel == 'Arrow Down' || debugName?.contains('ARROW_DOWN') == true) {
        mappedKey = 'DPAD_DOWN';
      } else if (keyLabel == 'Arrow Left' || debugName?.contains('ARROW_LEFT') == true) {
        mappedKey = 'DPAD_LEFT';
      } else if (keyLabel == 'Arrow Right' || debugName?.contains('ARROW_RIGHT') == true) {
        mappedKey = 'DPAD_RIGHT';
      }
      // Select/OK button
      else if (keyLabel == 'Enter' || keyLabel == ' ' || debugName?.contains('SELECT') == true || debugName?.contains('OK') == true) {
        mappedKey = 'DPAD_CENTER';
      }
      // Back button
      else if (keyLabel == 'Escape' || debugName?.contains('BACK') == true) {
        mappedKey = 'BACK';
      }
      // Menu button
      else if (debugName?.contains('MENU') == true) {
        mappedKey = 'MENU';
      }
      // Home button
      else if (debugName?.contains('HOME') == true) {
        mappedKey = 'HOME';
      }
      // Media keys
      else if (debugName?.contains('PLAY') == true) {
        mappedKey = 'MEDIA_PLAY';
      } else if (debugName?.contains('PAUSE') == true) {
        mappedKey = 'MEDIA_PAUSE';
      } else if (debugName?.contains('STOP') == true) {
        mappedKey = 'MEDIA_STOP';
      } else if (debugName?.contains('REWIND') == true) {
        mappedKey = 'MEDIA_REWIND';
      } else if (debugName?.contains('FAST_FORWARD') == true) {
        mappedKey = 'MEDIA_FAST_FORWARD';
      }
      
      if (mappedKey != null && _keyHandlers.containsKey(mappedKey)) {
        _keyHandlers[mappedKey]!();
        return true; // Event handled
      }
      
      // Try direct key label if no mapping found
      if (_keyHandlers.containsKey(keyLabel)) {
        _keyHandlers[keyLabel]!();
        return true;
      }
    }
    
    return false; // Event not handled
  }

  /// Create a TV remote aware widget
  static Widget createRemoteAwareWidget({
    required Widget child,
    Map<String, VoidCallback>? keyHandlers,
  }) {
    return _TvRemoteAwareWidget(
      child: child,
      keyHandlers: keyHandlers ?? {},
    );
  }
}

/// Widget that handles TV remote input
class _TvRemoteAwareWidget extends StatefulWidget {
  final Widget child;
  final Map<String, VoidCallback> keyHandlers;

  const _TvRemoteAwareWidget({
    Key? key,
    required this.child,
    required this.keyHandlers,
  }) : super(key: key);

  @override
  State<_TvRemoteAwareWidget> createState() => _TvRemoteAwareWidgetState();
}

class _TvRemoteAwareWidgetState extends State<_TvRemoteAwareWidget> {
  late final TvRemoteHandler _remoteHandler;

  @override
  void initState() {
    super.initState();
    _remoteHandler = TvRemoteHandler();
    widget.keyHandlers.forEach((key, handler) {
      _remoteHandler.registerKeyHandler(key, handler);
    });
  }

  @override
  void dispose() {
    widget.keyHandlers.forEach((key, _) {
      _remoteHandler.unregisterKeyHandler(key);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      focusNode: FocusNode(),
      autofocus: true,
      onKey: (event) {
        _remoteHandler.handleKeyEvent(event);
      },
      child: widget.child,
    );
  }
}

/// Mixin for TV remote navigation in widgets
mixin TvRemoteNavigation<T extends StatefulWidget> on State<T> {
  final TvRemoteHandler _remoteHandler = TvRemoteHandler();
  final Map<String, VoidCallback> _navigationHandlers = {};

  @override
  void initState() {
    super.initState();
    _setupNavigationHandlers();
    _registerNavigationHandlers();
  }

  @override
  void dispose() {
    _unregisterNavigationHandlers();
    super.dispose();
  }

  /// Setup navigation handlers - override in implementing classes
  void _setupNavigationHandlers() {
    // Default implementation - can be overridden
  }

  void _registerNavigationHandlers() {
    _navigationHandlers.forEach((key, handler) {
      _remoteHandler.registerKeyHandler(key, handler);
    });
  }

  void _unregisterNavigationHandlers() {
    _navigationHandlers.forEach((key, _) {
      _remoteHandler.unregisterKeyHandler(key);
    });
  }

  /// Add a navigation handler
  void addNavigationHandler(String key, VoidCallback handler) {
    _navigationHandlers[key] = handler;
    _remoteHandler.registerKeyHandler(key, handler);
  }

  /// Remove a navigation handler
  void removeNavigationHandler(String key) {
    _navigationHandlers.remove(key);
    _remoteHandler.unregisterKeyHandler(key);
  }

  /// Navigate to next focus
  void navigateNext() {
    FocusScope.of(context).nextFocus();
  }

  /// Navigate to previous focus
  void navigatePrevious() {
    FocusScope.of(context).previousFocus();
  }

  /// Trigger current focus
  void triggerCurrentFocus() {
    if (FocusManager.instance.primaryFocus?.hasPrimaryFocus == true) {
      // Try to trigger the focused widget
      final focusNode = FocusManager.instance.primaryFocus;
      if (focusNode is FocusNode) {
        focusNode.unfocus();
        focusNode.requestFocus();
      }
    }
  }

  /// Go back
  void goBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }
}

/// TV-optimized focusable widget
class TvFocusableWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback? onSelect;
  final VoidCallback? onBack;
  final bool autofocus;
  final FocusNode? focusNode;

  const TvFocusableWidget({
    Key? key,
    required this.child,
    this.onSelect,
    this.onBack,
    this.autofocus = false,
    this.focusNode,
  }) : super(key: key);

  @override
  State<TvFocusableWidget> createState() => _TvFocusableWidgetState();
}

class _TvFocusableWidgetState extends State<TvFocusableWidget> with TvRemoteNavigation {
  late FocusNode _focusNode;
  bool _hasFocus = false;

  @override
  void initState() {
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
    super.initState();
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  @override
  void _setupNavigationHandlers() {
    if (widget.onSelect != null) {
      addNavigationHandler('DPAD_CENTER', widget.onSelect!);
    }
    if (widget.onBack != null) {
      addNavigationHandler('BACK', widget.onBack!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      child: AnimatedScale(
        scale: _hasFocus ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            border: Border.all(
              color: _hasFocus ? Theme.of(context).colorScheme.primary : Colors.transparent,
              width: _hasFocus ? 3.0 : 0.0,
            ),
            borderRadius: BorderRadius.circular(8.0),
            boxShadow: _hasFocus
                ? [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                      blurRadius: 10.0,
                      spreadRadius: 2.0,
                    ),
                  ]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}