import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'user_auth_store.dart';

class MovieReview {
  final String id;
  final String movieId;
  final String movieTitle;
  final String username;
  final String userEmail;
  final double rating;
  final String comment;
  final DateTime date;

  const MovieReview({
    required this.id,
    required this.movieId,
    required this.movieTitle,
    required this.username,
    required this.userEmail,
    required this.rating,
    required this.comment,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'movieId': movieId,
        'movieTitle': movieTitle,
        'username': username,
        'userEmail': userEmail,
        'rating': rating,
        'comment': comment,
        'date': date.toIso8601String(),
      };

  factory MovieReview.fromJson(Map<String, dynamic> json) => MovieReview(
        id: json['id'] as String? ?? '',
        movieId: json['movieId'] as String? ?? '',
        movieTitle: json['movieTitle'] as String? ?? 'Untitled Movie',
        username: json['username'] as String? ?? 'Anonymous',
        userEmail: json['userEmail'] as String? ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
        comment: json['comment'] as String? ?? '',
        date: json['date'] != null ? DateTime.parse(json['date'] as String) : DateTime.now(),
      );
}

class MovieReviewStore extends ChangeNotifier {
  MovieReviewStore._();
  static final MovieReviewStore instance = MovieReviewStore._();
  static const String _key = 'movieverse_movie_reviews_v1';

  final Map<String, List<MovieReview>> _reviewsMap = {};
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_key);
    _reviewsMap.clear();
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
        decoded.forEach((movieId, list) {
          if (list is List) {
            _reviewsMap[movieId] = list
                .whereType<Map>()
                .map((m) => MovieReview.fromJson(Map<String, dynamic>.from(m)))
                .toList();
          }
        });
      } catch (_) {}
    }
    _initialized = true;
    notifyListeners();
  }

  List<MovieReview> getReviews(String movieId) {
    return _reviewsMap[movieId] ?? [];
  }

  List<MovieReview> getUserReviews(String email) {
    if (email.trim().isEmpty) return [];
    final lowerEmail = email.trim().toLowerCase();
    final results = <MovieReview>[];
    _reviewsMap.forEach((_, list) {
      for (final r in list) {
        if (r.userEmail.toLowerCase() == lowerEmail) {
          results.add(r);
        }
      }
    });
    results.sort((a, b) => b.date.compareTo(a.date));
    return results;
  }

  double? getAverageRating(String movieId) {
    final list = getReviews(movieId);
    if (list.isEmpty) return null;
    final total = list.fold<double>(0.0, (sum, item) => sum + item.rating);
    return total / list.length;
  }

  Future<void> addReview({
    required String movieId,
    required String movieTitle,
    required double rating,
    required String comment,
  }) async {
    final user = UserAuthStore.instance.currentUser;
    final username = user?.username ?? 'Movieverse User';
    final email = user?.email ?? 'guest@movieverse.com';

    final review = MovieReview(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      movieId: movieId,
      movieTitle: movieTitle.trim().isNotEmpty ? movieTitle.trim() : 'Movie',
      username: username,
      userEmail: email,
      rating: rating,
      comment: comment.trim(),
      date: DateTime.now(),
    );

    _reviewsMap.putIfAbsent(movieId, () => []);
    _reviewsMap[movieId]!.insert(0, review);

    notifyListeners();
    await _save();
  }

  Future<void> deleteReview(String reviewId) async {
    bool removed = false;
    _reviewsMap.forEach((movieId, list) {
      final initialLength = list.length;
      list.removeWhere((r) => r.id == reviewId);
      if (list.length < initialLength) {
        removed = true;
      }
    });
    if (removed) {
      notifyListeners();
      await _save();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{};
    _reviewsMap.forEach((movieId, list) {
      data[movieId] = list.map((r) => r.toJson()).toList();
    });
    await prefs.setString(_key, jsonEncode(data));
  }
}
