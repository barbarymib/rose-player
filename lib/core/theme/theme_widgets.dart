import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme_manager.dart';
import 'app_theme.dart';

class ThemeWidget extends StatelessWidget {
  final Widget child;
  final bool usePlayerTheme;

  const ThemeWidget({
    Key? key,
    required this.child,
    this.usePlayerTheme = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: ThemeManager.instance,
      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          final themeData = usePlayerTheme 
              ? themeManager.getPlayerTheme(themeManager.isDarkTheme)
              : themeManager.currentThemeData;
          
          return AnimatedTheme(
            data: themeData,
            child: Builder(
              builder: (context) {
                // Apply system overlay style
                SystemChrome.setSystemUIOverlayStyle(themeManager.systemOverlayStyle);
                return child!;
              },
            ),
          );
        },
        child: child,
      ),
    );
  }
}

class ThemeBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, ThemeData theme, bool isDark) builder;

  const ThemeBuilder({
    Key? key,
    required this.builder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeManager>(
      builder: (context, themeManager, _) {
        return builder(
          context,
          themeManager.currentThemeData,
          themeManager.isDarkTheme,
        );
      },
    );
  }
}

class AdaptiveWidget extends StatelessWidget {
  final Widget Function(BuildContext context, bool isDark) builder;

  const AdaptiveWidget({
    Key? key,
    required this.builder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeManager>(
      builder: (context, themeManager, _) {
        return builder(context, themeManager.isDarkTheme);
      },
    );
  }
}

class ThemeToggleButton extends StatelessWidget {
  final double size;
  final Color? color;
  final VoidCallback? onPressed;

  const ThemeToggleButton({
    Key? key,
    this.size = 24,
    this.color,
    this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeManager>(
      builder: (context, themeManager, _) {
        return IconButton(
          icon: Icon(
            themeManager.isDarkTheme ? Icons.light_mode : Icons.dark_mode,
            size: size,
            color: color ?? Theme.of(context).iconTheme.color,
          ),
          onPressed: onPressed ?? () => themeManager.toggleTheme(),
          tooltip: themeManager.isDarkTheme ? 'Switch to Light Mode' : 'Switch to Dark Mode',
        );
      },
    );
  }
}

class AdaptiveIcon extends StatelessWidget {
  final IconData lightIcon;
  final IconData darkIcon;
  final double? size;
  final Color? color;

  const AdaptiveIcon({
    Key? key,
    required this.lightIcon,
    required this.darkIcon,
    this.size,
    this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeManager>(
      builder: (context, themeManager, _) {
        return Icon(
          themeManager.isDarkTheme ? darkIcon : lightIcon,
          size: size,
          color: color,
        );
      },
    );
  }
}

class AdaptiveText extends StatelessWidget {
  final String lightText;
  final String darkText;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const AdaptiveText({
    Key? key,
    required this.lightText,
    required this.darkText,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeManager>(
      builder: (context, themeManager, _) {
        return Text(
          themeManager.isDarkTheme ? darkText : lightText,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        );
      },
    );
  }
}

class ThemeAwareWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback? onThemeChanged;

  const ThemeAwareWidget({
    Key? key,
    required this.child,
    this.onThemeChanged,
  }) : super(key: key);

  @override
  State<ThemeAwareWidget> createState() => _ThemeAwareWidgetState();
}

class _ThemeAwareWidgetState extends State<ThemeAwareWidget> {
  late bool _wasDarkTheme;

  @override
  void initState() {
    super.initState();
    _wasDarkTheme = ThemeManager.instance.isDarkTheme;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentIsDark = ThemeManager.instance.isDarkTheme;
    if (_wasDarkTheme != currentIsDark) {
      _wasDarkTheme = currentIsDark;
      widget.onThemeChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}