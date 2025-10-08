import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rose_player/core/localization/app_localizations.dart';
import 'failures.dart';

enum ErrorSeverity { low, medium, high, critical }

enum ErrorType {
  network,
  server,
  authentication,
  validation,
  parsing,
  cache,
  device,
  playlist,
  unknown
}

class AppError {
  final String message;
  final String? title;
  final ErrorType type;
  final ErrorSeverity severity;
  final dynamic originalError;
  final StackTrace? stackTrace;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration? autoDismissDuration;

  const AppError({
    required this.message,
    this.title,
    required this.type,
    this.severity = ErrorSeverity.medium,
    this.originalError,
    this.stackTrace,
    this.actionLabel,
    this.onAction,
    this.autoDismissDuration,
  });

  factory AppError.fromFailure(Failure failure, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    if (failure is NetworkFailure) {
      return AppError(
        title: localizations.networkError,
        message: localizations.networkErrorMessage,
        type: ErrorType.network,
        severity: ErrorSeverity.high,
        actionLabel: localizations.retry,
      );
    } else if (failure is ServerFailure) {
      return AppError(
        title: localizations.serverError,
        message: failure.message,
        type: ErrorType.server,
        severity: ErrorSeverity.high,
        actionLabel: localizations.retry,
      );
    } else if (failure is AuthenticationFailure) {
      return AppError(
        title: localizations.accessDenied,
        message: failure.message,
        type: ErrorType.authentication,
        severity: ErrorSeverity.critical,
        actionLabel: localizations.contactSupport,
      );
    } else if (failure is ValidationFailure) {
      return AppError(
        title: localizations.error,
        message: failure.message,
        type: ErrorType.validation,
        severity: ErrorSeverity.low,
      );
    } else if (failure is ParsingFailure) {
      return AppError(
        title: localizations.parsingError,
        message: failure.message,
        type: ErrorType.parsing,
        severity: ErrorSeverity.medium,
      );
    } else if (failure is CacheFailure) {
      return AppError(
        title: localizations.error,
        message: failure.message,
        type: ErrorType.cache,
        severity: ErrorSeverity.low,
      );
    } else if (failure is DeviceFailure) {
      return AppError(
        title: localizations.error,
        message: failure.message,
        type: ErrorType.device,
        severity: ErrorSeverity.high,
      );
    } else if (failure is PlaylistFailure) {
      return AppError(
        title: localizations.playlistError,
        message: failure.message,
        type: ErrorType.playlist,
        severity: ErrorSeverity.medium,
      );
    }
    
    return AppError(
      title: localizations.unknownError,
      message: failure.message,
      type: ErrorType.unknown,
      severity: ErrorSeverity.medium,
    );
  }

  AppError copyWith({
    String? message,
    String? title,
    ErrorType? type,
    ErrorSeverity? severity,
    dynamic originalError,
    StackTrace? stackTrace,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? autoDismissDuration,
  }) {
    return AppError(
      message: message ?? this.message,
      title: title ?? this.title,
      type: type ?? this.type,
      severity: severity ?? this.severity,
      originalError: originalError ?? this.originalError,
      stackTrace: stackTrace ?? this.stackTrace,
      actionLabel: actionLabel ?? this.actionLabel,
      onAction: onAction ?? this.onAction,
      autoDismissDuration: autoDismissDuration ?? this.autoDismissDuration,
    );
  }
}

class ErrorHandler {
  static final ErrorHandler _instance = ErrorHandler._internal();
  factory ErrorHandler() => _instance;
  ErrorHandler._internal();

  final StreamController<AppError> _errorStreamController = StreamController<AppError>.broadcast();
  final StreamController<String> _successStreamController = StreamController<String>.broadcast();
  final StreamController<String> _infoStreamController = StreamController<String>.broadcast();
  final StreamController<String> _warningStreamController = StreamController<String>.broadcast();

  Stream<AppError> get errorStream => _errorStreamController.stream;
  Stream<String> get successStream => _successStreamController.stream;
  Stream<String> get infoStream => _infoStreamController.stream;
  Stream<String> get warningStream => _warningStreamController.stream;

  void handleError(
    dynamic error, {
    StackTrace? stackTrace,
    BuildContext? context,
    String? customMessage,
    VoidCallback? onRetry,
  }) {
    AppError appError;

    if (error is Failure) {
      appError = AppError.fromFailure(error, context ?? _getCurrentContext());
    } else if (error is AppError) {
      appError = error;
    } else {
      appError = AppError(
        title: context != null ? AppLocalizations.of(context).error : 'Error',
        message: customMessage ?? error.toString(),
        type: ErrorType.unknown,
        severity: ErrorSeverity.medium,
        originalError: error,
        stackTrace: stackTrace,
        actionLabel: onRetry != null ? (context != null ? AppLocalizations.of(context).retry : 'Retry') : null,
        onAction: onRetry,
      );
    }

    if (onRetry != null) {
      appError = appError.copyWith(onAction: onRetry);
    }

    _errorStreamController.add(appError);
    _logError(appError);
  }

  void showSuccess(String message) {
    _successStreamController.add(message);
  }

  void showInfo(String message) {
    _infoStreamController.add(message);
  }

  void showWarning(String message) {
    _warningStreamController.add(message);
  }

  void showLoading(String message) {
    // This will be handled by the UI layer
    _infoStreamController.add('LOADING:$message');
  }

  void hideLoading() {
    // This will be handled by the UI layer
    _infoStreamController.add('HIDE_LOADING');
  }

  void _logError(AppError error) {
    // In a real app, you'd send this to your logging service
    print('Error: ${error.title ?? "Error"} - ${error.message}');
    if (error.stackTrace != null) {
      print('StackTrace: ${error.stackTrace}');
    }
  }

  BuildContext? _getCurrentContext() {
    // This would need to be implemented based on your app's navigation structure
    return null;
  }

  void dispose() {
    _errorStreamController.close();
    _successStreamController.close();
    _infoStreamController.close();
    _warningStreamController.close();
  }
}

// Extension methods for easier error handling
extension ErrorHandlingExtension on BuildContext {
  void showError(
    dynamic error, {
    StackTrace? stackTrace,
    String? customMessage,
    VoidCallback? onRetry,
  }) {
    ErrorHandler().handleError(
      error,
      context: this,
      stackTrace: stackTrace,
      customMessage: customMessage,
      onRetry: onRetry,
    );
  }

  void showSuccess(String message) {
    ErrorHandler().showSuccess(message);
  }

  void showInfo(String message) {
    ErrorHandler().showInfo(message);
  }

  void showWarning(String message) {
    ErrorHandler().showWarning(message);
  }

  void showLoading(String message) {
    ErrorHandler().showLoading(message);
  }

  void hideLoading() {
    ErrorHandler().hideLoading();
  }
}