import 'package:flutter/material.dart';
import 'package:rose_player/core/subtitle/subtitle_controller.dart';
import 'package:rose_player/core/subtitle/subtitle_model.dart';

/// Widget for displaying subtitles over video
class SubtitleWidget extends StatefulWidget {
  final SubtitleController controller;
  final double maxWidth;
  final double maxHeight;
  final EdgeInsets padding;
  final Alignment alignment;

  const SubtitleWidget({
    Key? key,
    required this.controller,
    this.maxWidth = double.infinity,
    this.maxHeight = double.infinity,
    this.padding = const EdgeInsets.all(16.0),
    this.alignment = Alignment.bottomCenter,
  }) : super(key: key);

  @override
  State<SubtitleWidget> createState() => _SubtitleWidgetState();
}

class _SubtitleWidgetState extends State<SubtitleWidget> {
  SubtitleCue? _currentCue;
  late SubtitleSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.controller.settings;
    _currentCue = widget.controller.currentCue;
    
    widget.controller.addListener(_onControllerChanged);
    widget.controller.subtitleStream.listen(_onSubtitleUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {
        _settings = widget.controller.settings;
        _currentCue = widget.controller.currentCue;
      });
    }
  }

  void _onSubtitleUpdate(SubtitleCue? cue) {
    if (mounted) {
      setState(() {
        _currentCue = cue;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_settings.enabled || _currentCue == null) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: _settings.verticalPosition > 0.5 
          ? Alignment.bottomCenter 
          : Alignment.topCenter,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth,
          maxHeight: widget.maxHeight,
        ),
        padding: widget.padding,
        child: _buildSubtitleText(_currentCue!.text),
      ),
    );
  }

  Widget _buildSubtitleText(String text) {
    final style = _buildTextStyle();
    final backgroundColor = _settings.showBackground 
        ? (_settings.style.backgroundColor ?? Colors.black).withOpacity(_settings.backgroundOpacity)
        : Colors.transparent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        text,
        style: style,
        textAlign: _settings.style.textAlign ?? TextAlign.center,
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
    );
  }

  TextStyle _buildTextStyle() {
    final baseStyle = _settings.style.merge(_currentCue?.styling != null 
        ? SubtitleStyle.fromJson(_currentCue!.styling!) 
        : null);

    return TextStyle(
      fontFamily: baseStyle.fontFamily ?? 'Roboto',
      fontSize: (baseStyle.fontSize ?? 24.0) * _settings.fontScale,
      color: (baseStyle.color ?? Colors.white).withOpacity(_settings.opacity),
      fontWeight: baseStyle.bold == true ? FontWeight.bold : FontWeight.normal,
      fontStyle: baseStyle.italic == true ? FontStyle.italic : FontStyle.normal,
      decoration: baseStyle.underline == true ? TextDecoration.underline : TextDecoration.none,
      shadows: _buildTextShadow(baseStyle),
    );
  }

  List<Shadow> _buildTextShadow(SubtitleStyle style) {
    if (style.outlineWidth != null && style.outlineColor != null) {
      return [
        Shadow(
          color: style.outlineColor!,
          blurRadius: style.outlineWidth!,
          offset: Offset.zero,
        ),
      ];
    }

    // Default shadow for better readability
    return const [
      Shadow(
        color: Colors.black,
        blurRadius: 4.0,
        offset: Offset(1.0, 1.0),
      ),
    ];
  }
}

/// Advanced subtitle widget with animation and styling options
class AnimatedSubtitleWidget extends StatefulWidget {
  final SubtitleController controller;
  final Duration fadeDuration;
  final Curve fadeCurve;
  final double maxWidth;
  final double maxHeight;
  final EdgeInsets padding;
  final Alignment alignment;

  const AnimatedSubtitleWidget({
    Key? key,
    required this.controller,
    this.fadeDuration = const Duration(milliseconds: 300),
    this.fadeCurve = Curves.easeInOut,
    this.maxWidth = double.infinity,
    this.maxHeight = double.infinity,
    this.padding = const EdgeInsets.all(16.0),
    this.alignment = Alignment.bottomCenter,
  }) : super(key: key);

  @override
  State<AnimatedSubtitleWidget> createState() => _AnimatedSubtitleWidgetState();
}

class _AnimatedSubtitleWidgetState extends State<AnimatedSubtitleWidget> {
  SubtitleCue? _currentCue;
  SubtitleCue? _previousCue;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _currentCue = widget.controller.currentCue;
    
    widget.controller.subtitleStream.listen(_onSubtitleUpdate);
  }

  void _onSubtitleUpdate(SubtitleCue? cue) {
    if (mounted) {
      setState(() {
        _previousCue = _currentCue;
        _currentCue = cue;
        _isVisible = cue != null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.settings.enabled) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: widget.alignment,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth,
          maxHeight: widget.maxHeight,
        ),
        padding: widget.padding,
        child: AnimatedSwitcher(
          duration: widget.fadeDuration,
          switchInCurve: widget.fadeCurve,
          switchOutCurve: widget.fadeCurve,
          child: _isVisible && _currentCue != null
              ? _buildAnimatedSubtitle(_currentCue!)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildAnimatedSubtitle(SubtitleCue cue) {
    return AnimatedOpacity(
      opacity: _isVisible ? 1.0 : 0.0,
      duration: widget.fadeDuration,
      curve: widget.fadeCurve,
      child: SubtitleContentWidget(
        cue: cue,
        settings: widget.controller.settings,
      ),
    );
  }
}

/// Widget for rendering subtitle content
class SubtitleContentWidget extends StatelessWidget {
  final SubtitleCue cue;
  final SubtitleSettings settings;

  const SubtitleContentWidget({
    Key? key,
    required this.cue,
    required this.settings,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final text = cue.text;
    final style = _buildTextStyle();
    final backgroundColor = settings.showBackground 
        ? (settings.style.backgroundColor ?? Colors.black).withOpacity(settings.backgroundOpacity)
        : Colors.transparent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: _buildTextContent(text, style),
    );
  }

  Widget _buildTextContent(String text, TextStyle style) {
    // Handle multi-line subtitles
    final lines = text.split('\n');
    
    if (lines.length == 1) {
      return Text(
        text,
        style: style,
        textAlign: settings.style.textAlign ?? TextAlign.center,
        softWrap: true,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: lines.map((line) => Text(
        line,
        style: style,
        textAlign: settings.style.textAlign ?? TextAlign.center,
        softWrap: true,
      )).toList(),
    );
  }

  TextStyle _buildTextStyle() {
    final baseStyle = settings.style.merge(cue.styling != null 
        ? SubtitleStyle.fromJson(cue.styling!) 
        : null);

    return TextStyle(
      fontFamily: baseStyle.fontFamily ?? 'Roboto',
      fontSize: (baseStyle.fontSize ?? 24.0) * settings.fontScale,
      color: (baseStyle.color ?? Colors.white).withOpacity(settings.opacity),
      fontWeight: baseStyle.bold == true ? FontWeight.bold : FontWeight.normal,
      fontStyle: baseStyle.italic == true ? FontStyle.italic : FontStyle.normal,
      decoration: baseStyle.underline == true ? TextDecoration.underline : TextDecoration.none,
      shadows: _buildTextShadow(baseStyle),
    );
  }

  List<Shadow> _buildTextShadow(SubtitleStyle style) {
    if (style.outlineWidth != null && style.outlineColor != null) {
      return [
        Shadow(
          color: style.outlineColor!,
          blurRadius: style.outlineWidth!,
          offset: Offset.zero,
        ),
      ];
    }

    return const [
      Shadow(
        color: Colors.black,
        blurRadius: 4.0,
        offset: Offset(1.0, 1.0),
      ),
    ];
  }
}

/// Subtitle settings dialog
class SubtitleSettingsDialog extends StatefulWidget {
  final SubtitleController controller;

  const SubtitleSettingsDialog({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  State<SubtitleSettingsDialog> createState() => _SubtitleSettingsDialogState();
}

class _SubtitleSettingsDialogState extends State<SubtitleSettingsDialog> {
  late SubtitleSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.controller.settings;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Subtitle Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Enable Subtitles'),
              value: _settings.enabled,
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(enabled: value);
                });
                widget.controller.updateSettings(_settings);
              },
            ),
            
            const SizedBox(height: 16),
            
            const Text('Font Size'),
            Slider(
              value: _settings.fontScale,
              min: 0.5,
              max: 2.0,
              divisions: 15,
              label: '${(_settings.fontScale * 100).toStringAsFixed(0)}%',
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(fontScale: value);
                });
                widget.controller.updateSettings(_settings);
              },
            ),
            
            const SizedBox(height: 16),
            
            const Text('Opacity'),
            Slider(
              value: _settings.opacity,
              min: 0.1,
              max: 1.0,
              divisions: 9,
              label: '${(_settings.opacity * 100).toStringAsFixed(0)}%',
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(opacity: value);
                });
                widget.controller.updateSettings(_settings);
              },
            ),
            
            const SizedBox(height: 16),
            
            const Text('Vertical Position'),
            Slider(
              value: _settings.verticalPosition,
              min: 0.1,
              max: 0.9,
              divisions: 8,
              label: '${(_settings.verticalPosition * 100).toStringAsFixed(0)}%',
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(verticalPosition: value);
                });
                widget.controller.updateSettings(_settings);
              },
            ),
            
            const SizedBox(height: 16),
            
            SwitchListTile(
              title: const Text('Show Background'),
              value: _settings.showBackground,
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(showBackground: value);
                });
                widget.controller.updateSettings(_settings);
              },
            ),
            
            if (_settings.showBackground) ...[
              const SizedBox(height: 16),
              const Text('Background Opacity'),
              Slider(
                value: _settings.backgroundOpacity,
                min: 0.1,
                max: 1.0,
                divisions: 9,
                label: '${(_settings.backgroundOpacity * 100).toStringAsFixed(0)}%',
                onChanged: (value) {
                  setState(() {
                    _settings = _settings.copyWith(backgroundOpacity: value);
                  });
                  widget.controller.updateSettings(_settings);
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}