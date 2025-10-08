import 'package:flutter/material.dart';
import 'package:rose_player/core/device/device_detector.dart';

/// Base widget that adapts its layout based on device type
class DeviceOptimizedWidget extends StatelessWidget {
  final WidgetBuilder mobileBuilder;
  final WidgetBuilder tabletBuilder;
  final WidgetBuilder tvBuilder;
  final WidgetBuilder desktopBuilder;
  final WidgetBuilder webBuilder;

  const DeviceOptimizedWidget({
    Key? key,
    required this.mobileBuilder,
    WidgetBuilder? tabletBuilder,
    WidgetBuilder? tvBuilder,
    WidgetBuilder? desktopBuilder,
    WidgetBuilder? webBuilder,
  }) : tabletBuilder = tabletBuilder ?? mobileBuilder,
       tvBuilder = tvBuilder ?? mobileBuilder,
       desktopBuilder = desktopBuilder ?? mobileBuilder,
       webBuilder = webBuilder ?? mobileBuilder,
       super(key: key);

  @override
  Widget build(BuildContext context) {
    if (DeviceDetector.isTV) {
      return tvBuilder(context);
    } else if (DeviceDetector.isDesktop) {
      return desktopBuilder(context);
    } else if (DeviceDetector.isWeb) {
      return webBuilder(context);
    } else if (DeviceDetector.isTablet(context)) {
      return tabletBuilder(context);
    } else {
      return mobileBuilder(context);
    }
  }
}

/// TV-optimized grid view with focus support
class TvOptimizedGridView extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double? itemHeight;
  final double? itemWidth;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final int? crossAxisCount;

  const TvOptimizedGridView({
    Key? key,
    required this.itemCount,
    required this.itemBuilder,
    this.itemHeight,
    this.itemWidth,
    this.spacing = 16.0,
    this.padding = const EdgeInsets.all(16.0),
    this.crossAxisCount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final columns = crossAxisCount ?? DeviceDetector.getRecommendedGridColumns(context);
    
    return FocusTraversalGroup(
      policy: WidgetOrderFocusTraversalPolicy(),
      child: GridView.builder(
        padding: padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          childAspectRatio: (itemWidth ?? 16) / (itemHeight ?? 9),
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (DeviceDetector.isTV) {
            return _TvFocusableItem(
              child: itemBuilder(context, index),
            );
          }
          return itemBuilder(context, index);
        },
      ),
    );
  }
}

/// Focusable item for TV navigation
class _TvFocusableItem extends StatefulWidget {
  final Widget child;

  const _TvFocusableItem({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<_TvFocusableItem> createState() => _TvFocusableItemState();
}

class _TvFocusableItemState extends State<_TvFocusableItem> {
  bool _hasFocus = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      child: AnimatedScale(
        scale: _hasFocus ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            border: Border.all(
              color: _hasFocus ? Theme.of(context).colorScheme.primary : Colors.transparent,
              width: _hasFocus ? 3.0 : 0.0,
            ),
            borderRadius: BorderRadius.circular(8.0),
            boxShadow: _hasFocus
                ? [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                      blurRadius: 10.0,
                      spreadRadius: 2.0,
                    ),
                  ]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// TV-optimized list view with focus support
class TvOptimizedListView extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double itemHeight;
  final EdgeInsetsGeometry padding;
  final double spacing;

  const TvOptimizedListView({
    Key? key,
    required this.itemCount,
    required this.itemBuilder,
    this.itemHeight = 80.0,
    this.padding = const EdgeInsets.all(16.0),
    this.spacing = 8.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: WidgetOrderFocusTraversalPolicy(),
      child: ListView.separated(
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (context, index) => SizedBox(height: spacing),
        itemBuilder: (context, index) {
          if (DeviceDetector.isTV) {
            return SizedBox(
              height: itemHeight,
              child: _TvFocusableItem(
                child: itemBuilder(context, index),
              ),
            );
          }
          return SizedBox(
            height: itemHeight,
            child: itemBuilder(context, index),
          );
        },
      ),
    );
  }
}

/// Mobile-optimized bottom navigation bar
class MobileOptimizedBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<BottomNavigationBarItem> items;

  const MobileOptimizedBottomNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (DeviceDetector.isTV || DeviceDetector.isDesktop) {
      return const SizedBox.shrink(); // No bottom nav for TV/desktop
    }

    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      items: items,
      type: BottomNavigationBarType.fixed,
      selectedFontSize: 12,
      unselectedFontSize: 12,
      iconSize: 24,
    );
  }
}

/// TV-optimized side navigation drawer
class TvOptimizedSideNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<NavigationRailDestination> items;

  const TvOptimizedSideNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!DeviceDetector.isTV && !DeviceDetector.isDesktop) {
      return const SizedBox.shrink(); // No side nav for mobile
    }

    return NavigationRail(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: items,
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedIconTheme: IconThemeData(
        color: Theme.of(context).colorScheme.primary,
      ),
      unselectedIconTheme: IconThemeData(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
      ),
      selectedLabelTextStyle: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.bold,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
      ),
      extended: DeviceDetector.isDesktop,
      minExtendedWidth: 200,
    );
  }
}

/// Device-optimized text widget
class DeviceOptimizedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const DeviceOptimizedText({
    Key? key,
    required this.text,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final baseSize = DeviceDetector.getRecommendedTextSize(context);
    final defaultStyle = TextStyle(fontSize: baseSize);
    
    return Text(
      text,
      style: (style ?? defaultStyle).copyWith(
        fontSize: style?.fontSize ?? baseSize,
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Device-optimized card widget
class DeviceOptimizedCard extends StatelessWidget {
  final Widget child;
  final double? elevation;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  const DeviceOptimizedCard({
    Key? key,
    required this.child,
    this.elevation,
    this.margin,
    this.padding,
    this.borderRadius,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final recommendedPadding = DeviceDetector.getRecommendedPadding(context);
    
    return Card(
      elevation: elevation ?? (DeviceDetector.isTV ? 8.0 : 4.0),
      margin: margin ?? EdgeInsets.all(recommendedPadding / 2),
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius ?? BorderRadius.circular(recommendedPadding / 2),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(recommendedPadding),
        child: child,
      ),
    );
  }
}