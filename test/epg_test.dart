import 'package:flutter_test/flutter_test.dart';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';
import 'package:rose_player/core/epg/epg_data_provider.dart';

void main() {
  group('EPG Models', () {
    test('EpgChannel should be created correctly', () {
      final channel = EpgChannel(
        id: 'test_channel',
        name: 'Test Channel',
        logo: 'https://example.com/logo.png',
        category: 'News',
      );

      expect(channel.id, 'test_channel');
      expect(channel.name, 'Test Channel');
      expect(channel.logo, 'https://example.com/logo.png');
      expect(channel.category, 'News');
    });

    test('EpgProgram should be created correctly', () {
      final now = DateTime.now();
      final program = EpgProgram(
        id: 'test_program',
        channelId: 'test_channel',
        title: 'Test Program',
        description: 'Test Description',
        startTime: now,
        endTime: now.add(const Duration(hours: 1)),
        category: 'News',
      );

      expect(program.id, 'test_program');
      expect(program.channelId, 'test_channel');
      expect(program.title, 'Test Program');
      expect(program.description, 'Test Description');
      expect(program.category, 'News');
      expect(program.isLive, true); // Should be live since it's current time
    });

    test('EpgProgram should correctly identify live programs', () {
      final now = DateTime.now();
      
      final liveProgram = EpgProgram(
        id: 'live_program',
        channelId: 'test_channel',
        title: 'Live Program',
        description: 'Currently airing',
        startTime: now.subtract(const Duration(minutes: 30)),
        endTime: now.add(const Duration(minutes: 30)),
        category: 'News',
      );

      final futureProgram = EpgProgram(
        id: 'future_program',
        channelId: 'test_channel',
        title: 'Future Program',
        description: 'Coming up later',
        startTime: now.add(const Duration(hours: 2)),
        endTime: now.add(const Duration(hours: 3)),
        category: 'News',
      );

      expect(liveProgram.isLive, true);
      expect(futureProgram.isLive, false);
    });
  });

  group('EPG Data Provider', () {
    test('Should generate sample channels', () {
      final channels = EpgDataProvider.generateSampleChannels();
      
      expect(channels.isNotEmpty, true);
      expect(channels.length, greaterThan(0));
      
      // Check that each channel has required fields
      for (final channel in channels) {
        expect(channel.id.isNotEmpty, true);
        expect(channel.name.isNotEmpty, true);
        expect(channel.category.isNotEmpty, true);
      }
    });

    test('Should generate sample programs for a channel', () {
      final programs = EpgDataProvider.generateSamplePrograms('test_channel', 'Test Channel');
      
      expect(programs.isNotEmpty, true);
      expect(programs.length, greaterThan(0));
      
      // Check that each program has required fields
      for (final program in programs) {
        expect(program.id.isNotEmpty, true);
        expect(program.channelId, 'test_channel');
        expect(program.title.isNotEmpty, true);
        expect(program.description.isNotEmpty, true);
        expect(program.startTime.isBefore(program.endTime), true);
      }
    });

    test('Should generate different program types based on channel name', () {
      final newsPrograms = EpgDataProvider.generateSamplePrograms('news_channel', 'News Channel');
      final sportsPrograms = EpgDataProvider.generateSamplePrograms('sports_channel', 'Sports Channel');
      final moviePrograms = EpgDataProvider.generateSamplePrograms('movie_channel', 'Movie Channel');
      
      expect(newsPrograms.isNotEmpty, true);
      expect(sportsPrograms.isNotEmpty, true);
      expect(moviePrograms.isNotEmpty, true);
      
      // Check that programs have appropriate categories
      expect(newsPrograms.any((p) => p.category == 'News'), true);
      expect(sportsPrograms.any((p) => p.category == 'Sports'), true);
      expect(moviePrograms.any((p) => p.category == 'Movies'), true);
    });
  });
}