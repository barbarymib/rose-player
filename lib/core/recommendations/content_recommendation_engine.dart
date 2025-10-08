import 'dart:math';
import 'package:rose_player/core/user/user_manager.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Content recommendation engine based on viewing history and user preferences
class ContentRecommendationEngine {
  static const String _recommendationCacheKey = 'content_recommendations_cache';
  static const Duration _cacheExpiry = Duration(hours: 6);
  static const int _maxRecommendations = 20;
  static const double _minSimilarityScore = 0.3;
  
  final UserManager _userManager;
  final List<Movie> _allMovies;
  final List<Series> _allSeries;
  
  ContentRecommendationEngine({
    required UserManager userManager,
    required List<Movie> allMovies,
    required List<Series> allSeries,
  }) : _userManager = userManager,
       _allMovies = allMovies,
       _allSeries = allSeries;

  /// Get personalized content recommendations
  Future<List<RecommendedContent>> getPersonalizedRecommendations({
    int limit = 12,
    bool includeMovies = true,
    bool includeSeries = true,
    bool excludeWatched = true,
  }) async {
    try {
      // Get user viewing history
      final watchHistory = await _userManager.getWatchHistory(limit: 100);
      
      if (watchHistory.isEmpty) {
        // Return popular content if no history
        return _getPopularContent(limit: limit, includeMovies: includeMovies, includeSeries: includeSeries);
      }

      // Get user favorites
      final favorites = await _userManager.getFavorites();
      
      // Generate recommendations based on viewing patterns
      final recommendations = <RecommendedContent>[];
      
      // Content-based filtering
      final contentBased = await _getContentBasedRecommendations(
        watchHistory: watchHistory,
        favorites: favorites,
        limit: limit ~/ 2,
        includeMovies: includeMovies,
        includeSeries: includeSeries,
        excludeWatched: excludeWatched,
      );
      recommendations.addAll(contentBased);

      // Collaborative filtering (simplified)
      final collaborative = await _getCollaborativeRecommendations(
        watchHistory: watchHistory,
        limit: limit ~/ 3,
        includeMovies: includeMovies,
        includeSeries: includeSeries,
        excludeWatched: excludeWatched,
      );
      recommendations.addAll(collaborative);

      // Trending content
      final trending = await _getTrendingContent(
        limit: limit - recommendations.length,
        includeMovies: includeMovies,
        includeSeries: includeSeries,
        excludeWatched: excludeWatched,
      );
      recommendations.addAll(trending);

      // Remove duplicates and sort by score
      final uniqueRecommendations = _removeDuplicates(recommendations);
      uniqueRecommendations.sort((a, b) => b.score.compareTo(a.score));

      return uniqueRecommendations.take(limit).toList();
    } catch (e) {
      // Fallback to popular content on error
      return _getPopularContent(limit: limit, includeMovies: includeMovies, includeSeries: includeSeries);
    }
  }

  /// Get content-based recommendations using similarity scoring
  Future<List<RecommendedContent>> _getContentBasedRecommendations({
    required List<WatchHistoryItem> watchHistory,
    required List<FavoriteItem> favorites,
    required int limit,
    required bool includeMovies,
    required bool includeSeries,
    required bool excludeWatched,
  }) async {
    final recommendations = <RecommendedContent>[];
    final watchedContentIds = watchHistory.map((h) => h.contentId).toSet();
    
    // Analyze viewing patterns
    final genrePreferences = _analyzeGenrePreferences(watchHistory);
    final yearPreferences = _analyzeYearPreferences(watchHistory);
    final contentTypePreferences = _analyzeContentTypePreferences(watchHistory);

    // Score movies
    if (includeMovies) {
      for (final movie in _allMovies) {
        if (excludeWatched && watchedContentIds.contains(movie.id)) continue;
        
        final score = _calculateContentSimilarity(
          content: movie,
          genrePreferences: genrePreferences,
          yearPreferences: yearPreferences,
          watchedContent: watchHistory,
          favoritedContent: favorites,
        );
        
        if (score >= _minSimilarityScore) {
          recommendations.add(RecommendedContent(
            contentId: movie.id,
            title: movie.title,
            contentType: 'movie',
            poster: movie.poster,
            description: movie.description,
            score: score,
            reason: _generateRecommendationReason(score, genrePreferences),
            metadata: {
              'genre': movie.genre,
              'year': movie.year,
              'rating': movie.rating,
            },
          ));
        }
      }
    }

    // Score series
    if (includeSeries) {
      for (final series in _allSeries) {
        if (excludeWatched && watchedContentIds.contains(series.id)) continue;
        
        final score = _calculateContentSimilarity(
          content: series,
          genrePreferences: genrePreferences,
          yearPreferences: yearPreferences,
          watchedContent: watchHistory,
          favoritedContent: favorites,
        );
        
        if (score >= _minSimilarityScore) {
          recommendations.add(RecommendedContent(
            contentId: series.id,
            title: series.title,
            contentType: 'series',
            poster: series.poster,
            description: series.description,
            score: score,
            reason: _generateRecommendationReason(score, genrePreferences),
            metadata: {
              'genre': series.genre,
              'year': series.year,
              'rating': series.rating,
              'seasons': series.seasons.length,
            },
          ));
        }
      }
    }

    return recommendations..sort((a, b) => b.score.compareTo(a.score));
  }

  /// Get collaborative recommendations (simplified version)
  Future<List<RecommendedContent>> _getCollaborativeRecommendations({
    required List<WatchHistoryItem> watchHistory,
    required int limit,
    required bool includeMovies,
    required bool includeSeries,
    required bool excludeWatched,
  }) async {
    // This is a simplified collaborative filtering implementation
    // In a real system, this would analyze patterns from multiple users
    
    final recommendations = <RecommendedContent>[];
    final watchedContentIds = watchHistory.map((h) => h.contentId).toSet();
    
    // Find content frequently watched together (simplified)
    final relatedContent = _findRelatedContent(watchHistory);
    
    for (final related in relatedContent) {
      if (excludeWatched && watchedContentIds.contains(related.contentId)) continue;
      
      recommendations.add(RecommendedContent(
        contentId: related.contentId,
        title: related.title,
        contentType: related.contentType,
        poster: related.poster,
        description: related.description,
        score: related.score * 0.8, // Slightly lower weight for collaborative
        reason: 'Popular with similar viewers',
        metadata: related.metadata,
      ));
    }
    
    return recommendations.take(limit).toList();
  }

  /// Get trending content
  Future<List<RecommendedContent>> _getTrendingContent({
    required int limit,
    required bool includeMovies,
    required bool includeSeries,
    required bool excludeWatched,
  }) async {
    final recommendations = <RecommendedContent>[];
    final watchedContentIds = _userManager.getWatchHistorySync(limit: 1000).map((h) => h.contentId).toSet();
    
    // Simulate trending based on ratings and recency
    final trendingMovies = includeMovies 
        ? _allMovies.where((m) => !excludeWatched || !watchedContentIds.contains(m.id))
                   .where((m) => _isTrending(m.rating))
                   .take(limit ~/ 2)
        : [];
    
    final trendingSeries = includeSeries
        ? _allSeries.where((s) => !excludeWatched || !watchedContentIds.contains(s.id))
                   .where((s) => _isTrending(s.rating))
                   .take(limit ~/ 2)
        : [];

    for (final movie in trendingMovies) {
      recommendations.add(RecommendedContent(
        contentId: movie.id,
        title: movie.title,
        contentType: 'movie',
        poster: movie.poster,
        description: movie.description,
        score: 0.7, // Base trending score
        reason: 'Trending now',
        metadata: {
          'genre': movie.genre,
          'year': movie.year,
          'rating': movie.rating,
        },
      ));
    }

    for (final series in trendingSeries) {
      recommendations.add(RecommendedContent(
        contentId: series.id,
        title: series.title,
        contentType: 'series',
        poster: series.poster,
        description: series.description,
        score: 0.7, // Base trending score
        reason: 'Trending now',
        metadata: {
          'genre': series.genre,
          'year': series.year,
          'rating': series.rating,
          'seasons': series.seasons.length,
        },
      ));
    }

    return recommendations;
  }

  /// Get popular content as fallback
  List<RecommendedContent> _getPopularContent({
    required int limit,
    required bool includeMovies,
    required bool includeSeries,
  }) {
    final recommendations = <RecommendedContent>[];
    
    // Get highest rated content
    if (includeMovies) {
      final popularMovies = _allMovies
          .where((m) => _hasGoodRating(m.rating))
          .take(limit ~/ 2)
          .toList();
      
      for (final movie in popularMovies) {
        recommendations.add(RecommendedContent(
          contentId: movie.id,
          title: movie.title,
          contentType: 'movie',
          poster: movie.poster,
          description: movie.description,
          score: 0.6,
          reason: 'Popular choice',
          metadata: {
            'genre': movie.genre,
            'year': movie.year,
            'rating': movie.rating,
          },
        ));
      }
    }

    if (includeSeries) {
      final popularSeries = _allSeries
          .where((s) => _hasGoodRating(s.rating))
          .take(limit ~/ 2)
          .toList();
      
      for (final series in popularSeries) {
        recommendations.add(RecommendedContent(
          contentId: series.id,
          title: series.title,
          contentType: 'series',
          poster: series.poster,
          description: series.description,
          score: 0.6,
          reason: 'Popular choice',
          metadata: {
            'genre': series.genre,
            'year': series.year,
            'rating': series.rating,
            'seasons': series.seasons.length,
          },
        ));
      }
    }

    return recommendations;
  }

  // Analysis methods

  Map<String, double> _analyzeGenrePreferences(List<WatchHistoryItem> watchHistory) {
    final genreCounts = <String, int>{};
    
    for (final history in watchHistory) {
      final metadata = history.metadata;
      if (metadata != null && metadata['genre'] != null) {
        final genres = metadata['genre'].toString().split(',').map((g) => g.trim());
        for (final genre in genres) {
          genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
        }
      }
    }
    
    // Convert to preferences (normalized scores)
    final total = genreCounts.values.fold(0, (a, b) => a + b);
    final preferences = <String, double>{};
    
    if (total > 0) {
      for (final entry in genreCounts.entries) {
        preferences[entry.key] = entry.value / total;
      }
    }
    
    return preferences;
  }

  Map<String, double> _analyzeYearPreferences(List<WatchHistoryItem> watchHistory) {
    final yearCounts = <String, int>{};
    
    for (final history in watchHistory) {
      final metadata = history.metadata;
      if (metadata != null && metadata['year'] != null) {
        final year = metadata['year'].toString();
        yearCounts[year] = (yearCounts[year] ?? 0) + 1;
      }
    }
    
    // Convert to preferences
    final total = yearCounts.values.fold(0, (a, b) => a + b);
    final preferences = <String, double>{};
    
    if (total > 0) {
      for (final entry in yearCounts.entries) {
        preferences[entry.key] = entry.value / total;
      }
    }
    
    return preferences;
  }

  Map<String, double> _analyzeContentTypePreferences(List<WatchHistoryItem> watchHistory) {
    final typeCounts = <String, int>{};
    
    for (final history in watchHistory) {
      final contentType = history.contentType ?? 'unknown';
      typeCounts[contentType] = (typeCounts[contentType] ?? 0) + 1;
    }
    
    // Convert to preferences
    final total = typeCounts.values.fold(0, (a, b) => a + b);
    final preferences = <String, double>{};
    
    if (total > 0) {
      for (final entry in typeCounts.entries) {
        preferences[entry.key] = entry.value / total;
      }
    }
    
    return preferences;
  }

  // Scoring methods

  double _calculateContentSimilarity({
    required dynamic content,
    required Map<String, double> genrePreferences,
    required Map<String, double> yearPreferences,
    required List<WatchHistoryItem> watchedContent,
    required List<FavoriteItem> favoritedContent,
  }) {
    double score = 0.0;
    
    // Genre similarity
    final contentGenres = _extractGenres(content);
    for (final genre in contentGenres) {
      if (genrePreferences.containsKey(genre)) {
        score += genrePreferences[genre]! * 0.4; // Genre weight
      }
    }
    
    // Year similarity
    final contentYear = _extractYear(content);
    if (contentYear != null && yearPreferences.containsKey(contentYear)) {
      score += yearPreferences[contentYear]! * 0.2; // Year weight
    }
    
    // Rating boost
    final rating = _extractRating(content);
    if (_hasGoodRating(rating)) {
      score += 0.2;
    }
    
    // Favorite boost
    if (favoritedContent.any((f) => _contentMatches(content, f.contentId))) {
      score += 0.1;
    }
    
    // Recency factor (more recent content gets slight boost)
    final recencyScore = _calculateRecencyScore(content);
    score += recencyScore * 0.1;
    
    return score.clamp(0.0, 1.0);
  }

  // Helper methods

  List<String> _extractGenres(dynamic content) {
    final genreString = content is Movie ? content.genre : 
                        content is Series ? content.genre : null;
    return genreString?.split(',').map((g) => g.trim()).toList() ?? [];
  }

  String? _extractYear(dynamic content) {
    return content is Movie ? content.year : 
           content is Series ? content.year : null;
  }

  String? _extractRating(dynamic content) {
    return content is Movie ? content.rating : 
           content is Series ? content.rating : null;
  }

  bool _hasGoodRating(String? rating) {
    if (rating == null) return false;
    try {
      final ratingValue = double.parse(rating);
      return ratingValue >= 7.0; // 7+ is considered good
    } catch (e) {
      return false;
    }
  }

  bool _isTrending(String? rating) {
    if (rating == null) return false;
    try {
      final ratingValue = double.parse(rating);
      return ratingValue >= 8.0; // 8+ is considered trending
    } catch (e) {
      return false;
    }
  }

  bool _contentMatches(dynamic content, String contentId) {
    return (content is Movie && content.id == contentId) ||
           (content is Series && content.id == contentId);
  }

  double _calculateRecencyScore(dynamic content) {
    final year = _extractYear(content);
    if (year == null) return 0.0;
    
    try {
      final yearInt = int.parse(year);
      final currentYear = DateTime.now().year;
      final age = currentYear - yearInt;
      
      // Recent content (0-2 years) gets higher score
      if (age <= 2) return 1.0;
      if (age <= 5) return 0.8;
      if (age <= 10) return 0.6;
      return 0.3; // Older content
    } catch (e) {
      return 0.0;
    }
  }

  List<RecommendedContent> _findRelatedContent(List<WatchHistoryItem> watchHistory) {
    // Simplified implementation - in real system would use collaborative data
    final related = <RecommendedContent>[];
    final watchedIds = watchHistory.map((h) => h.contentId).toSet();
    
    // Find content with similar metadata
    for (final movie in _allMovies) {
      if (watchedIds.contains(movie.id)) continue;
      
      // Simple similarity based on genre overlap
      final similarity = _calculateSimpleSimilarity(movie, watchHistory);
      if (similarity > 0.5) {
        related.add(RecommendedContent(
          contentId: movie.id,
          title: movie.title,
          contentType: 'movie',
          poster: movie.poster,
          description: movie.description,
          score: similarity,
          reason: 'Related to your interests',
          metadata: {
            'genre': movie.genre,
            'year': movie.year,
            'rating': movie.rating,
          },
        ));
      }
    }
    
    return related.take(10).toList();
  }

  double _calculateSimpleSimilarity(Movie movie, List<WatchHistoryItem> watchHistory) {
    double score = 0.0;
    
    for (final history in watchHistory) {
      final metadata = history.metadata;
      if (metadata != null) {
        // Genre similarity
        final historyGenres = metadata['genre']?.toString().split(',').map((g) => g.trim()) ?? [];
        final movieGenres = movie.genre?.split(',').map((g) => g.trim()) ?? [];
        
        final commonGenres = historyGenres.where((g) => movieGenres.contains(g)).length;
        if (historyGenres.isNotEmpty) {
          score += (commonGenres / historyGenres.length) * 0.7;
        }
        
        // Year similarity (within 5 years)
        final historyYear = metadata['year']?.toString();
        if (historyYear != null && movie.year != null) {
          try {
            final historyYearInt = int.parse(historyYear);
            final movieYearInt = int.parse(movie.year!);
            if ((historyYearInt - movieYearInt).abs() <= 5) {
              score += 0.3;
            }
          } catch (e) {
            // Ignore parsing errors
          }
        }
      }
    }
    
    return (score / watchHistory.length).clamp(0.0, 1.0);
  }

  List<RecommendedContent> _removeDuplicates(List<RecommendedContent> recommendations) {
    final seen = <String>{};
    return recommendations.where((rec) => seen.add(rec.contentId)).toList();
  }

  String _generateRecommendationReason(double score, Map<String, double> genrePreferences) {
    if (score >= 0.8) {
      return 'Highly recommended for you';
    } else if (score >= 0.6) {
      return 'Based on your viewing history';
    } else if (score >= 0.4) {
      return 'You might also like';
    } else {
      return 'Related content';
    }
  }
}

/// Recommended content item
class RecommendedContent {
  final String contentId;
  final String title;
  final String contentType; // 'movie' or 'series'
  final String? poster;
  final String? description;
  final double score;
  final String reason;
  final Map<String, dynamic>? metadata;

  RecommendedContent({
    required this.contentId,
    required this.title,
    required this.contentType,
    this.poster,
    this.description,
    required this.score,
    required this.reason,
    this.metadata,
  });

  factory RecommendedContent.fromJson(Map<String, dynamic> json) {
    return RecommendedContent(
      contentId: json['content_id'],
      title: json['title'],
      contentType: json['content_type'],
      poster: json['poster'],
      description: json['description'],
      score: json['score']?.toDouble() ?? 0.0,
      reason: json['reason'] ?? '',
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content_id': contentId,
      'title': title,
      'content_type': contentType,
      'poster': poster,
      'description': description,
      'score': score,
      'reason': reason,
      'metadata': metadata,
    };
  }
}