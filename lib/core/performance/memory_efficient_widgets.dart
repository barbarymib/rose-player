import 'dart:async';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'cache_manager.dart';

/// Base class for memory-efficient widgets
abstract class MemoryEfficientWidget extends StatefulWidget {
  const MemoryEfficientWidget({Key? key}) : super(key: key);
}

/// Base state class that provides memory-efficient lifecycle management
abstract class MemoryEfficientWidgetState<T extends MemoryEfficientWidget> extends State<T> {
  bool _isDisposed = false;
  Timer? _cleanupTimer;
  
  @override
  void initState() {
    super.initState();
    _setupMemoryEfficientLifecycle();
  }
  
  void _setupMemoryEfficientLifecycle() {
    // Setup periodic cleanup if widget is long-lived
    _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!_isDisposed && mounted) {
        performMemoryCleanup();
      }
    });
  }
  
  /// Override this method to perform custom cleanup
  @mustCallSuper
  void performMemoryCleanup() {
    if (kDebugMode) {
      print('Memory cleanup performed for ${this.runtimeType}');
    }
  }
  
  @override
  void dispose() {
    _isDisposed = true;
    _cleanupTimer?.cancel();
    performFinalCleanup();
    super.dispose();
  }
  
  /// Override this method to perform final cleanup
  void performFinalCleanup() {
    if (kDebugMode) {
      print('Final cleanup performed for ${this.runtimeType}');
    }
  }
  
  /// Safe setState that checks if widget is still mounted
  void safeSetState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      setState(fn);
    }
  }
}

/// Memory-efficient image widget that handles cleanup and optimization
class MemoryEfficientImage extends MemoryEfficientWidget {
  final String? imageUrl;
  final String? assetPath;
  final Uint8List? memoryImage;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final VoidCallback? onImageLoaded;
  final VoidCallback? onImageError;
  final bool enableMemoryOptimization;
  final Duration? fadeInDuration;
  final Duration? cacheDuration;

  const MemoryEfficientImage({
    Key? key,
    this.imageUrl,
    this.assetPath,
    this.memoryImage,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.onImageLoaded,
    this.onImageError,
    this.enableMemoryOptimization = true,
    this.fadeInDuration,
    this.cacheDuration,
  })  : assert(imageUrl != null || assetPath != null || memoryImage != null,
            'Must provide either imageUrl, assetPath, or memoryImage'),
        super(key: key);

  factory MemoryEfficientImage.network(
    String url, {
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget? placeholder,
    Widget? errorWidget,
    VoidCallback? onImageLoaded,
    VoidCallback? onImageError,
    bool enableMemoryOptimization = true,
    Duration? fadeInDuration,
    Duration? cacheDuration,
  }) {
    return MemoryEfficientImage(
      key: key,
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      placeholder: placeholder,
      errorWidget: errorWidget,
      onImageLoaded: onImageLoaded,
      onImageError: onImageError,
      enableMemoryOptimization: enableMemoryOptimization,
      fadeInDuration: fadeInDuration,
      cacheDuration: cacheDuration,
    );
  }

  factory MemoryEfficientImage.asset(
    String assetPath, {
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget? placeholder,
    Widget? errorWidget,
    VoidCallback? onImageLoaded,
    VoidCallback? onImageError,
    bool enableMemoryOptimization = true,
    Duration? fadeInDuration,
  }) {
    return MemoryEfficientImage(
      key: key,
      assetPath: assetPath,
      width: width,
      height: height,
      fit: fit,
      placeholder: placeholder,
      errorWidget: errorWidget,
      onImageLoaded: onImageLoaded,
      onImageError: onImageError,
      enableMemoryOptimization: enableMemoryOptimization,
      fadeInDuration: fadeInDuration,
    );
  }

  @override
  State<MemoryEfficientImage> createState() => _MemoryEfficientImageState();
}

class _MemoryEfficientImageState extends MemoryEfficientWidgetState<MemoryEfficientImage> {
  ui.Image? _decodedImage;
  bool _isLoading = true;
  bool _hasError = false;
  ImageStream? _imageStream;
  ImageStreamCompleter? _completer;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  void _loadImage() async {
    try {
      if (widget.memoryImage != null) {
        await _loadMemoryImage();
      } else if (widget.assetPath != null) {
        await _loadAssetImage();
      } else if (widget.imageUrl != null) {
        await _loadNetworkImage();
      }
    } catch (e) {
      _handleImageError(e);
    }
  }

  Future<void> _loadMemoryImage() async {
    if (widget.memoryImage == null) return;

    try {
      final codec = await ui.instantiateImageCodec(widget.memoryImage!);
      final frame = await codec.getNextFrame();
      
      safeSetState(() {
        _decodedImage = frame.image;
        _isLoading = false;
        _hasError = false;
      });

      widget.onImageLoaded?.call();
    } catch (e) {
      _handleImageError(e);
    }
  }

  Future<void> _loadAssetImage() async {
    if (widget.assetPath == null) return;

    try {
      final assetBundle = DefaultAssetBundle.of(context);
      final data = await assetBundle.load(widget.assetPath!);
      
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      
      safeSetState(() {
        _decodedImage = frame.image;
        _isLoading = false;
        _hasError = false;
      });

      widget.onImageLoaded?.call();
    } catch (e) {
      _handleImageError(e);
    }
  }

  Future<void> _loadNetworkImage() async {
    if (widget.imageUrl == null) return;

    try {
      final cacheManager = CacheManager();
      await cacheManager.initialize(); // Ensure cache manager is initialized
      
      final imageData = await cacheManager.getImage(
        widget.imageUrl!,
        maxWidth: widget.width?.round(),
        maxHeight: widget.height?.round(),
      );

      if (imageData != null) {
        final codec = await ui.instantiateImageCodec(imageData);
        final frame = await codec.getNextFrame();
        
        safeSetState(() {
          _decodedImage = frame.image;
          _isLoading = false;
          _hasError = false;
        });

        widget.onImageLoaded?.call();
      } else {
        throw Exception('Failed to load image from network');
      }
    } catch (e) {
      _handleImageError(e);
    }
  }

  void _handleImageError(dynamic error) {
    safeSetState(() {
      _isLoading = false;
      _hasError = true;
    });
    
    widget.onImageError?.call();
    
    if (kDebugMode) {
      print('Image loading error: $error');
    }
  }

  @override
  void performMemoryCleanup() {
    super.performMemoryCleanup();
    
    // Dispose of decoded image if not currently visible
    if (widget.enableMemoryOptimization && _decodedImage != null) {
      // In a real implementation, we might dispose the image here
      // but we need to be careful about when to do this
    }
  }

  @override
  void performFinalCleanup() {
    super.performFinalCleanup();
    
    // Clean up image resources
    _imageStream?.removeListener(ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {},
    ));
    
    _decodedImage?.dispose();
    _decodedImage = null;
    _completer?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && widget.placeholder != null) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.placeholder,
      );
    }

    if (_hasError && widget.errorWidget != null) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.errorWidget,
      );
    }

    if (_decodedImage != null) {
      return RawImage(
        image: _decodedImage!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
      );
    }

    // Fallback to a placeholder
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: widget.placeholder ?? const Icon(Icons.image_not_supported),
    );
  }
}

/// Memory-efficient list view that handles large datasets
class MemoryEfficientListView extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final ScrollController? controller;
  final Axis scrollDirection;
  final bool reverse;
  final EdgeInsetsGeometry? padding;
  final double? itemExtent;
  final double? cacheExtent;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const MemoryEfficientListView({
    Key? key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.scrollDirection = Axis.vertical,
    this.reverse = false,
    this.padding,
    this.itemExtent,
    this.cacheExtent,
    this.shrinkWrap = false,
    this.physics,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      scrollDirection: scrollDirection,
      reverse: reverse,
      padding: padding,
      itemExtent: itemExtent,
      cacheExtent: cacheExtent ?? 200.0, // Optimize cache extent
      shrinkWrap: shrinkWrap,
      physics: physics ?? const BouncingScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return _MemoryEfficientListItem(
          index: index,
          child: itemBuilder(context, index),
        );
      },
    );
  }
}

/// Wrapper for list items to enable memory optimization
class _MemoryEfficientListItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _MemoryEfficientListItem({
    Key? key,
    required this.index,
    required this.child,
  }) : super(key: key);

  @override
  State<_MemoryEfficientListItem> createState() => _MemoryEfficientListItemState();
}

class _MemoryEfficientListItemState extends State<_MemoryEfficientListItem> {
  bool _isVisible = true;
  static final Set<int> _visibleItems = <int>{};

  @override
  void initState() {
    super.initState();
    _visibleItems.add(widget.index);
  }

  @override
  void dispose() {
    _visibleItems.remove(widget.index);
    super.dispose();
  }

  @override
  void performMemoryCleanup() {
    super.performMemoryCleanup();
    // Additional cleanup for list view
    if (mounted) {
      // Clear any cached items that are not visible
      _visibleItems.clear();
      
      // Request garbage collection if needed
      if (_visibleItems.length > 1000) {
        // For large lists, suggest garbage collection
        if (kDebugMode) {
          print('Large list detected, suggesting garbage collection');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isVisible ? widget.child : const SizedBox.shrink();
  }
}