import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/search/search_bloc.dart';
import 'package:rose_player/presentation/widgets/search/search_bar_widget.dart';
import 'package:rose_player/presentation/widgets/search/search_results_widget.dart';
import 'package:rose_player/presentation/widgets/search/search_history_widget.dart';
import 'package:rose_player/presentation/widgets/common/loading_widget.dart';
import 'package:rose_player/presentation/widgets/common/error_widget.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<SearchBloc>().add(const SearchHistoryLoaded());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SearchBarWidget(
              controller: _searchController,
              onSearch: (query) {
                context.read<SearchBloc>().add(SearchSubmitted(query));
              },
              onChanged: (query) {
                context.read<SearchBloc>().add(SearchQueryChanged(query));
              },
            ),
            Expanded(
              child: BlocBuilder<SearchBloc, SearchState>(
                builder: (context, state) {
                  if (state is SearchLoading) {
                    return const LoadingWidget();
                  } else if (state is SearchError) {
                    return ErrorWidgetCustom(
                      message: state.message,
                      onRetry: () {
                        context.read<SearchBloc>().add(const SearchHistoryLoaded());
                      },
                    );
                  } else if (state is SearchLoaded) {
                    return SearchResultsWidget(
                      results: state.results,
                      onItemTap: (item) {
                        // Handle item tap
                        Navigator.pushNamed(
                          context,
                          '/player',
                          arguments: item,
                        );
                      },
                    );
                  } else if (state is SearchHistoryLoadedState) {
                    return SearchHistoryWidget(
                      history: state.history,
                      onHistoryItemTap: (query) {
                        _searchController.text = query;
                        context.read<SearchBloc>().add(SearchSubmitted(query));
                      },
                      onClearHistory: () {
                        context.read<SearchBloc>().add(const SearchHistoryCleared());
                      },
                    );
                  } else {
                    return const SearchHistoryWidget(
                      history: [],
                      onHistoryItemTap: null,
                      onClearHistory: null,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}