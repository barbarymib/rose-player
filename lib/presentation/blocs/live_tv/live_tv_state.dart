part of 'live_tv_bloc.dart';

abstract class LiveTvState extends Equatable {
  const LiveTvState();

  @override
  List<Object> get props => [];
}

class LiveTvInitial extends LiveTvState {}

class LiveTvLoading extends LiveTvState {}

class LiveTvLoaded extends LiveTvState {
  final List<Channel> channels;
  
  const LiveTvLoaded(this.channels);
  
  @override
  List<Object> get props => [channels];
}

class LiveTvError extends LiveTvState {
  final String message;
  
  const LiveTvError(this.message);
  
  @override
  List<Object> get props => [message];
}