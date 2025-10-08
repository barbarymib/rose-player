import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rose_player/presentation/blocs/series/series_bloc.dart';
import 'package:rose_player/presentation/blocs/series/series_event.dart';
import 'package:rose_player/presentation/blocs/series/series_state.dart';
import 'package:rose_player/presentation/widgets/common/gradient_button.dart';
import 'package:rose_player/presentation/widgets/common/gradient_text_field.dart';
import 'package:rose_player/domain/entities/series.dart';

class SeriesScreen extends StatefulWidget {
  const SeriesScreen({super.key});

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedGenre = 'All';

  final List<String> _genres = [
    'All', 'Action', 'Comedy', 'Drama', 'Horror', 'Romance', 
    'Sci-Fi', 'Thriller', 'Crime', 'Mystery', 'Adventure'
  ];

  @override
  void initState() {
    super.initState();
    context.read<SeriesBloc>().add(LoadSeries());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      context.read<SeriesBloc>().add(LoadSeries());
    } else {
      context.read<SeriesBloc>().add(SearchSeries(query));
    }
  }

  void _onGenreSelected(String genre) {
    setState(() {
      _selectedGenre = genre;
    });
    if (genre == 'All') {
      context.read<SeriesBloc>().add(LoadSeries());
    } else {
      context.read<SeriesBloc>().add(FilterSeriesByGenre(genre));
    }
  }

  void _onSeriesSelected(Series series) {
    context.push('/player', extra: {
      'series': series,
      'url': series.streamUrl,
      'title': series.title,
      'type': 'series',
    });
  }

  void _toggleFavorite(Series series) {
    context.read<SeriesBloc>().add(ToggleSeriesFavorite(series.id, !series.isFavorite));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    ),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'TV Series',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: GradientTextField(
                controller: _searchController,
                hintText: 'Search TV Series...',
                prefixIcon: Icons.search,
                onChanged: _onSearchChanged,
              ),
            ),
            
            // Genre Filter
            Container(
              height: 50,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _genres.length,
                itemBuilder: (context, index) {
                  final genre = _genres[index];
                  final isSelected = genre == _selectedGenre;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GradientButton(
                      text: genre,
                      onPressed: () => _onGenreSelected(genre),
                      isSelected: isSelected,
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  );
                },
              ),
            ),
            
            // Content
            Expanded(
              child: BlocBuilder<SeriesBloc, SeriesState>(
                builder: (context, state) {
                  if (state is SeriesLoading) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  }
                  
                  if (state is SeriesError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Theme.of(context).colorScheme.error.withOpacity(0.7),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading series',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.message,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                            ),
                          ),
                          const SizedBox(height: 16),
                          GradientButton(
                            text: 'Retry',
                            icon: Icons.refresh,
                            onPressed: () => context.read<SeriesBloc>().add(LoadSeries()),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  if (state is SeriesLoaded) {
                    final series = state.series;
                    
                    if (series.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.tv_off,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No series found',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    
                    return GridView.builder(
                      padding: const EdgeInsets.all(24),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.7,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: series.length,
                      itemBuilder: (context, index) {
                        final item = series[index];
                        return _buildSeriesCard(context, item);
                      },
                    );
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
  
  Widget _buildSeriesCard(BuildContext context, Series series) {
    return GestureDetector(
      onTap: () => _onSeriesSelected(series),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.15),
              Theme.of(context).colorScheme.secondary.withOpacity(0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  color: Theme.of(context).colorScheme.surface.withOpacity(0.1),
                ),
                child: series.posterUrl != null
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        child: Image.network(
                          series.posterUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.tv,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                            );
                          },
                        ),
                      )
                    : Icon(
                        Icons.tv,
                        size: 64,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                      ),
              ),
            ),
            
            // Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      series.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          series.genre,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        
                        IconButton(
                          icon: Icon(
                            series.isFavorite ? Icons.favorite : Icons.favorite_border,
                            size: 20,
                            color: series.isFavorite
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          ),
                          onPressed: () => _toggleFavorite(series),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}