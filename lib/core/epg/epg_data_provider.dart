import 'dart:math';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';

/// Provides sample EPG data for demonstration purposes
class EpgDataProvider {
  static final Random _random = Random();
  
  /// Generate sample channels
  static List<EpgChannel> generateSampleChannels() {
    return [
      EpgChannel(
        id: 'channel_1',
        name: 'News 24',
        logo: 'https://via.placeholder.com/120x90/FF6B6B/FFFFFF?text=News24',
        category: 'News',
      ),
      EpgChannel(
        id: 'channel_2',
        name: 'Sports Plus',
        logo: 'https://via.placeholder.com/120x90/4CAF50/FFFFFF?text=Sports+',
        category: 'Sports',
      ),
      EpgChannel(
        id: 'channel_3',
        name: 'Movie Central',
        logo: 'https://via.placeholder.com/120x90/2196F3/FFFFFF?text=Movies',
        category: 'Movies',
      ),
      EpgChannel(
        id: 'channel_4',
        name: 'Kids World',
        logo: 'https://via.placeholder.com/120x90/FF9800/FFFFFF?text=Kids',
        category: 'Kids',
      ),
      EpgChannel(
        id: 'channel_5',
        name: 'Music TV',
        logo: 'https://via.placeholder.com/120x90/9C27B0/FFFFFF?text=Music',
        category: 'Music',
      ),
      EpgChannel(
        id: 'channel_6',
        name: 'Documentary',
        logo: 'https://via.placeholder.com/120x90/795548/FFFFFF?text=Docs',
        category: 'Documentary',
      ),
      EpgChannel(
        id: 'channel_7',
        name: 'Cooking Channel',
        logo: 'https://via.placeholder.com/120x90/F44336/FFFFFF?text=Cooking',
        category: 'Lifestyle',
      ),
      EpgChannel(
        id: 'channel_8',
        name: 'Travel HD',
        logo: 'https://via.placeholder.com/120x90/00BCD4/FFFFFF?text=Travel',
        category: 'Travel',
      ),
    ];
  }

  /// Generate sample programs for a channel
  static List<EpgProgram> generateSamplePrograms(String channelId, String channelName) {
    final programs = <EpgProgram>[];
    final now = DateTime.now();
    
    // Generate programs for the current day and next day
    for (int dayOffset = -1; dayOffset <= 2; dayOffset++) {
      final dayStart = DateTime(now.year, now.month, now.day + dayOffset);
      
      // Generate programs starting from 6 AM
      DateTime currentTime = dayStart.add(const Duration(hours: 6));
      
      while (currentTime.hour < 24) {
        final program = _generateProgram(channelId, channelName, currentTime);
        programs.add(program);
        currentTime = program.endTime;
      }
    }
    
    return programs;
  }

  /// Generate a single program
  static EpgProgram _generateProgram(String channelId, String channelName, DateTime startTime) {
    final duration = _getRandomDuration();
    final endTime = startTime.add(duration);
    
    final programData = _getProgramData(channelName, startTime);
    
    return EpgProgram(
      id: 'prog_${channelId}_${startTime.millisecondsSinceEpoch}',
      channelId: channelId,
      title: programData['title']!,
      description: programData['description']!,
      startTime: startTime,
      endTime: endTime,
      category: programData['category']!,
      rating: programData['rating'],
      language: programData['language'],
      country: programData['country'],
      year: programData['year'],
      director: programData['director'],
      actors: programData['actors'],
      icon: programData['icon'],
    );
  }

  /// Get random program duration
  static Duration _getRandomDuration() {
    // Most programs are 30-60 minutes, some are 90-120 minutes
    final minutes = _random.nextInt(100) < 80 
        ? 30 + _random.nextInt(31) // 30-60 minutes (80% chance)
        : 90 + _random.nextInt(31); // 90-120 minutes (20% chance)
    
    return Duration(minutes: minutes);
  }

  /// Get program data based on channel type and time
  static Map<String, dynamic> _getProgramData(String channelName, DateTime startTime) {
    final hour = startTime.hour;
    
    if (channelName.toLowerCase().contains('news')) {
      return _getNewsProgramData(hour);
    } else if (channelName.toLowerCase().contains('sports')) {
      return _getSportsProgramData(hour);
    } else if (channelName.toLowerCase().contains('movie')) {
      return _getMovieProgramData(hour);
    } else if (channelName.toLowerCase().contains('kids')) {
      return _getKidsProgramData(hour);
    } else if (channelName.toLowerCase().contains('music')) {
      return _getMusicProgramData(hour);
    } else if (channelName.toLowerCase().contains('documentary')) {
      return _getDocumentaryProgramData(hour);
    } else if (channelName.toLowerCase().contains('cooking')) {
      return _getCookingProgramData(hour);
    } else if (channelName.toLowerCase().contains('travel')) {
      return _getTravelProgramData(hour);
    }
    
    return _getGenericProgramData(hour);
  }

  static Map<String, dynamic> _getNewsProgramData(int hour) {
    final newsPrograms = [
      {'title': 'Morning News', 'description': 'Start your day with the latest news and weather updates'},
      {'title': 'Breaking News', 'description': 'Live coverage of breaking news events'},
      {'title': 'Evening Report', 'description': 'Comprehensive evening news roundup'},
      {'title': 'Night News', 'description': 'Late night news and analysis'},
    ];
    
    final program = newsPrograms[hour % newsPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'News',
      'rating': 'PG',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/FF6B6B/FFFFFF?text=News',
    };
  }

  static Map<String, dynamic> _getSportsProgramData(int hour) {
    final sportsPrograms = [
      {'title': 'Live Football', 'description': 'Premier League match coverage'},
      {'title': 'Basketball Tonight', 'description': 'NBA game highlights and analysis'},
      {'title': 'Tennis Championship', 'description': 'Grand Slam tournament action'},
      {'title': 'Sports Highlights', 'description': 'Best moments from today\'s games'},
    ];
    
    final program = sportsPrograms[hour % sportsPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Sports',
      'rating': 'PG',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/4CAF50/FFFFFF?text=Sports',
    };
  }

  static Map<String, dynamic> _getMovieProgramData(int hour) {
    final moviePrograms = [
      {'title': 'Action Blockbuster', 'description': 'High-octane action thriller'},
      {'title': 'Romantic Comedy', 'description': 'Heartwarming romantic story'},
      {'title': 'Sci-Fi Adventure', 'description': 'Futuristic space adventure'},
      {'title': 'Horror Night', 'description': 'Spine-chilling horror film'},
    ];
    
    final program = moviePrograms[hour % moviePrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Movies',
      'rating': 'PG-13',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year - _random.nextInt(5),
      'director': 'Famous Director',
      'actors': 'Lead Actor, Supporting Actor',
      'icon': 'https://via.placeholder.com/160x90/2196F3/FFFFFF?text=Movie',
    };
  }

  static Map<String, dynamic> _getKidsProgramData(int hour) {
    final kidsPrograms = [
      {'title': 'Cartoon Adventures', 'description': 'Animated fun for kids'},
      {'title': 'Educational Show', 'description': 'Learning made fun'},
      {'title': 'Kids Game Show', 'description': 'Interactive games for children'},
      {'title': 'Bedtime Stories', 'description': 'Calming stories before bed'},
    ];
    
    final program = kidsPrograms[hour % kidsPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Kids',
      'rating': 'G',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/FF9800/FFFFFF?text=Kids',
    };
  }

  static Map<String, dynamic> _getMusicProgramData(int hour) {
    final musicPrograms = [
      {'title': 'Music Videos', 'description': 'Latest music video hits'},
      {'title': 'Live Concert', 'description': 'Concert performance footage'},
      {'title': 'Music Documentary', 'description': 'Behind the music stories'},
      {'title': 'Chart Show', 'description': 'Top music countdown'},
    ];
    
    final program = musicPrograms[hour % musicPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Music',
      'rating': 'PG',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/9C27B0/FFFFFF?text=Music',
    };
  }

  static Map<String, dynamic> _getDocumentaryProgramData(int hour) {
    final docPrograms = [
      {'title': 'Nature Documentary', 'description': 'Wildlife and nature exploration'},
      {'title': 'History Special', 'description': 'Historical events and figures'},
      {'title': 'Science Show', 'description': 'Scientific discoveries and innovations'},
      {'title': 'Travel Documentary', 'description': 'Journeys around the world'},
    ];
    
    final program = docPrograms[hour % docPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Documentary',
      'rating': 'PG',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': 'Documentary Director',
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/795548/FFFFFF?text=Docs',
    };
  }

  static Map<String, dynamic> _getCookingProgramData(int hour) {
    final cookingPrograms = [
      {'title': 'Cooking Competition', 'description': 'Culinary challenge show'},
      {'title': 'Recipe Show', 'description': 'Learn new recipes and techniques'},
      {'title': 'Restaurant Tour', 'description': 'Exploring famous restaurants'},
      {'title': 'Baking Special', 'description': 'Delicious baking and desserts'},
    ];
    
    final program = cookingPrograms[hour % cookingPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Lifestyle',
      'rating': 'G',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': 'Celebrity Chef',
      'icon': 'https://via.placeholder.com/160x90/F44336/FFFFFF?text=Cooking',
    };
  }

  static Map<String, dynamic> _getTravelProgramData(int hour) {
    final travelPrograms = [
      {'title': 'Travel Show', 'description': 'Exploring destinations worldwide'},
      {'title': 'Adventure Travel', 'description': 'Extreme travel experiences'},
      {'title': 'Cultural Journey', 'description': 'Discovering different cultures'},
      {'title': 'Travel Tips', 'description': 'Practical travel advice and guides'},
    ];
    
    final program = travelPrograms[hour % travelPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Travel',
      'rating': 'G',
      'language': 'English',
      'country': 'Various',
      'year': DateTime.now().year,
      'director': null,
      'actors': 'Travel Host',
      'icon': 'https://via.placeholder.com/160x90/00BCD4/FFFFFF?text=Travel',
    };
  }

  static Map<String, dynamic> _getGenericProgramData(int hour) {
    final genericPrograms = [
      {'title': 'Entertainment Show', 'description': 'General entertainment programming'},
      {'title': 'Talk Show', 'description': 'Celebrity interviews and discussions'},
      {'title': 'Game Show', 'description': 'Interactive game show fun'},
      {'title': 'Reality TV', 'description': 'Real life drama and entertainment'},
    ];
    
    final program = genericPrograms[hour % genericPrograms.length];
    
    return {
      'title': program['title']!,
      'description': program['description']!,
      'category': 'Entertainment',
      'rating': 'PG',
      'language': 'English',
      'country': 'USA',
      'year': DateTime.now().year,
      'director': null,
      'actors': null,
      'icon': 'https://via.placeholder.com/160x90/607D8B/FFFFFF?text=TV',
    };
  }
}