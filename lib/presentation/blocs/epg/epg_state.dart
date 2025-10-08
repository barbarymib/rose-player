part of 'epg_cubit.dart';

class EpgState {
  final List<EpgChannel> channels;
  final Map<String, List<EpgProgram>> epgData;
  final Map<String, EpgProgram?> currentPrograms;
  final bool isLoading;
  final bool hasError;
  final String? errorMessage;

  const EpgState({
    required this.channels,
    required this.epgData,
    required this.currentPrograms,
    required this.isLoading,
    required this.hasError,
    this.errorMessage,
  });

  factory EpgState.initial() {
    return const EpgState(
      channels: [],
      epgData: {},
      currentPrograms: {},
      isLoading: true,
      hasError: false,
      errorMessage: null,
    );
  }

  EpgState copyWith({
    List<EpgChannel>? channels,
    Map<String, List<EpgProgram>>? epgData,
    Map<String, EpgProgram?>? currentPrograms,
    bool? isLoading,
    bool? hasError,
    String? errorMessage,
  }) {
    return EpgState(
      channels: channels ?? this.channels,
      epgData: epgData ?? this.epgData,
      currentPrograms: currentPrograms ?? this.currentPrograms,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is EpgState &&
      listEquals(other.channels, channels) &&
      mapEquals(other.epgData, epgData) &&
      mapEquals(other.currentPrograms, currentPrograms) &&
      other.isLoading == isLoading &&
      other.hasError == hasError &&
      other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return channels.hashCode ^
      epgData.hashCode ^
      currentPrograms.hashCode ^
      isLoading.hashCode ^
      hasError.hashCode ^
      errorMessage.hashCode;
  }

  @override
  String toString() {
    return 'EpgState(channels: ${channels.length}, epgData: ${epgData.length}, currentPrograms: ${currentPrograms.length}, isLoading: $isLoading, hasError: $hasError, errorMessage: $errorMessage)';
  }
}

// Helper functions for equality comparison
bool listEquals<T>(List<T>? a, List<T>? b) {
  if (a == null) return b == null;
  if (b == null || a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool mapEquals<K, V>(Map<K, V>? a, Map<K, V>? b) {
  if (a == null) return b == null;
  if (b == null || a.length != b.length) return false;
  for (final key in a.keys) {
    if (a[key] != b[key]) return false;
  }
  return true;
}