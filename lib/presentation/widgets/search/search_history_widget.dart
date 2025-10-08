import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/search/search_bloc.dart';

class SearchHistoryWidget extends StatelessWidget {
  final List<String> history;
  final Function(String)? onHistoryItemTap;
  final VoidCallback? onClearHistory;

  const SearchHistoryWidget({
    super.key,
    required this.history,
    this.onHistoryItemTap,
    this.onClearHistory,
  });

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No search history',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Your recent searches will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Searches',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (onClearHistory != null)
                TextButton.icon(
                  onPressed: onClearHistory,
                  icon: const Icon(Icons.clear_all, size: 18),
                  label: const Text('Clear All'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            itemCount: history.length,
            itemBuilder: (context, index) {
              final query = history[index];
              return _buildHistoryItem(context, query);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(BuildContext context, String query) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      elevation: 1,
      child: ListTile(
        leading: const Icon(Icons.history),
        title: Text(
          query,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.north_west, size: 18),
              onPressed: onHistoryItemTap != null
                  ? () => onHistoryItemTap!(query)
                  : null,
              tooltip: 'Search again',
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                context.read<SearchBloc>().add(SearchHistoryItemRemoved(query));
              },
              tooltip: 'Remove from history',
            ),
          ],
        ),
        onTap: onHistoryItemTap != null ? () => onHistoryItemTap!(query) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12.0),
      ),
    );
  }
}