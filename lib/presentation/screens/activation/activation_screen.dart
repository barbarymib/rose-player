import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rose_player/core/constants/app_constants.dart';
import 'package:rose_player/presentation/blocs/activation/activation_bloc.dart';
import 'package:rose_player/presentation/widgets/common/gradient_button.dart';
import 'package:rose_player/presentation/widgets/common/gradient_text_field.dart';

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({Key? key}) : super(key: key);

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _m3uUrlController = TextEditingController();
  final _xtreamUrlController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _activationCodeController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    context.read<ActivationBloc>().add(LoadDeviceInfo());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _m3uUrlController.dispose();
    _xtreamUrlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _activationCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<ActivationBloc, ActivationState>(
        listener: (context, state) {
          if (state is ActivationSuccess) {
            context.go('/home');
          } else if (state is ActivationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.05),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Theme.of(context).colorScheme.primary,
                                Theme.of(context).colorScheme.secondary,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.link,
                            size: 40,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Link Your Playlist',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Choose how you want to connect your IPTV service',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  
                  // Device Info Card
                  if (state is ActivationInitial || state is ActivationLoading)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            Theme.of(context).colorScheme.secondary.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.device_hub,
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Device ID',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                ),
                                Text(
                                  state.deviceInfo?.deviceId ?? 'Loading...',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.copy,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () {
                              if (state.deviceInfo?.deviceId != null) {
                                Clipboard.setData(ClipboardData(text: state.deviceInfo!.deviceId));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Device ID copied to clipboard')),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  
                  // Tab Bar
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          Theme.of(context).colorScheme.secondary.withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: Theme.of(context).colorScheme.onPrimary,
                      unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      tabs: const [
                        Tab(text: 'M3U URL'),
                        Tab(text: 'Xtream Codes'),
                        Tab(text: 'Activation Code'),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Tab Content
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // M3U URL Tab
                        _buildM3UUrlTab(state),
                        // Xtream Codes Tab
                        _buildXtreamCodesTab(state),
                        // Activation Code Tab
                        _buildActivationCodeTab(state),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildM3UUrlTab(ActivationState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          GradientTextField(
            controller: _m3uUrlController,
            labelText: 'M3U Playlist URL',
            hintText: 'Enter your M3U playlist URL',
            prefixIcon: Icons.link,
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Connect Playlist',
            onPressed: state is ActivationLoading
                ? null
                : () {
                    if (_m3uUrlController.text.isNotEmpty) {
                      context.read<ActivationBloc>().add(
                        ActivateWithM3U(_m3uUrlController.text.trim()),
                      );
                    }
                  },
            isLoading: state is ActivationLoading,
          ),
          const SizedBox(height: 16),
          Text(
            'Enter your M3U playlist URL to access live TV, movies, and series.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildXtreamCodesTab(ActivationState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          GradientTextField(
            controller: _xtreamUrlController,
            labelText: 'Server URL',
            hintText: 'https://your-server.com:port',
            prefixIcon: Icons.dns,
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          GradientTextField(
            controller: _usernameController,
            labelText: 'Username',
            hintText: 'Enter your username',
            prefixIcon: Icons.person,
          ),
          const SizedBox(height: 16),
          GradientTextField(
            controller: _passwordController,
            labelText: 'Password',
            hintText: 'Enter your password',
            prefixIcon: Icons.lock,
            obscureText: true,
          ),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Connect with Xtream',
            onPressed: state is ActivationLoading
                ? null
                : () {
                    if (_xtreamUrlController.text.isNotEmpty &&
                        _usernameController.text.isNotEmpty &&
                        _passwordController.text.isNotEmpty) {
                      context.read<ActivationBloc>().add(
                        ActivateWithXtream(
                          _xtreamUrlController.text.trim(),
                          _usernameController.text.trim(),
                          _passwordController.text.trim(),
                        ),
                      );
                    }
                  },
            isLoading: state is ActivationLoading,
          ),
          const SizedBox(height: 16),
          Text(
            'Connect using your Xtream Codes API credentials for full access.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildActivationCodeTab(ActivationState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          GradientTextField(
            controller: _activationCodeController,
            labelText: 'Activation Code',
            hintText: 'Enter your 6-digit activation code',
            prefixIcon: Icons.confirmation_number,
            keyboardType: TextInputType.number,
            maxLength: 6,
          ),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Activate Device',
            onPressed: state is ActivationLoading
                ? null
                : () {
                    if (_activationCodeController.text.length == 6) {
                      context.read<ActivationBloc>().add(
                        ActivateWithCode(_activationCodeController.text.trim()),
                      );
                    }
                  },
            isLoading: state is ActivationLoading,
          ),
          const SizedBox(height: 16),
          Text(
            'Enter the activation code provided by your service provider.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.tertiary.withOpacity(0.1),
                  Theme.of(context).colorScheme.tertiary.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.tertiary.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Need help? Contact support at ${AppConstants.supportEmail}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}