import 'package:flutter/material.dart';

class SearchResultsWidget extends StatelessWidget {
  final List<dynamic> results;
  final Function(dynamic) onItemTap;

  const SearchResultsWidget({
    super.key,
    required this.results,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No results found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Try searching with different keywords',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        return _buildSearchResultItem(context, item);
      },
    );
  }

  Widget _buildSearchResultItem(BuildContext context, dynamic item) {
    String title = '';
    String? subtitle;
    String? imageUrl;
    IconData icon = Icons.videocam;

    // Determine item type and extract relevant data
    if (item is Map<String, dynamic>) {
      title = item['title'] ?? item['name'] ?? 'Unknown';
      subtitle = item['description'] ?? item['category'];
      imageUrl = item['thumbnail'] ?? item['image'];
      
      // Determine type based on available fields
      if (item.containsKey('stream_url') || item.containsKey('streamUrl')) {
        icon = item['category']?.toString().toLowerCase().contains('movie') == true
            ? Icons.movie
            : item['category']?.toString().toLowerCase().contains('series') == true
                ? Icons.tv
                : Icons.live_tv;
      }
    } else {
      title = item.toString();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        leading: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
            color: Theme.of(context).colorScheme.primaryContainer,
          ),
          child: imageUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      icon,
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                )
              : Icon(
                  icon,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).hintColor,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Theme.of(context).hintColor,
        ),
        onTap: () => onItemTap(item),
        contentPadding: const EdgeInsets.all(12.0),
      ),
    );
  }
}