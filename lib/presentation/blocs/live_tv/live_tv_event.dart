part of 'live_tv_bloc.dart';

abstract class LiveTvEvent extends Equatable {
  const LiveTvEvent();

  @override
  List<Object> get props => [];
}

class LoadChannels extends LiveTvEvent {
  const LoadChannels();
}

class SearchChannels extends LiveTvEvent {
  final String query;
  
  const SearchChannels(this.query);
  
  @override
  List<Object> get props => [query];
}

class RefreshChannels extends LiveTvEvent {
  const RefreshChannels();
}

class FilterChannelsByCategory extends LiveTvEvent {
  final String category;
  
  const FilterChannelsByCategory(this.category);
  
  @override
  List<Object> get props => [category];
}

class LoadChannelEPG extends LiveTvEvent {
  final String channelId;
  
  const LoadChannelEPG(this.channelId);
  
  @override
  List<Object> get props => [channelId];
}

class ToggleChannelFavorite extends LiveTvEvent {
  final String channelId;
  final bool isFavorite;
  
  const ToggleChannelFavorite({
    required this.channelId,
    required this.isFavorite,
  });
  
  @override
  List<Object> get props => [channelId, isFavorite];
}