import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/epg/epg_manager.dart';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';
import 'package:rose_player/core/logging/logger.dart';

part 'epg_state.dart';

class EpgCubit extends Cubit<EpgState> {
  final EpgManager _epgManager;
  final Logger _logger;
  
  StreamSubscription? _epgDataSubscription;
  StreamSubscription? _currentProgramsSubscription;

  EpgCubit({
    EpgManager? epgManager,
    Logger? logger,
  }) : _epgManager = epgManager ?? EpgManager(),
       _logger = logger ?? Logger(),
       super(EpgState.initial()) {
    _initialize();
  }

  void _initialize() {
    _logger.log('Initializing EPG Cubit');
    
    // Listen to EPG data changes
    _epgDataSubscription = _epgManager.epgDataStream.listen(
      (epgData) {
        if (!isClosed) {
          _updateEpgData(epgData);
        }
      },
      onError: (error) {
        _logger.error('Error in EPG data stream', error: error);
        if (!isClosed) {
          emit(state.copyWith(
            isLoading: false,
            hasError: true,
            errorMessage: error.toString(),
          ));
        }
      },
    );

    // Listen to current programs changes
    _currentProgramsSubscription = _epgManager.currentProgramsStream.listen(
      (currentPrograms) {
        if (!isClosed) {
          emit(state.copyWith(
            currentPrograms: currentPrograms,
          ));
        }
      },
      onError: (error) {
        _logger.error('Error in current programs stream', error: error);
      },
    );

    // Load initial data
    loadEpgData();
  }

  void _updateEpgData(Map<String, List<EpgProgram>> epgData) {
    final channels = epgData.entries.map((entry) {
      final channelId = entry.key;
      final programs = entry.value;
      
      // Create channel from first program (in real app, you'd have channel data)
      return EpgChannel(
        id: channelId,
        name: _generateChannelName(channelId),
        logo: _generateChannelLogo(channelId),
        category: _generateChannelCategory(channelId),
      );
    }).toList();

    emit(state.copyWith(
      channels: channels,
      epgData: epgData,
      isLoading: false,
      hasError: false,
      errorMessage: null,
    ));
  }

  Future<void> loadEpgData() async {
    if (state.isLoading) return;

    emit(state.copyWith(
      isLoading: true,
      hasError: false,
      errorMessage: null,
    ));

    try {
      // In a real app, you would load EPG data from URLs or files
      // For now, we'll use the existing EPG manager data
      await _epgManager.refreshEpgData();
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG data', error: e, stackTrace: stackTrace);
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          hasError: true,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> loadEpgFromUrl(String url) async {
    if (state.isLoading) return;

    emit(state.copyWith(
      isLoading: true,
      hasError: false,
      errorMessage: null,
    ));

    try {
      await _epgManager.loadEpgFromUrl(url);
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from URL', error: e, stackTrace: stackTrace);
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          hasError: true,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> loadEpgFromFile(String filePath) async {
    if (state.isLoading) return;

    emit(state.copyWith(
      isLoading: true,
      hasError: false,
      errorMessage: null,
    ));

    try {
      await _epgManager.loadEpgFromFile(filePath);
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from file', error: e, stackTrace: stackTrace);
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          hasError: true,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> refreshEpgData() async {
    await loadEpgData();
  }

  List<EpgProgram> getChannelPrograms(String channelId) {
    return state.epgData[channelId] ?? [];
  }

  List<EpgProgram> searchPrograms(String query) {
    if (query.trim().isEmpty) return [];
    return _epgManager.searchPrograms(query);
  }

  // Helper methods for generating mock channel data
  String _generateChannelName(String channelId) {
    // This is a temporary implementation for demo purposes
    // In a real app, you'd have proper channel data
    return 'Channel $channelId';
  }

  String? _generateChannelLogo(String channelId) {
    // Generate placeholder logos for demo
    return 'https://via.placeholder.com/120x90/FF6B6B/FFFFFF?text=${Uri.encodeComponent(channelId)}';
  }

  String? _generateChannelCategory(String channelId) {
    // Generate categories based on channel ID for demo
    final categories = ['News', 'Sports', 'Entertainment', 'Movies', 'Kids'];
    return categories[channelId.hashCode % categories.length];
  }

  @override
  Future<void> close() {
    _epgDataSubscription?.cancel();
    _currentProgramsSubscription?.cancel();
    return super.close();
  }
}