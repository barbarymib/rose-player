import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/playlist/playlist_bloc.dart';
import 'package:rose_player/presentation/widgets/playlist/playlist_list_widget.dart';
import 'package:rose_player/presentation/widgets/playlist/playlist_add_dialog.dart';
import 'package:rose_player/presentation/widgets/common/loading_widget.dart';
import 'package:rose_player/presentation/widgets/common/error_widget.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PlaylistBloc>().add(const PlaylistsLoaded());
  }

  void _showAddPlaylistDialog() {
    showDialog(
      context: context,
      builder: (context) => PlaylistAddDialog(
        onAdd: (name, url) {
          context.read<PlaylistBloc>().add(PlaylistAdded(name, url));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddPlaylistDialog,
            tooltip: 'Add Playlist',
          ),
        ],
      ),
      body: BlocBuilder<PlaylistBloc, PlaylistState>(
        builder: (context, state) {
          if (state is PlaylistLoading) {
            return const LoadingWidget();
          } else if (state is PlaylistError) {
            return ErrorWidgetCustom(
              message: state.message,
              onRetry: () {
                context.read<PlaylistBloc>().add(const PlaylistsLoaded());
              },
            );
          } else if (state is PlaylistsLoadedState) {
            return PlaylistListWidget(
              playlists: state.playlists,
              onPlaylistTap: (playlist) {
                Navigator.pushNamed(
                  context,
                  '/playlist_items',
                  arguments: playlist,
                );
              },
              onPlaylistEdit: (playlist) {
                // Show edit dialog
                _showEditPlaylistDialog(playlist);
              },
              onPlaylistDelete: (playlistId) {
                context.read<PlaylistBloc>().add(PlaylistDeleted(playlistId));
              },
            );
          } else {
            return const Center(
              child: Text('No playlists available'),
            );
          }
        },
      ),
    );
  }

  void _showEditPlaylistDialog(dynamic playlist) {
    final nameController = TextEditingController(text: playlist.name ?? '');
    final urlController = TextEditingController(text: playlist.url ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Playlist Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'Playlist URL',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<PlaylistBloc>().add(
                PlaylistUpdated(
                  playlist.id,
                  nameController.text,
                  urlController.text,
                ),
              );
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}