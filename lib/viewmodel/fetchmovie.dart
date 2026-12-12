import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../model/movie.dart';
import 'user_auth_store.dart';

class RecentMoviesResult {
  final List<Movie> movies;
  final String periodLabel;
  final String description;

  const RecentMoviesResult({
    required this.movies,
    required this.periodLabel,
    required this.description,
  });
}

class CacheEntry<T> {
  final T data;
  final DateTime timestamp;
  CacheEntry(this.data) : timestamp = DateTime.now();
  bool get isExpired => DateTime.now().difference(timestamp) > const Duration(minutes: 10);
}

class FetchMovie {
  static const String catalogUrl = 'https://cinemeta-catalogs.strem.io/top/catalog/movie/top.json';
  static const String apiBaseUrl = 'https://v3-cinemeta.strem.io';
  static const String backupApiBaseUrl = 'https://cinemeta-catalogs.strem.io';
  static const String detailBaseUrl = '$apiBaseUrl/meta/movie/';
  static const Duration timeout = Duration(seconds: 15);
  static const int minimumRecentMovies = 3;
  static const int maxCatalogPages = 5;
  static const int catalogPageSize = 100;

  static final Map<String, CacheEntry<dynamic>> _cache = {};

  static String get _favoriteKey {
    final email = UserAuthStore.instance.currentUser?.email;
    if (email != null && email.trim().isNotEmpty) {
      final sanitized = email.trim().toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      return 'movieverse_favorite_ids_$sanitized';
    }
    return 'movieverse_favorite_ids_guest';
  }

  static Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final cacheKey = uri.toString();
    if (_cache.containsKey(cacheKey)) {
      final entry = _cache[cacheKey]!;
      if (!entry.isExpired) {
        return entry.data as Map<String, dynamic>;
      }
      _cache.remove(cacheKey);
    }

    http.Response response;
    try {
      response = await http.get(
        uri,
        headers: const {
          'Accept': 'application/json',
          'User-Agent': 'MovieverseApp/1.0',
        },
      ).timeout(timeout);
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on TimeoutException {
      throw Exception('Request timed out. Please try again later.');
    } catch (e) {
      if (uri.toString().contains(apiBaseUrl)) {
        final backupUri = Uri.parse(uri.toString().replaceFirst(apiBaseUrl, backupApiBaseUrl));
        try {
          response = await http.get(
            backupUri,
            headers: const {'Accept': 'application/json'},
          ).timeout(timeout);
        } catch (_) {
          throw Exception('Failed to connect to API server: $e');
        }
      } else {
        throw Exception('Network error: $e');
      }
    }

    if (response.statusCode != 200) {
      throw Exception('Request failed with HTTP ${response.statusCode}');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Invalid JSON response format from server.');
    }

    if (decoded is! Map) {
      throw Exception('API response structure mismatch.');
    }

    final resultMap = Map<String, dynamic>.from(decoded);
    _cache[cacheKey] = CacheEntry(resultMap);
    return resultMap;
  }

  static List<Map<String, dynamic>> _getMetas(Map<String, dynamic> json) {
    final dynamic metas = json['metas'] ?? json['catalog'];
    if (metas is! List) {
      return [];
    }
    return metas
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static List<Movie> _parseMovies(Map<String, dynamic> json) {
    return _getMetas(json)
        .map(Movie.fromCatalogJson)
        .where((movie) => movie.id.isNotEmpty)
        .toList();
  }

  static Future<List<Movie>> fetchMovies() async {
    try {
      final json = await _getJson(Uri.parse(catalogUrl));
      return _parseMovies(json);
    } catch (_) {
      return fetchMoviesByPage(1);
    }
  }

  static Future<List<Movie>> fetchMoviesByPage(int page) async {
    final skip = (page - 1) * catalogPageSize;
    final url = skip == 0
        ? catalogUrl
        : '$apiBaseUrl/catalog/movie/top/skip=$skip.json';
    final json = await _getJson(Uri.parse(url));
    return _parseMovies(json);
  }

  static Future<List<Movie>> searchMovies(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final encodedQuery = Uri.encodeComponent(cleanQuery);
    final searchUrl = '$apiBaseUrl/catalog/movie/top/search=$encodedQuery.json';
    try {
      final json = await _getJson(Uri.parse(searchUrl));
      final results = _parseMovies(json);
      if (results.isNotEmpty) return results;
    } catch (_) {}

    final catalog = await fetchMovies();
    final lowerQuery = cleanQuery.toLowerCase();
    return catalog.where((movie) {
      return movie.title.toLowerCase().contains(lowerQuery) ||
          movie.genres.any((g) => g.toLowerCase().contains(lowerQuery)) ||
          (movie.country?.toLowerCase().contains(lowerQuery) ?? false) ||
          movie.year.contains(lowerQuery);
    }).toList();
  }

  static Future<List<Movie>> _fetchMoviesByYear(int year) async {
    final url = '$apiBaseUrl/catalog/movie/top/genre=$year.json';
    try {
      final json = await _getJson(Uri.parse(url));
      return _parseMovies(json);
    } catch (_) {
      return [];
    }
  }

  static DateTime? _releaseDate(Movie movie) {
    final rawDate = movie.released?.trim();
    if (rawDate != null && rawDate.isNotEmpty) {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) return parsed;
    }
    final rawYear = int.tryParse(movie.year.trim());
    if (rawYear != null && rawYear > 1800) {
      return DateTime(rawYear, 1, 1);
    }
    return null;
  }

  static List<Movie> _sortByNewest(List<Movie> movies) {
    final result = List<Movie>.from(movies);
    result.sort((a, b) {
      final dateA = _releaseDate(a);
      final dateB = _releaseDate(b);
      if (dateA != null && dateB != null) {
        return dateB.compareTo(dateA);
      }
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      final yearA = int.tryParse(a.year) ?? 0;
      final yearB = int.tryParse(b.year) ?? 0;
      return yearB.compareTo(yearA);
    });
    return result;
  }

  static List<Movie> _filterByPeriod(List<Movie> movies, DateTime start, DateTime end) {
    return _sortByNewest(
      movies.where((movie) {
        final released = _releaseDate(movie);
        if (released == null) {
          return false;
        }
        return !released.isBefore(start) && !released.isAfter(end);
      }).toList(),
    );
  }

  static RecentMoviesResult _selectRecentMovies(List<Movie> movies, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final end = today.add(const Duration(days: 1)).subtract(const Duration(microseconds: 1));
    final weekStart = today.subtract(const Duration(days: 6));
    final thisWeek = _filterByPeriod(movies, weekStart, end);

    if (thisWeek.length >= minimumRecentMovies) {
      return RecentMoviesResult(
        movies: thisWeek.take(12).toList(),
        periodLabel: 'THIS WEEK',
        description: 'Released in the last 7 days',
      );
    }
    final monthStart = today.subtract(const Duration(days: 29));
    final thisMonth = _filterByPeriod(movies, monthStart, end);
    if (thisMonth.length >= minimumRecentMovies) {
      return RecentMoviesResult(
        movies: thisMonth.take(12).toList(),
        periodLabel: 'LAST 30 DAYS',
        description: 'Recently released movies',
      );
    }
    final thisYear = _sortByNewest(
      movies.where((movie) {
        final released = _releaseDate(movie);
        if (released != null) {
          return released.year == now.year;
        }
        return movie.year == now.year.toString();
      }).toList(),
    );
    if (thisYear.isNotEmpty) {
      return RecentMoviesResult(
        movies: thisYear.take(12).toList(),
        periodLabel: '${now.year} RELEASES',
        description: 'Movies released in ${now.year}',
      );
    }
    final fallbackList = _sortByNewest(movies).take(12).toList();
    return RecentMoviesResult(
      movies: fallbackList,
      periodLabel: 'LATEST RELEASES',
      description: 'Selected recent movie releases',
    );
  }

  static Future<RecentMoviesResult> fetchRecentMovies() async {
    final now = DateTime.now();
    final years = <int>[
      now.year,
      if (now.month == 1) now.year - 1,
    ];
    final List<Movie> allMovies = [];
    final Set<String> seenIds = {};
    for (final year in years) {
      try {
        final yearMovies = await _fetchMoviesByYear(year);
        for (final movie in yearMovies) {
          if (seenIds.add(movie.id)) {
            allMovies.add(movie);
          }
        }
      } catch (_) {}
    }
    if (allMovies.isEmpty) {
      final popularMovies = await fetchMovies();
      for (final movie in popularMovies) {
        if (seenIds.add(movie.id)) {
          allMovies.add(movie);
        }
      }
    }
    return _selectRecentMovies(allMovies, now);
  }

  static Future<List<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_favoriteKey) ?? <String>[];
  }

  static Future<bool> isFavorite(String id) async {
    final ids = await getFavoriteIds();
    return ids.contains(id);
  }

  static Future<bool> toggleFavorite(String id) async {
    final cleanedId = id.trim();
    if (cleanedId.isEmpty) {
      throw Exception('Invalid movie ID.');
    }
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_favoriteKey) ?? <String>[];
    if (ids.contains(cleanedId)) {
      ids.remove(cleanedId);
    } else {
      ids.add(cleanedId);
    }
    final uniqueIds = ids.toSet().toList();
    await prefs.setStringList(_favoriteKey, uniqueIds);
    return uniqueIds.contains(cleanedId);
  }
}
