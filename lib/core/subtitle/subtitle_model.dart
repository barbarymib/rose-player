import 'package:equatable/equatable.dart';

/// Represents a single subtitle cue
class SubtitleCue extends Equatable {
  final Duration startTime;
  final Duration endTime;
  final String text;
  final String? identifier;
  final Map<String, dynamic>? styling;
  final List<SubtitleStyle>? inlineStyles;

  const SubtitleCue({
    required this.startTime,
    required this.endTime,
    required this.text,
    this.identifier,
    this.styling,
    this.inlineStyles,
  });

  /// Check if this cue is active at the given time
  bool isActiveAt(Duration time) {
    return time >= startTime && time <= endTime;
  }

  /// Get the duration of this cue
  Duration get duration => endTime - startTime;

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'startTime': startTime.inMilliseconds,
      'endTime': endTime.inMilliseconds,
      'text': text,
      'identifier': identifier,
      'styling': styling,
      'inlineStyles': inlineStyles?.map((s) => s.toJson()).toList(),
    };
  }

  /// Create from JSON
  factory SubtitleCue.fromJson(Map<String, dynamic> json) {
    return SubtitleCue(
      startTime: Duration(milliseconds: json['startTime']),
      endTime: Duration(milliseconds: json['endTime']),
      text: json['text'],
      identifier: json['identifier'],
      styling: json['styling'],
      inlineStyles: json['inlineStyles']?.map<SubtitleStyle>((s) => SubtitleStyle.fromJson(s)).toList(),
    );
  }

  /// Copy with modifications
  SubtitleCue copyWith({
    Duration? startTime,
    Duration? endTime,
    String? text,
    String? identifier,
    Map<String, dynamic>? styling,
    List<SubtitleStyle>? inlineStyles,
  }) {
    return SubtitleCue(
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      text: text ?? this.text,
      identifier: identifier ?? this.identifier,
      styling: styling ?? this.styling,
      inlineStyles: inlineStyles ?? this.inlineStyles,
    );
  }

  @override
  List<Object?> get props => [
    startTime,
    endTime,
    text,
    identifier,
    styling,
    inlineStyles,
  ];

  @override
  bool get stringify => true;
}

/// Represents subtitle styling information
class SubtitleStyle extends Equatable {
  final String? fontFamily;
  final double? fontSize;
  final Color? color;
  final Color? backgroundColor;
  final bool? bold;
  final bool? italic;
  final bool? underline;
  final TextAlign? textAlign;
  final double? opacity;
  final double? outlineWidth;
  final Color? outlineColor;

  const SubtitleStyle({
    this.fontFamily,
    this.fontSize,
    this.color,
    this.backgroundColor,
    this.bold,
    this.italic,
    this.underline,
    this.textAlign,
    this.opacity,
    this.outlineWidth,
    this.outlineColor,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'fontFamily': fontFamily,
      'fontSize': fontSize,
      'color': color?.value,
      'backgroundColor': backgroundColor?.value,
      'bold': bold,
      'italic': italic,
      'underline': underline,
      'textAlign': textAlign?.name,
      'opacity': opacity,
      'outlineWidth': outlineWidth,
      'outlineColor': outlineColor?.value,
    };
  }

  /// Create from JSON
  factory SubtitleStyle.fromJson(Map<String, dynamic> json) {
    return SubtitleStyle(
      fontFamily: json['fontFamily'],
      fontSize: json['fontSize']?.toDouble(),
      color: json['color'] != null ? Color(json['color']) : null,
      backgroundColor: json['backgroundColor'] != null ? Color(json['backgroundColor']) : null,
      bold: json['bold'],
      italic: json['italic'],
      underline: json['underline'],
      textAlign: json['textAlign'] != null ? TextAlign.values.firstWhere((e) => e.name == json['textAlign']) : null,
      opacity: json['opacity']?.toDouble(),
      outlineWidth: json['outlineWidth']?.toDouble(),
      outlineColor: json['outlineColor'] != null ? Color(json['outlineColor']) : null,
    );
  }

  /// Merge with another style (this takes precedence)
  SubtitleStyle merge(SubtitleStyle? other) {
    if (other == null) return this;

    return SubtitleStyle(
      fontFamily: fontFamily ?? other.fontFamily,
      fontSize: fontSize ?? other.fontSize,
      color: color ?? other.color,
      backgroundColor: backgroundColor ?? other.backgroundColor,
      bold: bold ?? other.bold,
      italic: italic ?? other.italic,
      underline: underline ?? other.underline,
      textAlign: textAlign ?? other.textAlign,
      opacity: opacity ?? other.opacity,
      outlineWidth: outlineWidth ?? other.outlineWidth,
      outlineColor: outlineColor ?? other.outlineColor,
    );
  }

  @override
  List<Object?> get props => [
    fontFamily,
    fontSize,
    color,
    backgroundColor,
    bold,
    italic,
    underline,
    textAlign,
    opacity,
    outlineWidth,
    outlineColor,
  ];

  @override
  bool get stringify => true;
}

/// Represents a complete subtitle track
class SubtitleTrack extends Equatable {
  final String id;
  final String language;
  final String? label;
  final String? format;
  final bool isDefault;
  final bool isForced;
  final String? sourceUrl;
  final List<SubtitleCue> cues;
  final SubtitleStyle? defaultStyle;
  final Map<String, dynamic>? metadata;

  const SubtitleTrack({
    required this.id,
    required this.language,
    this.label,
    this.format,
    this.isDefault = false,
    this.isForced = false,
    this.sourceUrl,
    required this.cues,
    this.defaultStyle,
    this.metadata,
  });

  /// Get active cue at given time
  SubtitleCue? getActiveCueAt(Duration time) {
    try {
      return cues.firstWhere((cue) => cue.isActiveAt(time));
    } catch (e) {
      return null;
    }
  }

  /// Get all active cues at given time (for overlapping subtitles)
  List<SubtitleCue> getActiveCuesAt(Duration time) {
    return cues.where((cue) => cue.isActiveAt(time)).toList();
  }

  /// Get cue by identifier
  SubtitleCue? getCueById(String identifier) {
    try {
      return cues.firstWhere((cue) => cue.identifier == identifier);
    } catch (e) {
      return null;
    }
  }

  /// Get total duration
  Duration? get totalDuration {
    if (cues.isEmpty) return null;
    return cues.map((cue) => cue.endTime).reduce((a, b) => a > b ? a : b);
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'language': language,
      'label': label,
      'format': format,
      'isDefault': isDefault,
      'isForced': isForced,
      'sourceUrl': sourceUrl,
      'cues': cues.map((cue) => cue.toJson()).toList(),
      'defaultStyle': defaultStyle?.toJson(),
      'metadata': metadata,
    };
  }

  /// Create from JSON
  factory SubtitleTrack.fromJson(Map<String, dynamic> json) {
    return SubtitleTrack(
      id: json['id'],
      language: json['language'],
      label: json['label'],
      format: json['format'],
      isDefault: json['isDefault'] ?? false,
      isForced: json['isForced'] ?? false,
      sourceUrl: json['sourceUrl'],
      cues: (json['cues'] as List).map((cue) => SubtitleCue.fromJson(cue)).toList(),
      defaultStyle: json['defaultStyle'] != null ? SubtitleStyle.fromJson(json['defaultStyle']) : null,
      metadata: json['metadata'],
    );
  }

  /// Copy with modifications
  SubtitleTrack copyWith({
    String? id,
    String? language,
    String? label,
    String? format,
    bool? isDefault,
    bool? isForced,
    String? sourceUrl,
    List<SubtitleCue>? cues,
    SubtitleStyle? defaultStyle,
    Map<String, dynamic>? metadata,
  }) {
    return SubtitleTrack(
      id: id ?? this.id,
      language: language ?? this.language,
      label: label ?? this.label,
      format: format ?? this.format,
      isDefault: isDefault ?? this.isDefault,
      isForced: isForced ?? this.isForced,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      cues: cues ?? this.cues,
      defaultStyle: defaultStyle ?? this.defaultStyle,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [
    id,
    language,
    label,
    format,
    isDefault,
    isForced,
    sourceUrl,
    cues,
    defaultStyle,
    metadata,
  ];

  @override
  bool get stringify => true;
}

/// Represents subtitle settings and preferences
class SubtitleSettings extends Equatable {
  final bool enabled;
  final String? selectedTrackId;
  final SubtitleStyle style;
  final double opacity;
  final double verticalPosition;
  final bool showBackground;
  final double backgroundOpacity;
  final double fontScale;
  final bool autoSelectLanguage;
  final List<String> preferredLanguages;

  const SubtitleSettings({
    this.enabled = true,
    this.selectedTrackId,
    this.style = const SubtitleStyle(),
    this.opacity = 1.0,
    this.verticalPosition = 0.8,
    this.showBackground = true,
    this.backgroundOpacity = 0.7,
    this.fontScale = 1.0,
    this.autoSelectLanguage = true,
    this.preferredLanguages = const ['en'],
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'selectedTrackId': selectedTrackId,
      'style': style.toJson(),
      'opacity': opacity,
      'verticalPosition': verticalPosition,
      'showBackground': showBackground,
      'backgroundOpacity': backgroundOpacity,
      'fontScale': fontScale,
      'autoSelectLanguage': autoSelectLanguage,
      'preferredLanguages': preferredLanguages,
    };
  }

  /// Create from JSON
  factory SubtitleSettings.fromJson(Map<String, dynamic> json) {
    return SubtitleSettings(
      enabled: json['enabled'] ?? true,
      selectedTrackId: json['selectedTrackId'],
      style: json['style'] != null ? SubtitleStyle.fromJson(json['style']) : const SubtitleStyle(),
      opacity: json['opacity']?.toDouble() ?? 1.0,
      verticalPosition: json['verticalPosition']?.toDouble() ?? 0.8,
      showBackground: json['showBackground'] ?? true,
      backgroundOpacity: json['backgroundOpacity']?.toDouble() ?? 0.7,
      fontScale: json['fontScale']?.toDouble() ?? 1.0,
      autoSelectLanguage: json['autoSelectLanguage'] ?? true,
      preferredLanguages: List<String>.from(json['preferredLanguages'] ?? ['en']),
    );
  }

  /// Copy with modifications
  SubtitleSettings copyWith({
    bool? enabled,
    String? selectedTrackId,
    SubtitleStyle? style,
    double? opacity,
    double? verticalPosition,
    bool? showBackground,
    double? backgroundOpacity,
    double? fontScale,
    bool? autoSelectLanguage,
    List<String>? preferredLanguages,
  }) {
    return SubtitleSettings(
      enabled: enabled ?? this.enabled,
      selectedTrackId: selectedTrackId ?? this.selectedTrackId,
      style: style ?? this.style,
      opacity: opacity ?? this.opacity,
      verticalPosition: verticalPosition ?? this.verticalPosition,
      showBackground: showBackground ?? this.showBackground,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      fontScale: fontScale ?? this.fontScale,
      autoSelectLanguage: autoSelectLanguage ?? this.autoSelectLanguage,
      preferredLanguages: preferredLanguages ?? this.preferredLanguages,
    );
  }

  @override
  List<Object?> get props => [
    enabled,
    selectedTrackId,
    style,
    opacity,
    verticalPosition,
    showBackground,
    backgroundOpacity,
    fontScale,
    autoSelectLanguage,
    preferredLanguages,
  ];

  @override
  bool get stringify => true;
}