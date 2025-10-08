import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

abstract class AppLocalizations {
  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();
  
  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  // App Title
  String get appTitle;
  
  // Common Actions
  String get ok;
  String get cancel;
  String get save;
  String get delete;
  String get edit;
  String get add;
  String get remove;
  String get search;
  String get filter;
  String get sort;
  String get play;
  String get pause;
  String get stop;
  String get resume;
  String get retry;
  String get loading;
  String get error;
  String get success;
  String get warning;
  String get info;
  String get confirm;
  String get back;
  String get next;
  String get previous;
  String get close;
  String get open;
  String get enable;
  String get disable;
  String get yes;
  String get no;

  // Navigation
  String get home;
  String get movies;
  String get series;
  String get liveTv;
  String get favorites;
  String get settings;
  String get parentalControls;
  String get about;
  String get help;
  String get profile;
  String get logout;

  // Home Screen
  String get welcome;
  String get continueWatching;
  String get trending;
  String get recentlyAdded;
  String get recommended;
  String get noContentAvailable;
  String get tapToRefresh;

  // Player
  String get videoPlayer;
  String get audioTracks;
  String get subtitles;
  String get quality;
  String get playbackSpeed;
  String get fullScreen;
  String get exitFullScreen;
  String get volume;
  String get brightness;
  String get seekForward;
  String get seekBackward;
  String get nextEpisode;
  String get previousEpisode;
  String get autoPlay;
  String get autoPlayNext;
  String get playbackError;
  String get connectionError;
  String get buffering;
  String get loadingVideo;
  String get videoUnAvailable;
  String get networkError;
  String get retryConnection;
  String get checkingConnection;

  // Movies
  String get allMovies;
  String get movieDetails;
  String get director;
  String get cast;
  String get genre;
  String get rating;
  String get duration;
  String get releaseDate;
  String get synopsis;
  String get watchNow;
  String get addToFavorites;
  String get removeFromFavorites;
  String get share;
  String get download;
  String get trailer;

  // Series
  String get allSeries;
  String get seriesDetails;
  String get seasons;
  String get episodes;
  String get episode;
  String get season;
  String get tvShow;
  String get watchSeries;
  String get episodeList;
  String get seasonList;

  // Live TV
  String get channels;
  String get channel;
  String get programGuide;
  String get epg;
  String get nowPlaying;
  String get upcoming;
  String get category;
  String get allChannels;
  String get favoritesChannels;
  String get recentlyWatched;
  String get noEpgAvailable;
  String get epgError;
  String get channelNotAvailable;

  // Favorites
  String get myFavorites;
  String get favoriteMovies;
  String get favoriteSeries;
  String get favoriteChannels;
  String get noFavorites;
  String get addToFavoritesMessage;
  String get removeFromFavoritesMessage;

  // Settings
  String get generalSettings;
  String get playbackSettings;
  String get videoSettings;
  String get audioSettings;
  String get subtitleSettings;
  String get networkSettings;
  String get appearance;
  String get language;
  String get theme;
  String get darkMode;
  String get lightMode;
  String get systemDefault;
  String get auto;
  String get manual;
  String get resetSettings;
  String get clearCache;
  String get clearData;
  String get aboutApp;
  String get version;
  String get buildNumber;
  String get contactUs;
  String get privacyPolicy;
  String get termsOfService;
  String get rateApp;
  String get shareApp;

  // Parental Controls
  String get parentalControlsTitle;
  String get enableParentalControls;
  String get disableParentalControls;
  String get setPinCode;
  String get changePinCode;
  String get verifyPinCode;
  String get currentPin;
  String get newPin;
  String get confirmPin;
  String get pinRequired;
  String get pinMustBe4Digits;
  String get pinMismatch;
  String get pinSetSuccessfully;
  String get pinChangedSuccessfully;
  String get pinVerified;
  String get incorrectPin;
  String get contentRestrictions;
  String get maxContentRating;
  String get contentRatingG;
  String get contentRatingPG;
  String get contentRatingPG13;
  String get contentRatingR;
  String get contentRatingNC17;
  String get timeRestrictions;
  String get startTime;
  String get endTime;
  String get blockedContent;
  String get noBlockedContent;
  String get contentBlocked;
  String get contentUnblocked;
  String accessRestricted;
  String get restrictedHours;
  String get dangerZone;
  String get resetAllSettings;
  String get resetConfirmation;
  String get resetWarning;
  String get protected;
  String get notProtected;
  String get pinProtected;
  String get parentalControlsActive;
  String get parentalControlsDisabled;

  // Errors
  String get networkErrorMessage;
  String get serverError;
  String get invalidUrl;
  String get playlistError;
  String get parsingError;
  String get fileNotFound;
  String get accessDenied;
  String get timeoutError;
  String get unknownError;
  String get tryAgainLater;
  String get checkConnection;
  String get contactSupport;

  // Activation
  String get activationRequired;
  String get enterActivationCode;
  String get activationCode;
  String get activate;
  String get invalidActivationCode;
  String get activationSuccessful;
  String get activationFailed;
  String get deviceNotActivated;
  String get deviceActivated;
  String get activationError;

  // Search
  String get searchHint;
  String get noResultsFound;
  String get searchResults;
  String get searching;
  String get clearSearch;
  String get recentSearches;
  String get popularSearches;

  // Sort and Filter
  String get sortBy;
  String get filterBy;
  String get name;
  String get date;
  String get rating;
  String get duration;
  String get popularity;
  String get alphabetical;
  String get newest;
  String get oldest;
  String get highestRated;
  String get mostPopular;
  String get clearFilters;
  String get applyFilters;
  String get allCategories;
  String get allGenres;

  // Time and Date
  String get today;
  String get yesterday;
  String get tomorrow;
  String get thisWeek;
  String get thisMonth;
  String get thisYear;
  String get minutes;
  String get hours;
  String get days;
  String get weeks;
  String get months;
  String get years;
  String get ago;
  String get fromNow;

  // File Operations
  String get import;
  String get export;
  String get upload;
  String get download;
  String get saveToDevice;
  String get shareVia;
  String get copyLink;
  String get openInBrowser;

  // Notifications
  String get notification;
  String get newContent;
  String get updateAvailable;
  String get downloadComplete;
  String get downloadFailed;
  String get playbackStarted;
  String get playbackPaused;
  String get playbackStopped;
  String get addedToFavorites;
  String get removedFromFavorites;
  String get settingsSaved;
  String get settingsReset;
  String get cacheCleared;
  String get dataCleared;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    switch (locale.languageCode) {
      case 'ar':
        return AppLocalizationsAr();
      case 'en':
      default:
        return AppLocalizationsEn();
    }
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}