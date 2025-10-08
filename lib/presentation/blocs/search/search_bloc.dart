import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/core/search/search_manager.dart';

part 'search_event.dart';
part 'search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchManager searchManager;
  Timer? _debounceTimer;

  SearchBloc({
    required this.searchManager,
  }) : super(SearchInitial()) {
    on<SearchQueryChanged>(_onSearchQueryChanged);
    on<SearchSubmitted>(_onSearchSubmitted);
    on<SearchCleared>(_onSearchCleared);
    on<SearchHistoryLoaded>(_onSearchHistoryLoaded);
    on<SearchHistoryItemRemoved>(_onSearchHistoryItemRemoved);
    on<SearchHistoryCleared>(_onSearchHistoryCleared);
  }

  Future<void> _onSearchQueryChanged(
    SearchQueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    _debounceTimer?.cancel();
    
    if (event.query.trim().isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final results = await searchManager.search(event.query);
        emit(SearchLoaded(results));
      } catch (e) {
        emit(SearchError(e.toString()));
      }
    });
  }

  Future<void> _onSearchSubmitted(
    SearchSubmitted event,
    Emitter<SearchState> emit,
  ) async {
    _debounceTimer?.cancel();
    
    if (event.query.trim().isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    try {
      await searchManager.addToSearchHistory(event.query);
      final results = await searchManager.search(event.query);
      emit(SearchLoaded(results));
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }

  void _onSearchCleared(
    SearchCleared event,
    Emitter<SearchState> emit,
  ) {
    _debounceTimer?.cancel();
    emit(SearchInitial());
  }

  Future<void> _onSearchHistoryLoaded(
    SearchHistoryLoaded event,
    Emitter<SearchState> emit,
  ) async {
    try {
      final history = await searchManager.getSearchHistory();
      emit(SearchHistoryLoadedState(history));
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }

  Future<void> _onSearchHistoryItemRemoved(
    SearchHistoryItemRemoved event,
    Emitter<SearchState> emit,
  ) async {
    try {
      await searchManager.removeFromSearchHistory(event.query);
      final history = await searchManager.getSearchHistory();
      emit(SearchHistoryLoadedState(history));
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }

  Future<void> _onSearchHistoryCleared(
    SearchHistoryCleared event,
    Emitter<SearchState> emit,
  ) async {
    try {
      await searchManager.clearSearchHistory();
      emit(SearchHistoryLoadedState([]));
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}