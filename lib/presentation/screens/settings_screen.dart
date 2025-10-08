import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/settings/settings_bloc.dart';
import 'package:rose_player/presentation/widgets/gradient_text_field.dart';
import 'package:rose_player/presentation/widgets/gradient_button.dart';
import 'package:rose_player/presentation/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsBloc>().add(const LoadSettings());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.darkGradientBackground,
        ),
        child: Column(
          children: [
            _buildHeader(theme),
            Expanded(
              child: BlocBuilder<SettingsBloc, SettingsState>(
                builder: (context, state) {
                  if (state is SettingsLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (state is SettingsError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                          const SizedBox(height: 16),
                          Text(
                            'حدث خطأ',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.message,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          GradientButton(
                            text: 'إعادة المحاولة',
                            onPressed: () {
                              context.read<SettingsBloc>().add(const LoadSettings());
                            },
                          ),
                        ],
                      ),
                    );
                  }
                  
                  if (state is SettingsLoaded) {
                    return _buildSettingsList(state, theme);
                  }
                  
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          Text(
            'الإعدادات',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsList(SettingsLoaded state, ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('المظهر'),
        _buildThemeSetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('اللغة'),
        _buildLanguageSetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('الإشعارات'),
        _buildNotificationSetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('جودة الفيديو'),
        _buildVideoQualitySetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('سرعة التشغيل'),
        _buildPlaybackSpeedSetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('التشغيل التلقائي'),
        _buildAutoPlaySetting(state, theme),
        const SizedBox(height: 16),
        
        _buildSectionHeader('الترجمات'),
        _buildSubtitleSettings(state, theme),
        const SizedBox(height: 24),
        
        _buildSectionHeader('الصيانة'),
        _buildMaintenanceSection(state, theme),
        const SizedBox(height: 24),
        
        _buildSectionHeader('النسخ الاحتياطي'),
        _buildBackupSection(state, theme),
        const SizedBox(height: 24),
        
        _buildSectionHeader('التحليلات'),
        _buildAnalyticsSection(state, theme),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: Colors.white.withOpacity(0.8),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildThemeSetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.brightness_6, color: Colors.white),
            title: Text(
              'الوضع الليلي',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: Switch(
              value: state.theme == 'dark',
              onChanged: (value) {
                context.read<SettingsBloc>().add(ChangeTheme(value ? 'dark' : 'light'));
              },
              activeColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.language, color: Colors.white),
            title: Text(
              'اللغة',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: DropdownButton<String>(
              value: state.language,
              dropdownColor: AppTheme.cardColor,
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
              items: const [
                DropdownMenuItem(value: 'ar', child: Text('العربية')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (value) {
                if (value != null) {
                  context.read<SettingsBloc>().add(ChangeLanguage(value));
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationSetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications, color: Colors.white),
            title: Text(
              'تمكين الإشعارات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: Switch(
              value: state.notifications,
              onChanged: (value) {
                context.read<SettingsBloc>().add(ToggleNotifications(value));
              },
              activeColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoQualitySetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.hd, color: Colors.white),
            title: Text(
              'جودة الفيديو الافتراضية',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: DropdownButton<String>(
              value: state.videoQuality,
              dropdownColor: AppTheme.cardColor,
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
              items: const [
                DropdownMenuItem(value: 'auto', child: Text('تلقائي')),
                DropdownMenuItem(value: '1080p', child: Text('1080p')),
                DropdownMenuItem(value: '720p', child: Text('720p')),
                DropdownMenuItem(value: '480p', child: Text('480p')),
                DropdownMenuItem(value: '360p', child: Text('360p')),
              ],
              onChanged: (value) {
                if (value != null) {
                  context.read<SettingsBloc>().add(ChangeVideoQuality(value));
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackSpeedSetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.speed, color: Colors.white),
            title: Text(
              'سرعة التشغيل الافتراضية',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: DropdownButton<double>(
              value: state.playbackSpeed,
              dropdownColor: AppTheme.cardColor,
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
              items: const [
                DropdownMenuItem(value: 0.5, child: Text('0.5x')),
                DropdownMenuItem(value: 0.75, child: Text('0.75x')),
                DropdownMenuItem(value: 1.0, child: Text('1.0x')),
                DropdownMenuItem(value: 1.25, child: Text('1.25x')),
                DropdownMenuItem(value: 1.5, child: Text('1.5x')),
                DropdownMenuItem(value: 2.0, child: Text('2.0x')),
              ],
              onChanged: (value) {
                if (value != null) {
                  context.read<SettingsBloc>().add(ChangePlaybackSpeed(value));
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoPlaySetting(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.play_arrow, color: Colors.white),
            title: Text(
              'التشغيل التلقائي',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: Switch(
              value: state.autoPlay,
              onChanged: (value) {
                context.read<SettingsBloc>().add(ToggleAutoPlay(value));
              },
              activeColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitleSettings(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.subtitles, color: Colors.white),
            title: Text(
              'تمكين الترجمات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: Switch(
              value: state.subtitleSettings['enabled'] ?? false,
              onChanged: (value) {
                final newSettings = Map<String, dynamic>.from(state.subtitleSettings);
                newSettings['enabled'] = value;
                context.read<SettingsBloc>().add(ChangeSubtitleSettings(newSettings));
              },
              activeColor: AppTheme.primaryColor,
            ),
          ),
          if (state.subtitleSettings['enabled'] == true) ...[
            const Divider(color: Colors.white24),
            ListTile(
              leading: const SizedBox(width: 40),
              title: Text(
                'حجم الخط',
                style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
              ),
              trailing: DropdownButton<double>(
                value: state.subtitleSettings['fontSize']?.toDouble() ?? 16.0,
                dropdownColor: AppTheme.cardColor,
                style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
                items: const [
                  DropdownMenuItem(value: 12.0, child: Text('صغير')),
                  DropdownMenuItem(value: 16.0, child: Text('متوسط')),
                  DropdownMenuItem(value: 20.0, child: Text('كبير')),
                  DropdownMenuItem(value: 24.0, child: Text('كبير جداً')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    final newSettings = Map<String, dynamic>.from(state.subtitleSettings);
                    newSettings['fontSize'] = value;
                    context.read<SettingsBloc>().add(ChangeSubtitleSettings(newSettings));
                  }
                },
              ),
            ),
            const Divider(color: Colors.white24),
            ListTile(
              leading: const SizedBox(width: 40),
              title: Text(
                'لون الخط',
                style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
              ),
              trailing: Container(
                width: 40,
                height: 20,
                decoration: BoxDecoration(
                  color: _getColorFromString(state.subtitleSettings['color'] ?? 'white'),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white),
                ),
              ),
              onTap: () => _showColorPicker(state),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMaintenanceSection(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.clear_all, color: Colors.white),
            title: Text(
              'مسح الذاكرة المؤقتة',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54),
            onTap: () => _showClearCacheDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupSection(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.upload, color: Colors.white),
            title: Text(
              'تصدير الإعدادات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54),
            onTap: () {
              context.read<SettingsBloc>().add(const ExportSettings());
            },
          ),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.download, color: Colors.white),
            title: Text(
              'استيراد الإعدادات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54),
            onTap: () {
              context.read<SettingsBloc>().add(const ImportSettings());
            },
          ),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.restore, color: Colors.red),
            title: Text(
              'إعادة تعيين الإعدادات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.red),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.red),
            onTap: () => _showResetDialog(),
          ),
        ],
      ),
    );
  }

  Color _getColorFromString(String color) {
    switch (color.toLowerCase()) {
      case 'white':
        return Colors.white;
      case 'yellow':
        return Colors.yellow;
      case 'cyan':
        return Colors.cyan;
      case 'green':
        return Colors.green;
      case 'red':
        return Colors.red;
      default:
        return Colors.white;
    }
  }

  void _showColorPicker(SettingsLoaded state) {
    final colors = {
      'أبيض': Colors.white,
      'أصفر': Colors.yellow,
      'سماوي': Colors.cyan,
      'أخضر': Colors.green,
      'أحمر': Colors.red,
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: Text(
          'اختر لون الخط',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: colors.length,
            itemBuilder: (context, index) {
              final entry = colors.entries.elementAt(index);
              return GestureDetector(
                onTap: () {
                  final newSettings = Map<String, dynamic>.from(state.subtitleSettings);
                  newSettings['color'] = entry.key;
                  context.read<SettingsBloc>().add(ChangeSubtitleSettings(newSettings));
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: entry.value,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white),
                  ),
                  child: Center(
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: entry.value == Colors.white ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: Text(
          'مسح الذاكرة المؤقتة',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        ),
        content: Text(
          'هل أنت متأكد من أنك تريد مسح جميع البيانات المؤقتة؟',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              context.read<SettingsBloc>().add(const ClearCache());
              Navigator.pop(context);
            },
            child: const Text('مسح', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsSection(SettingsLoaded state, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.analytics, color: Colors.white),
            title: Text(
              'لوحة التحليلات',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            subtitle: Text(
              'عرض الإحصائيات والأداء',
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54),
            onTap: () {
              Navigator.pushNamed(context, '/home/analytics');
            },
          ),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.privacy_tip, color: Colors.white),
            title: Text(
              'إعدادات الخصوصية',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white),
            ),
            subtitle: Text(
              'التحكم في جمع البيانات',
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
            trailing: Switch(
              value: state.sendAnalytics,
              onChanged: (value) {
                context.read<SettingsBloc>().add(ChangeSendAnalytics(value));
              },
              activeColor: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: Text(
          'إعادة تعيين الإعدادات',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        ),
        content: Text(
          'هل أنت متأكد من أنك تريد إعادة تعيين جميع الإعدادات إلى الوضع الافتراضي؟',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              context.read<SettingsBloc>().add(const ResetSettings());
              Navigator.pop(context);
            },
            child: const Text('إعادة تعيين', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}