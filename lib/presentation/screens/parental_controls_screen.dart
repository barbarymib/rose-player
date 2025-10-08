import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/parental_controls/parental_controls_bloc.dart';
import 'package:rose_player/presentation/blocs/parental_controls/parental_controls_event.dart';
import 'package:rose_player/presentation/blocs/parental_controls/parental_controls_state.dart';
import 'package:rose_player/presentation/widgets/gradient_button.dart';
import 'package:rose_player/presentation/widgets/gradient_text_field.dart';

class ParentalControlsScreen extends StatefulWidget {
  const ParentalControlsScreen({super.key});

  @override
  State<ParentalControlsScreen> createState() => _ParentalControlsScreenState();
}

class _ParentalControlsScreenState extends State<ParentalControlsScreen> {
  final _pinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _contentRatingController = TextEditingController();
  
  bool _showPinSetup = false;
  bool _showPinChange = false;
  bool _showTimeRestrictions = false;
  
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  @override
  void initState() {
    super.initState();
    context.read<ParentalControlsBloc>().add(const LoadParentalControls());
  }

  @override
  void dispose() {
    _pinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    _contentRatingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parental Controls'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: BlocConsumer<ParentalControlsBloc, ParentalControlsState>(
        listener: (context, state) {
          if (state is ParentalControlsPinVerified) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN verified successfully')),
            );
          } else if (state is ParentalControlsPinIncorrect) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Incorrect PIN code')),
            );
          } else if (state is ParentalControlsEnabled) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Parental controls enabled')),
            );
            setState(() {
              _showPinSetup = false;
            });
          } else if (state is ParentalControlsDisabled) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Parental controls disabled')),
            );
          } else if (state is ParentalControlsPinSet) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN code set successfully')),
            );
          } else if (state is ParentalControlsPinChanged) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('PIN code changed successfully')),
            );
            setState(() {
              _showPinChange = false;
            });
          } else if (state is ParentalControlsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is ParentalControlsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ParentalControlsLoaded) {
            return _buildControlsContent(state);
          }

          return const Center(child: Text('Loading parental controls...'));
        },
      ),
    );
  }

  Widget _buildControlsContent(ParentalControlsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStatusCard(state),
          const SizedBox(height: 16),
          if (state.isEnabled) ...[
            _buildPinManagement(state),
            const SizedBox(height: 16),
            _buildContentRestrictions(state),
            const SizedBox(height: 16),
            _buildTimeRestrictions(state),
            const SizedBox(height: 16),
            _buildBlockedContent(state),
            const SizedBox(height: 16),
            _buildDangerZone(state),
          ] else
            _buildEnableControls(),
        ],
      ),
    );
  }

  Widget _buildStatusCard(ParentalControlsLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  state.isEnabled ? Icons.shield : Icons.shield_outlined,
                  color: state.isEnabled ? Colors.green : Colors.grey,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.isEnabled ? 'Protected' : 'Not Protected',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        state.isEnabled ? 'Parental controls are active' : 'Parental controls are disabled',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.isEnabled)
                  Switch(
                    value: true,
                    onChanged: (value) {
                      _showDisableDialog();
                    },
                  ),
              ],
            ),
            if (state.hasPin) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.lock, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'PIN Protected',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEnableControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.shield, size: 64, color: Colors.blue),
            const SizedBox(height: 16),
            Text(
              'Enable Parental Controls',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Protect your children from inappropriate content with PIN protection and content filtering.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (_showPinSetup) ...[
              GradientTextField(
                controller: _pinController,
                label: 'Create PIN Code',
                hint: 'Enter 4-6 digit PIN',
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
              ),
              const SizedBox(height: 16),
              GradientTextField(
                controller: _confirmPinController,
                label: 'Confirm PIN Code',
                hint: 'Re-enter your PIN',
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _showPinSetup = false;
                        });
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      text: 'Enable',
                      onPressed: _enableParentalControls,
                    ),
                  ),
                ],
              ),
            ] else
              GradientButton(
                text: 'Set Up Parental Controls',
                onPressed: () {
                  setState(() {
                    _showPinSetup = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinManagement(ParentalControlsLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PIN Management',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (_showPinChange) ...[
              GradientTextField(
                controller: _pinController,
                label: 'Current PIN',
                hint: 'Enter current PIN',
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
              ),
              const SizedBox(height: 12),
              GradientTextField(
                controller: _newPinController,
                label: 'New PIN',
                hint: 'Enter new PIN',
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
              ),
              const SizedBox(height: 12),
              GradientTextField(
                controller: _confirmPinController,
                label: 'Confirm New PIN',
                hint: 'Re-enter new PIN',
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _showPinChange = false;
                        });
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      text: 'Change PIN',
                      onPressed: _changePinCode,
                    ),
                  ),
                ],
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _showPinChange = true;
                        });
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Change PIN'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showVerifyPinDialog,
                      icon: const Icon(Icons.verified_user),
                      label: const Text('Verify PIN'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentRestrictions(ParentalControlsLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Content Restrictions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: state.contentRating,
              decoration: const InputDecoration(
                labelText: 'Maximum Content Rating',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.rate_review),
              ),
              items: const [
                DropdownMenuItem(value: 'G', child: Text('G - General Audiences')),
                DropdownMenuItem(value: 'PG', child: Text('PG - Parental Guidance')),
                DropdownMenuItem(value: 'PG-13', child: Text('PG-13 - Parents Strongly Cautioned')),
                DropdownMenuItem(value: 'R', child: Text('R - Restricted')),
                DropdownMenuItem(value: 'NC-17', child: Text('NC-17 - Adults Only')),
              ],
              onChanged: (value) {
                if (value != null) {
                  context.read<ParentalControlsBloc>().add(SetContentRating(value));
                }
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Blocked content will be filtered based on this rating. Content with higher ratings will be restricted.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRestrictions(ParentalControlsLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time Restrictions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (_showTimeRestrictions) ...[
              ListTile(
                leading: const Icon(Icons.access_time),
                title: const Text('Start Time'),
                subtitle: Text(_startTime?.format(context) ?? 'Not set'),
                trailing: const Icon(Icons.edit),
                onTap: _selectStartTime,
              ),
              ListTile(
                leading: const Icon(Icons.access_time_filled),
                title: const Text('End Time'),
                subtitle: Text(_endTime?.format(context) ?? 'Not set'),
                trailing: const Icon(Icons.edit),
                onTap: _selectEndTime,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _showTimeRestrictions = false;
                          _startTime = null;
                          _endTime = null;
                        });
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      text: 'Set Restrictions',
                      onPressed: _setTimeRestrictions,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  context.read<ParentalControlsBloc>().add(const ClearTimeRestrictions());
                },
                icon: const Icon(Icons.clear),
                label: const Text('Clear All Time Restrictions'),
              ),
            ] else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.timeRestrictions != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.block, color: Colors.orange[700], size: 16),
                              const SizedBox(width: 4),
                              Text(
                                'Active Time Restrictions',
                                style: TextStyle(
                                  color: Colors.orange[700],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Content access is restricted during certain hours',
                            style: TextStyle(
                              color: Colors.orange[700],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  GradientButton(
                    text: 'Configure Time Restrictions',
                    onPressed: () {
                      setState(() {
                        _showTimeRestrictions = true;
                      });
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedContent(ParentalControlsLoaded state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Blocked Content',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (state.blockedContent.isEmpty) ...[
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.block,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No blocked content yet',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      'Content will appear here when blocked',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ] else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.blockedContent.length,
                itemBuilder: (context, index) {
                  final content = state.blockedContent[index];
                  return ListTile(
                    leading: Icon(
                      _getContentIcon(content['type']),
                      color: Colors.red,
                    ),
                    title: Text(content['id'] ?? 'Unknown Content'),
                    subtitle: Text('Type: ${content['type'] ?? 'unknown'}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        context.read<ParentalControlsBloc>().add(
                          RemoveBlockedContent(content['id']),
                        );
                      },
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerZone(ParentalControlsLoaded state) {
    return Card(
      color: Colors.red[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning, color: Colors.red[700]),
                const SizedBox(width: 8),
                Text(
                  'Danger Zone',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.red[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'These actions cannot be undone. Please proceed with caution.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.red[700],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _showResetDialog,
                icon: const Icon(Icons.refresh, color: Colors.red),
                label: const Text(
                  'Reset All Settings',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red[300]!),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getContentIcon(String? type) {
    switch (type?.toLowerCase()) {
      case 'movie':
        return Icons.movie;
      case 'series':
        return Icons.tv;
      case 'channel':
        return Icons.live_tv;
      default:
        return Icons.block;
    }
  }

  void _enableParentalControls() {
    if (_pinController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a PIN code')),
      );
      return;
    }

    if (_pinController.text != _confirmPinController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN codes do not match')),
      );
      return;
    }

    if (_pinController.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN code must be at least 4 digits')),
      );
      return;
    }

    context.read<ParentalControlsBloc>().add(EnableParentalControls(_pinController.text));
  }

  void _changePinCode() {
    if (_pinController.text.isEmpty || _newPinController.text.isEmpty || _confirmPinController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    if (_newPinController.text != _confirmPinController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New PIN codes do not match')),
      );
      return;
    }

    if (_newPinController.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New PIN code must be at least 4 digits')),
      );
      return;
    }

    context.read<ParentalControlsBloc>().add(ChangePinCode(
      oldPinCode: _pinController.text,
      newPinCode: _newPinController.text,
    ));
  }

  void _showDisableDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disable Parental Controls'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your PIN code to disable parental controls:'),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'PIN Code',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _pinController.clear();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_pinController.text.isNotEmpty) {
                Navigator.of(context).pop();
                context.read<ParentalControlsBloc>().add(DisableParentalControls(_pinController.text));
                _pinController.clear();
              }
            },
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }

  void _showVerifyPinDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verify PIN Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your PIN code to verify:'),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'PIN Code',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _pinController.clear();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_pinController.text.isNotEmpty) {
                Navigator.of(context).pop();
                context.read<ParentalControlsBloc>().add(VerifyPinCode(_pinController.text));
                _pinController.clear();
              }
            },
            child: const Text('Verify'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset All Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            const Text(
              'This will reset all parental control settings to their default values. This action cannot be undone.',
              style: TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'Enter PIN to confirm',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _pinController.clear();
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (_pinController.text.isNotEmpty) {
                Navigator.of(context).pop();
                context.read<ParentalControlsBloc>().add(ResetParentalControls(_pinController.text));
                _pinController.clear();
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset All'),
          ),
        ],
      ),
    );
  }

  Future<void> _selectStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 0, minute: 0),
    );
    if (time != null) {
      setState(() {
        _startTime = time;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 23, minute: 59),
    );
    if (time != null) {
      setState(() {
        _endTime = time;
      });
    }
  }

  void _setTimeRestrictions() {
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both start and end times')),
      );
      return;
    }

    final restrictions = {
      'startTime': '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}',
      'endTime': '${_endTime!.hour.toString().padLeft(2, '0')}:${_endTime!.minute.toString().padLeft(2, '0')}',
    };

    context.read<ParentalControlsBloc>().add(SetTimeRestrictions(restrictions));
    setState(() {
      _showTimeRestrictions = false;
    });
  }
}