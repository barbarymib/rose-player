import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rose_player/core/parental/parental_controls.dart';
import 'package:local_auth/local_auth.dart';

/// Parental controls setup widget
class ParentalControlsSetupWidget extends StatefulWidget {
  final ParentalControls controller;
  final VoidCallback? onComplete;

  const ParentalControlsSetupWidget({
    Key? key,
    required this.controller,
    this.onComplete,
  }) : super(key: key);

  @override
  State<ParentalControlsSetupWidget> createState() => _ParentalControlsSetupWidgetState();
}

class _ParentalControlsSetupWidgetState extends State<ParentalControlsSetupWidget> {
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSettingUp = false;
  bool _useBiometric = false;
  ContentRating _maxRating = ContentRating.allAges;
  final Set<String> _blockedCategories = {};
  final Set<String> _blockedChannels = {};
  final Set<String> _blockedKeywords = {};

  @override
  void initState() {
    super.initState();
    _loadCurrentSettings();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _loadCurrentSettings() {
    final settings = widget.controller.settings;
    setState(() {
      _maxRating = settings.maxRating;
      _blockedCategories.addAll(settings.blockedCategories);
      _blockedChannels.addAll(settings.blockedChannels);
      _blockedKeywords.addAll(settings.blockedKeywords);
      _useBiometric = settings.biometricAuth;
    });
  }

  Future<void> _setupParentalControls() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSettingUp = true;
    });

    try {
      // Set PIN
      final pin = _pinController.text;
      await widget.controller.setPin(pin);

      // Update settings
      final newSettings = ParentalSettings(
        enabled: true,
        maxRating: _maxRating,
        requirePinForPlayback: true,
        requirePinForSettings: true,
        blockLiveTV: false,
        blockPurchases: true,
        blockedCategories: _blockedCategories.toList(),
        blockedChannels: _blockedChannels.toList(),
        blockedKeywords: _blockedKeywords.toList(),
        biometricAuth: _useBiometric,
        pinRequired: true,
      );

      await widget.controller.updateSettings(newSettings);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Parental controls set up successfully')),
        );
        widget.onComplete?.call();
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() {
        _isSettingUp = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parental Controls Setup'),
        actions: [
          if (widget.controller.isActive) ...[
            IconButton(
              icon: const Icon(Icons.lock_reset),
              onPressed: _showResetDialog,
              tooltip: 'Reset PIN',
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _showDisableDialog,
              tooltip: 'Disable Controls',
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPinSetupSection(),
              const SizedBox(height: 24),
              _buildContentRestrictionsSection(),
              const SizedBox(height: 24),
              _buildAdvancedSettingsSection(),
              const SizedBox(height: 32),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinSetupSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PIN Setup',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'Enter PIN',
                hintText: 'Enter 4-6 digit PIN',
                prefixIcon: Icon(Icons.lock),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              obscureText: true,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a PIN';
                }
                if (value.length < 4) {
                  return 'PIN must be at least 4 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmPinController,
              decoration: const InputDecoration(
                labelText: 'Confirm PIN',
                hintText: 'Re-enter your PIN',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              obscureText: true,
              validator: (value) {
                if (value != _pinController.text) {
                  return 'PINs do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Use Biometric Authentication'),
              subtitle: const Text('Use fingerprint or face recognition when available'),
              value: _useBiometric,
              onChanged: (value) {
                setState(() {
                  _useBiometric = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentRestrictionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Content Restrictions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text('Maximum Content Rating:'),
            const SizedBox(height: 8),
            _buildRatingSelector(),
            const SizedBox(height: 16),
            _buildBlockedCategoriesSection(),
            const SizedBox(height: 16),
            _buildBlockedChannelsSection(),
            const SizedBox(height: 16),
            _buildBlockedKeywordsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingSelector() {
    return Column(
      children: ContentRating.values.map((rating) {
        return RadioListTile<ContentRating>(
          title: Text(_getRatingDisplayName(rating)),
          subtitle: Text(_getRatingDescription(rating)),
          value: rating,
          groupValue: _maxRating,
          onChanged: (value) {
            setState(() {
              _maxRating = value!;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildBlockedCategoriesSection() {
    final categories = [
      'Action',
      'Adventure',
      'Comedy',
      'Drama',
      'Horror',
      'Romance',
      'Sci-Fi',
      'Thriller',
      'Documentary',
      'News',
      'Sports',
      'Music',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Blocked Categories:'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: categories.map((category) {
            final isBlocked = _blockedCategories.contains(category.toLowerCase());
            return FilterChip(
              label: Text(category),
              selected: isBlocked,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _blockedCategories.add(category.toLowerCase());
                  } else {
                    _blockedCategories.remove(category.toLowerCase());
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBlockedChannelsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Blocked Channels:'),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _addBlockedChannel,
              tooltip: 'Add Channel',
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_blockedChannels.isEmpty) ...[
          Text(
            'No channels blocked',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ] else ...[
          Wrap(
            spacing: 8,
            children: _blockedChannels.map((channel) {
              return Chip(
                label: Text(channel),
                onDeleted: () {
                  setState(() {
                    _blockedChannels.remove(channel);
                  });
                },
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildBlockedKeywordsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Blocked Keywords:'),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _addBlockedKeyword,
              tooltip: 'Add Keyword',
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_blockedKeywords.isEmpty) ...[
          Text(
            'No keywords blocked',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ] else ...[
          Wrap(
            spacing: 8,
            children: _blockedKeywords.map((keyword) {
              return Chip(
                label: Text(keyword),
                onDeleted: () {
                  setState(() {
                    _blockedKeywords.remove(keyword);
                  });
                },
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildAdvancedSettingsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Advanced Settings',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Block Live TV'),
              subtitle: const Text('Prevent access to live television'),
              value: false, // This would be managed by state
              onChanged: (value) {
                // Update state
              },
            ),
            SwitchListTile(
              title: const Text('Block Purchases'),
              subtitle: const Text('Prevent content purchases'),
              value: true, // This would be managed by state
              onChanged: (value) {
                // Update state
              },
            ),
            SwitchListTile(
              title: const Text('Require PIN for Settings'),
              subtitle: const Text('Require PIN to change parental controls'),
              value: true, // This would be managed by state
              onChanged: (value) {
                // Update state
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: _isSettingUp ? null : _setupParentalControls,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isSettingUp
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.controller.isActive ? 'Update Settings' : 'Enable Parental Controls'),
          ),
        ),
        if (widget.controller.isActive) ...[
          const SizedBox(width: 16),
          Expanded(
            child: OutlinedButton(
              onPressed: _isSettingUp ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ],
    );
  }

  void _addBlockedChannel() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Blocked Channel'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Channel Name',
            hintText: 'e.g., HBO, ESPN, CNN',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final channel = controller.text.trim();
              if (channel.isNotEmpty) {
                setState(() {
                  _blockedChannels.add(channel.toLowerCase());
                });
                Navigator.of(context).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _addBlockedKeyword() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Blocked Keyword'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Keyword',
            hintText: 'e.g., violence, explicit, mature',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final keyword = controller.text.trim();
              if (keyword.isNotEmpty) {
                setState(() {
                  _blockedKeywords.add(keyword.toLowerCase());
                });
                Navigator.of(context).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset PIN'),
        content: const Text('Are you sure you want to reset your PIN? You will need to set a new one.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await widget.controller.resetPin();
              _pinController.clear();
              _confirmPinController.clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('PIN reset successfully')),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showDisableDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disable Parental Controls'),
        content: const Text('Are you sure you want to disable parental controls? This will remove all restrictions.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await widget.controller.disableControls();
              widget.onComplete?.call();
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }

  String _getRatingDisplayName(ContentRating rating) {
    switch (rating) {
      case ContentRating.allAges:
        return 'All Ages';
      case ContentRating.parentalGuidance:
        return 'Parental Guidance';
      case ContentRating.teen:
        return 'Teen (13+)';
      case ContentRating.mature:
        return 'Mature (17+)';
      case ContentRating.adultsOnly:
        return 'Adults Only (18+)';
    }
  }

  String _getRatingDescription(ContentRating rating) {
    switch (rating) {
      case ContentRating.allAges:
        return 'Content suitable for all ages';
      case ContentRating.parentalGuidance:
        return 'Content may require parental guidance';
      case ContentRating.teen:
        return 'Content suitable for ages 13 and up';
      case ContentRating.mature:
        return 'Content suitable for ages 17 and up';
      case ContentRating.adultsOnly:
        return 'Content suitable for adults only';
    }
  }
}