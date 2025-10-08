import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/favorites/favorites_bloc.dart';
import 'package:rose_player/presentation/screens/player_screen.dart';
import 'package:rose_player/presentation/widgets/gradient_text_field.dart';
import 'package:rose_player/presentation/widgets/gradient_button.dart';
import 'package:rose_player/presentation/theme/app_theme.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    context.read<FavoritesBloc>().add(const LoadFavorites());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
            _buildSearchAndFilter(theme),
            _buildContent(),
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
            'المفضلة',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          BlocBuilder<FavoritesBloc, FavoritesState>(
            builder: (context, state) {
              if (state is FavoritesLoaded && state.totalFavorites > 0) {
                return Text(
                  '${state.totalFavorites} عنصر',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withOpacity(0.8),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GradientTextField(
            controller: _searchController,
            hintText: 'ابحث في المفضلة...',
            prefixIcon: const Icon(Icons.search),
            onChanged: (query) {
              context.read<FavoritesBloc>().add(SearchFavorites(query));
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  text: 'الكل',
                  isSelected: _selectedFilter == 'all',
                  onPressed: () {
                    setState(() => _selectedFilter = 'all');
                    context.read<FavoritesBloc>().add(const FilterFavoritesByType('all'));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GradientButton(
                  text: 'قنوات',
                  isSelected: _selectedFilter == 'channel',
                  onPressed: () {
                    setState(() => _selectedFilter = 'channel');
                    context.read<FavoritesBloc>().add(const FilterFavoritesByType('channel'));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GradientButton(
                  text: 'أفلام',
                  isSelected: _selectedFilter == 'movie',
                  onPressed: () {
                    setState(() => _selectedFilter = 'movie');
                    context.read<FavoritesBloc>().add(const FilterFavoritesByType('movie'));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GradientButton(
                  text: 'مسلسلات',
                  isSelected: _selectedFilter == 'series',
                  onPressed: () {
                    setState(() => _selectedFilter = 'series');
                    context.read<FavoritesBloc>().add(const FilterFavoritesByType('series'));
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Expanded(
      child: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state is FavoritesLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (state is FavoritesError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'حدث خطأ',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    text: 'إعادة المحاولة',
                    onPressed: () {
                      context.read<FavoritesBloc>().add(const LoadFavorites());
                    },
                  ),
                ],
              ),
            );
          }
          
          if (state is FavoritesLoaded) {
            if (state.totalFavorites == 0) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 120,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'لا توجد عناصر في المفضلة',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'أضف قنوات، أفلام أو مسلسلات إلى مفضلتك',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[500],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }
            
            return _buildFavoritesGrid(state);
          }
          
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildFavoritesGrid(FavoritesLoaded state) {
    final items = <Widget>[];
    
    if (state.channels.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'channel')) {
      items.addAll(state.channels.map((channel) => _buildChannelCard(channel)));
    }
    
    if (state.movies.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'movie')) {
      items.addAll(state.movies.map((movie) => _buildMovieCard(movie)));
    }
    
    if (state.series.isNotEmpty && (_selectedFilter == 'all' || _selectedFilter == 'series')) {
      items.addAll(state.series.map((series) => _buildSeriesCard(series)));
    }
    
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => items[index],
    );
  }

  Widget _buildChannelCard(dynamic channel) {
    return _buildFavoriteCard(
      title: channel.name,
      subtitle: channel.category ?? 'قناة',
      imageUrl: channel.logo,
      icon: Icons.tv,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlayerScreen(
              mediaUrl: channel.url,
              title: channel.name,
              mediaType: 'channel',
            ),
          ),
        );
      },
      onRemove: () {
        context.read<FavoritesBloc>().add(ToggleChannelFavorite(channel));
      },
    );
  }

  Widget _buildMovieCard(dynamic movie) {
    return _buildFavoriteCard(
      title: movie.title,
      subtitle: '${movie.genre ?? ''} • ${movie.year ?? ''}',
      imageUrl: movie.poster,
      icon: Icons.movie,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlayerScreen(
              mediaUrl: movie.url,
              title: movie.title,
              mediaType: 'movie',
            ),
          ),
        );
      },
      onRemove: () {
        context.read<FavoritesBloc>().add(ToggleMovieFavorite(movie));
      },
    );
  }

  Widget _buildSeriesCard(dynamic series) {
    return _buildFavoriteCard(
      title: series.name,
      subtitle: '${series.genre ?? ''} • ${series.seasons?.length ?? 0} مواسم',
      imageUrl: series.poster,
      icon: Icons.tv_series,
      onTap: () {
        // Navigate to series details
      },
      onRemove: () {
        context.read<FavoritesBloc>().add(ToggleSeriesFavorite(series));
      },
    );
  }

  Widget _buildFavoriteCard({
    required String title,
    required String subtitle,
    String? imageUrl,
    IconData? icon,
    required VoidCallback onTap,
    required VoidCallback onRemove,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.cardGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      image: imageUrl != null
                          ? DecorationImage(
                              image: NetworkImage(imageUrl),
                              fit: BoxFit.cover,
                            )
                          : null,
                      gradient: imageUrl == null ? AppTheme.primaryGradient : null,
                    ),
                    child: imageUrl == null
                        ? Center(
                            child: Icon(
                              icon ?? Icons.star,
                              size: 48,
                              color: Colors.white.withOpacity(0.8),
                            ),
                          )
                        : null,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}