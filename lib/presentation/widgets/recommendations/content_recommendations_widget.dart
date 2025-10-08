import 'package:flutter/material.dart';
import 'package:rose_player/core/recommendations/content_recommendation_engine.dart';
import 'package:rose_player/core/user/user_manager.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Widget for displaying personalized content recommendations
class ContentRecommendationsWidget extends StatefulWidget {
  final UserManager userManager;
  final List<Movie> movies;
  final List<Series> series;
  final bool showMovies;
  final bool showSeries;
  final int maxRecommendations;
  final VoidCallback? onRecommendationTap;
  final EdgeInsetsGeometry? padding;
  final bool showRefreshButton;
  final bool autoRefresh;
  final Duration refreshInterval;

  const ContentRecommendationsWidget({
    Key? key,
    required this.userManager,
    required this.movies,
    required this.series,
    this.showMovies = true,
    this.showSeries = true,
    this.maxRecommendations = 12,
    this.onRecommendationTap,
    this.padding,
    this.showRefreshButton = true,
    this.autoRefresh = false,
    this.refreshInterval = const Duration(hours: 6),
  }) : super(key: key);

  @override
  State<ContentRecommendationsWidget> createState() => _ContentRecommendationsWidgetState();
}

class _ContentRecommendationsWidgetState extends State<ContentRecommendationsWidget> {
  late final ContentRecommendationEngine _recommendationEngine;
  List<RecommendedContent> _recommendations = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  DateTime? _lastRefreshTime;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _recommendationEngine = ContentRecommendationEngine(
      userManager: widget.userManager,
      allMovies: widget.movies,
      allSeries: widget.series,
    );
    
    _loadRecommendations();
    
    if (widget.autoRefresh) {
      _startAutoRefresh();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRecommendations() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
    });

    try {
      final recommendations = await _recommendationEngine.getPersonalizedRecommendations(
        limit: widget.maxRecommendations,
        includeMovies: widget.showMovies,
        includeSeries: widget.showSeries,
        excludeWatched: true,
      );

      if (mounted) {
        setState(() {
          _recommendations = recommendations;
          _isLoading = false;
          _lastRefreshTime = DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(widget.refreshInterval, (_) {
      if (mounted) {
        _loadRecommendations();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 4,
      margin: widget.padding ?? const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.recommend,
                  color: theme.primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recommended for You',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_lastRefreshTime != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Updated ${_formatTimeAgo(_lastRefreshTime!)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.showRefreshButton && !_isLoading)
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadRecommendations,
                    tooltip: 'Refresh Recommendations',
                  ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            if (_isLoading)
              _buildLoadingWidget(theme)
            else if (_hasError)
              _buildErrorWidget(theme)
            else if (_recommendations.isEmpty)
              _buildEmptyWidget(theme)
            else
              _buildRecommendationsGrid(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingWidget(ThemeData theme) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Finding recommendations...',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(ThemeData theme) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load recommendations',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              onPressed: _loadRecommendations,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget(ThemeData theme) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No recommendations available',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Start watching content to get personalized recommendations',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsGrid(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.7,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _recommendations.length,
          itemBuilder: (context, index) {
            final recommendation = _recommendations[index];
            return _RecommendationCard(
              recommendation: recommendation,
              onTap: () => _onRecommendationTap(recommendation),
            );
          },
        ),
        if (_recommendations.length >= widget.maxRecommendations) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.explore),
              label: const Text('View More Recommendations'),
              onPressed: () => _onViewMoreTap(),
            ),
          ),
        ],
      ],
    );
  }

  void _onRecommendationTap(RecommendedContent recommendation) {
    // Track recommendation interaction
    _trackRecommendationInteraction(recommendation);
    
    // Call external tap handler if provided
    if (widget.onRecommendationTap != null) {
      widget.onRecommendationTap!();
    }
    
    // Navigate to content detail or player
    _navigateToContent(recommendation);
  }

  void _onViewMoreTap() {
    // Navigate to full recommendations screen
    Navigator.pushNamed(
      context,
      '/recommendations',
      arguments: {
        'userManager': widget.userManager,
        'movies': widget.movies,
        'series': widget.series,
      },
    );
  }

  Future<void> _trackRecommendationInteraction(RecommendedContent recommendation) async {
    try {
      // This would integrate with your analytics system
      // For now, we'll just log it
      print('Recommendation tapped: ${recommendation.title} (${recommendation.contentType})');
      print('Reason: ${recommendation.reason}');
      print('Score: ${recommendation.score}');
    } catch (e) {
      print('Error tracking recommendation interaction: $e');
    }
  }

  void _navigateToContent(RecommendedContent recommendation) {
    // Navigate based on content type
    if (recommendation.contentType == 'movie') {
      Navigator.pushNamed(
        context,
        '/player',
        arguments: {
          'type': 'movie',
          'content': _findMovieById(recommendation.contentId),
        },
      );
    } else if (recommendation.contentType == 'series') {
      Navigator.pushNamed(
        context,
        '/series_detail',
        arguments: {
          'series': _findSeriesById(recommendation.contentId),
        },
      );
    }
  }

  Movie? _findMovieById(String id) {
    try {
      return widget.movies.firstWhere((movie) => movie.id == id);
    } catch (e) {
      return null;
    }
  }

  Series? _findSeriesById(String id) {
    try {
      return widget.series.firstWhere((series) => series.id == id);
    } catch (e) {
      return null;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

class _RecommendationCard extends StatelessWidget {
  final RecommendedContent recommendation;
  final VoidCallback onTap;

  const _RecommendationCard({
    required this.recommendation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster/Thumbnail
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.cardColor.withOpacity(0.5),
                  image: recommendation.poster != null
                      ? DecorationImage(
                          image: NetworkImage(recommendation.poster!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: recommendation.poster == null
                    ? Center(
                        child: Icon(
                          recommendation.contentType == 'movie' 
                              ? Icons.movie 
                              : Icons.tv,
                          size: 48,
                          color: Colors.grey,
                        ),
                      )
                    : null,
              ),
            ),
            
            // Content Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    recommendation.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 4),
                  
                  // Content Type and Rating
                  Row(
                    children: [
                      Icon(
                        recommendation.contentType == 'movie' 
                            ? Icons.movie 
                            : Icons.tv,
                        size: 16,
                        color: theme.primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        recommendation.contentType == 'movie' ? 'Movie' : 'Series',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                      const Spacer(),
                      if (recommendation.metadata?['rating'] != null) ...[
                        Icon(
                          Icons.star,
                          size: 16,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          recommendation.metadata!['rating'],
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                  
                  const SizedBox(height: 4),
                  
                  // Recommendation Reason
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getScoreColor(recommendation.score, theme),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      recommendation.reason,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  
                  // Genre
                  if (recommendation.metadata?['genre'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      recommendation.metadata!['genre'],
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(double score, ThemeData theme) {
    if (score >= 0.8) {
      return Colors.green;
    } else if (score >= 0.6) {
      return theme.primaryColor;
    } else if (score >= 0.4) {
      return Colors.orange;
    } else {
      return Colors.grey;
    }
  }
}