import 'package:flutter/material.dart';
import 'package:rose_player/core/recommendations/content_recommendation_engine.dart';
import 'package:rose_player/core/user/user_manager.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/presentation/widgets/recommendations/content_recommendations_widget.dart';

/// Full-screen recommendations page with advanced filtering and sorting options
class RecommendationsScreen extends StatefulWidget {
  final UserManager userManager;
  final List<Movie> movies;
  final List<Series> series;

  const RecommendationsScreen({
    Key? key,
    required this.userManager,
    required this.movies,
    required this.series,
  }) : super(key: key);

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> 
    with SingleTickerProviderStateMixin {
  late final ContentRecommendationEngine _recommendationEngine;
  late TabController _tabController;
  
  List<RecommendedContent> _allRecommendations = [];
  List<RecommendedContent> _movieRecommendations = [];
  List<RecommendedContent> _seriesRecommendations = [];
  List<RecommendedContent> _trendingRecommendations = [];
  
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  
  // Filter options
  bool _excludeWatched = true;
  String _sortBy = 'score'; // score, recency, popularity, alphabetical
  String _filterByGenre = 'all';
  String _filterByYear = 'all';
  
  // Available options
  final List<String> _sortOptions = [
    'score',
    'recency', 
    'popularity',
    'alphabetical'
  ];
  
  final List<String> _genreOptions = [
    'all',
    'action',
    'comedy',
    'drama',
    'thriller',
    'horror',
    'sci-fi',
    'romance',
    'documentary'
  ];
  
  final List<String> _yearOptions = [
    'all',
    '2024',
    '2023',
    '2022',
    '2021',
    '2020',
    '2019',
    '2018',
    '2010s',
    '2000s',
    'classic'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _recommendationEngine = ContentRecommendationEngine(
      userManager: widget.userManager,
      allMovies: widget.movies,
      allSeries: widget.series,
    );
    _loadRecommendations();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
      // Load all types of recommendations
      final allRecs = await _recommendationEngine.getPersonalizedRecommendations(
        limit: 50,
        includeMovies: true,
        includeSeries: true,
        excludeWatched: _excludeWatched,
      );
      
      final movieRecs = await _recommendationEngine.getPersonalizedRecommendations(
        limit: 25,
        includeMovies: true,
        includeSeries: false,
        excludeWatched: _excludeWatched,
      );
      
      final seriesRecs = await _recommendationEngine.getPersonalizedRecommendations(
        limit: 25,
        includeMovies: false,
        includeSeries: true,
        excludeWatched: _excludeWatched,
      );
      
      final trendingRecs = await _recommendationEngine.getTrendingContent(
        limit: 25,
        includeMovies: true,
        includeSeries: true,
      );

      if (mounted) {
        setState(() {
          _allRecommendations = allRecs;
          _movieRecommendations = movieRecs;
          _seriesRecommendations = seriesRecs;
          _trendingRecommendations = trendingRecs;
          _isLoading = false;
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

  List<RecommendedContent> _applyFilters(List<RecommendedContent> recommendations) {
    var filtered = recommendations;
    
    // Apply genre filter
    if (_filterByGenre != 'all') {
      filtered = filtered.where((rec) {
        final genre = rec.metadata?['genre']?.toString().toLowerCase() ?? '';
        return genre.contains(_filterByGenre);
      }).toList();
    }
    
    // Apply year filter
    if (_filterByYear != 'all') {
      filtered = filtered.where((rec) {
        final year = rec.metadata?['year']?.toString() ?? '';
        switch (_filterByYear) {
          case '2024':
          case '2023':
          case '2022':
          case '2021':
          case '2020':
          case '2019':
          case '2018':
            return year == _filterByYear;
          case '2010s':
            return year.startsWith('201');
          case '2000s':
            return year.startsWith('200');
          case 'classic':
            return int.tryParse(year) != null && int.parse(year) < 2000;
          default:
            return true;
        }
      }).toList();
    }
    
    // Apply sorting
    switch (_sortBy) {
      case 'score':
        filtered.sort((a, b) => b.score.compareTo(a.score));
        break;
      case 'recency':
        filtered.sort((a, b) {
          final aDate = DateTime.tryParse(a.metadata?['releaseDate'] ?? '') ?? DateTime(2000);
          final bDate = DateTime.tryParse(b.metadata?['releaseDate'] ?? '') ?? DateTime(2000);
          return bDate.compareTo(aDate);
        });
        break;
      case 'popularity':
        filtered.sort((a, b) {
          final aPop = double.tryParse(a.metadata?['popularity'] ?? '0') ?? 0;
          final bPop = double.tryParse(b.metadata?['popularity'] ?? '0') ?? 0;
          return bPop.compareTo(aPop);
        });
        break;
      case 'alphabetical':
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Content Recommendations'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecommendations,
            tooltip: 'Refresh Recommendations',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
            tooltip: 'Filter & Sort',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'For You'),
            Tab(text: 'Movies'),
            Tab(text: 'Series'),
            Tab(text: 'Trending'),
          ],
        ),
      ),
      body: _isLoading
          ? _buildLoadingWidget()
          : _hasError
              ? _buildErrorWidget()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRecommendationsList(_applyFilters(_allRecommendations)),
                    _buildRecommendationsList(_applyFilters(_movieRecommendations)),
                    _buildRecommendationsList(_applyFilters(_seriesRecommendations)),
                    _buildRecommendationsList(_applyFilters(_trendingRecommendations)),
                  ],
                ),
    );
  }

  Widget _buildLoadingWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading personalized recommendations...'),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Failed to load recommendations',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
    );
  }

  Widget _buildRecommendationsList(List<RecommendedContent> recommendations) {
    if (recommendations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No recommendations match your filters',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters or watch more content',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.filter_list_off),
              label: const Text('Clear Filters'),
              onPressed: () {
                setState(() {
                  _filterByGenre = 'all';
                  _filterByYear = 'all';
                  _sortBy = 'score';
                });
              },
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: recommendations.length,
      itemBuilder: (context, index) {
        final recommendation = recommendations[index];
        return _RecommendationCard(
          recommendation: recommendation,
          onTap: () => _onRecommendationTap(recommendation),
        );
      },
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Filter & Sort Recommendations'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sort By
                const Text('Sort By:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._sortOptions.map((option) => RadioListTile<String>(
                  title: Text(_getSortOptionLabel(option)),
                  value: option,
                  groupValue: _sortBy,
                  onChanged: (value) {
                    setState(() => _sortBy = value!);
                  },
                )),
                
                const Divider(),
                
                // Genre Filter
                const Text('Genre:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _filterByGenre,
                  isExpanded: true,
                  items: _genreOptions.map((genre) => DropdownMenuItem(
                    value: genre,
                    child: Text(_capitalizeFirst(genre)),
                  )).toList(),
                  onChanged: (value) {
                    setState(() => _filterByGenre = value!);
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Year Filter
                const Text('Year:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _filterByYear,
                  isExpanded: true,
                  items: _yearOptions.map((year) => DropdownMenuItem(
                    value: year,
                    child: Text(_formatYearOption(year)),
                  )).toList(),
                  onChanged: (value) {
                    setState(() => _filterByYear = value!);
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Exclude Watched
                CheckboxListTile(
                  title: const Text('Exclude watched content'),
                  value: _excludeWatched,
                  onChanged: (value) {
                    setState(() => _excludeWatched = value!);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // Trigger UI update
                if (mounted) {
                  setState(() {});
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  String _getSortOptionLabel(String option) {
    switch (option) {
      case 'score':
        return 'Best Match';
      case 'recency':
        return 'Most Recent';
      case 'popularity':
        return 'Most Popular';
      case 'alphabetical':
        return 'A-Z';
      default:
        return option;
    }
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _formatYearOption(String year) {
    switch (year) {
      case 'all':
        return 'All Years';
      case '2010s':
        return '2010s (2010-2019)';
      case '2000s':
        return '2000s (2000-2009)';
      case 'classic':
        return 'Classic (Before 2000)';
      default:
        return year;
    }
  }

  void _onRecommendationTap(RecommendedContent recommendation) {
    // Track recommendation interaction
    _trackRecommendationInteraction(recommendation);
    
    // Navigate to content detail or player
    _navigateToContent(recommendation);
  }

  Future<void> _trackRecommendationInteraction(RecommendedContent recommendation) async {
    try {
      // This would integrate with your analytics system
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
}

// Reuse the same RecommendationCard from the widget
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