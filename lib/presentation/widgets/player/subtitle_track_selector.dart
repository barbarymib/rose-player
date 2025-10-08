import 'package:flutter/material.dart';
import 'package:rose_player/core/subtitle/subtitle_controller.dart';
import 'package:rose_player/core/subtitle/subtitle_model.dart';

/// Widget for selecting subtitle tracks
class SubtitleTrackSelector extends StatefulWidget {
  final SubtitleController controller;
  final VoidCallback? onDismiss;
  final bool showSettings;

  const SubtitleTrackSelector({
    Key? key,
    required this.controller,
    this.onDismiss,
    this.showSettings = true,
  }) : super(key: key);

  @override
  State<SubtitleTrackSelector> createState() => _SubtitleTrackSelectorState();
}

class _SubtitleTrackSelectorState extends State<SubtitleTrackSelector> {
  List<SubtitleTrack> _tracks = [];
  SubtitleTrack? _selectedTrack;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTracks();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {
        _selectedTrack = widget.controller.selectedTrack;
      });
    }
  }

  Future<void> _loadTracks() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final tracks = await widget.controller.getAvailableTracks();
      setState(() {
        _tracks = tracks;
        _selectedTrack = widget.controller.selectedTrack;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load subtitle tracks: $e')),
      );
    }
  }

  void _selectTrack(SubtitleTrack? track) {
    widget.controller.selectTrack(track);
    widget.onDismiss?.call();
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => SubtitleSettingsDialog(
        controller: widget.controller,
      ),
    );
  }

  void _loadFromUrl() {
    final urlController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Load Subtitle from URL'),
        content: TextField(
          controller: urlController,
          decoration: const InputDecoration(
            labelText: 'Subtitle URL',
            hintText: 'https://example.com/subtitles.srt',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final url = urlController.text.trim();
              if (url.isNotEmpty) {
                Navigator.of(context).pop();
                await _addSubtitleFromUrl(url);
              }
            },
            child: const Text('Load'),
          ),
        ],
      ),
    );
  }

  Future<void> _addSubtitleFromUrl(String url) async {
    try {
      await widget.controller.addSubtitleFromUrl(url);
      await _loadTracks();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load subtitle: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(),
          const Divider(),
          if (_isLoading) ...[
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          ] else ...[
            _buildTrackList(),
          ],
          if (widget.showSettings) ...[
            const Divider(),
            _buildActionButtons(),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.subtitles, size: 24),
          const SizedBox(width: 8),
          const Text(
            'Subtitles',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: widget.onDismiss,
          ),
        ],
      ),
    );
  }

  Widget _buildTrackList() {
    return Flexible(
      child: ListView(
        shrinkWrap: true,
        children: [
          // "Off" option
          ListTile(
            leading: Icon(
              _selectedTrack == null ? Icons.radio_button_on : Icons.radio_button_off,
              color: _selectedTrack == null ? Theme.of(context).primaryColor : null,
            ),
            title: const Text('Off'),
            onTap: () => _selectTrack(null),
            selected: _selectedTrack == null,
          ),
          
          // Available tracks
          ..._tracks.map((track) => _buildTrackItem(track)),
        ],
      ),
    );
  }

  Widget _buildTrackItem(SubtitleTrack track) {
    final isSelected = _selectedTrack?.id == track.id;
    
    return ListTile(
      leading: Icon(
        isSelected ? Icons.radio_button_on : Icons.radio_button_off,
        color: isSelected ? Theme.of(context).primaryColor : null,
      ),
      title: Text(track.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (track.language != null) Text(track.language!),
          if (track.isDefault) const Text('Default', style: TextStyle(fontStyle: FontStyle.italic)),
          if (track.isForced) const Text('Forced', style: TextStyle(fontStyle: FontStyle.italic)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (track.format != null) ...[
            Chip(
              label: Text(track.format!.toUpperCase()),
              backgroundColor: Colors.grey[200],
              labelStyle: const TextStyle(fontSize: 10),
            ),
            const SizedBox(width: 4),
          ],
          if (track.source == SubtitleSource.network)
            const Icon(Icons.cloud_download, size: 16, color: Colors.grey),
        ],
      ),
      onTap: () => _selectTrack(track),
      selected: isSelected,
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          TextButton.icon(
            icon: const Icon(Icons.settings),
            label: const Text('Settings'),
            onPressed: _showSettingsDialog,
          ),
          TextButton.icon(
            icon: const Icon(Icons.link),
            label: const Text('Load URL'),
            onPressed: _loadFromUrl,
          ),
          TextButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            onPressed: _loadTracks,
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for subtitle track selection
class SubtitleTrackBottomSheet extends StatelessWidget {
  final SubtitleController controller;

  const SubtitleTrackBottomSheet({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SubtitleTrackSelector(
        controller: controller,
        onDismiss: () => Navigator.of(context).pop(),
      ),
    );
  }
}

/// Dialog for subtitle track selection
class SubtitleTrackDialog extends StatelessWidget {
  final SubtitleController controller;

  const SubtitleTrackDialog({
    Key? key,
    required this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
        child: SubtitleTrackSelector(
          controller: controller,
          onDismiss: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

/// Floating action button for subtitle control
class SubtitleFAB extends StatelessWidget {
  final SubtitleController controller;
  final VoidCallback? onPressed;
  final bool showBadge;

  const SubtitleFAB({
    Key? key,
    required this.controller,
    this.onPressed,
    this.showBadge = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<SubtitleCue?>(
      stream: controller.subtitleStream,
      builder: (context, snapshot) {
        final hasActiveSubtitle = snapshot.hasData && controller.settings.enabled;
        final isSelected = controller.selectedTrack != null;
        
        return FloatingActionButton(
          mini: true,
          backgroundColor: isSelected 
              ? Theme.of(context).primaryColor
              : Theme.of(context).disabledColor,
          onPressed: onPressed,
          child: Stack(
            children: [
              const Icon(Icons.subtitles, size: 24),
              if (showBadge && hasActiveSubtitle)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}