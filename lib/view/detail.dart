import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../model/movie.dart';
import '../viewmodel/fetchmovie.dart';
import '../viewmodel/favorites_store.dart';
import '../viewmodel/language_store.dart';
import '../viewmodel/movie_review_store.dart';
import '../viewmodel/user_auth_store.dart';
import 'animated_popup.dart';
import 'app_colors.dart';

class MovieDetailPage extends StatefulWidget {
  final Movie movie;
  const MovieDetailPage({
    super.key,
    required this.movie,
  });
  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  static const String _baseUrl = 'https://v3-cinemeta.strem.io';
  static const String _wikipediaUrl = 'https://en.wikipedia.org/api/rest_v1/page/summary/';
  Map<String, dynamic>? _details;
  List<Movie> _similarMovies = [];
  final Map<String, String?> _castImages = {};
  bool _isLoading = true;
  bool _showFullDescription = false;
  String? _errorMessage;

  // Review Form Controls
  double _userRatingInput = 5.0;
  final TextEditingController _reviewController = TextEditingController();

  @override
  void initState() {
    super.initState();
    FavoritesStore.instance.init();
    MovieReviewStore.instance.init();
    FavoritesStore.instance.addListener(_onFavoritesChanged);
    MovieReviewStore.instance.addListener(_onReviewsChanged);
    LanguageStore.instance.addListener(_onLanguageChanged);
    _loadDetails();
  }

  @override
  void dispose() {
    FavoritesStore.instance.removeListener(_onFavoritesChanged);
    MovieReviewStore.instance.removeListener(_onReviewsChanged);
    LanguageStore.instance.removeListener(_onLanguageChanged);
    _reviewController.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  void _onReviewsChanged() {
    if (mounted) setState(() {});
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorite() async {
    final movieToToggle = (_details != null)
        ? Movie.fromJson({
            ..._details!,
            'id': widget.movie.id,
            'poster': _poster.isNotEmpty ? _poster : widget.movie.poster,
            'background': _background.isNotEmpty ? _background : widget.movie.background,
          })
        : widget.movie;
    await FavoritesStore.instance.toggle(movieToToggle);
    await FetchMovie.toggleFavorite(widget.movie.id);
    if (!mounted) return;
    final isFav = FavoritesStore.instance.contains(widget.movie.id);
    AnimatedPopup.showFavoritePopup(
      context,
      isAdded: isFav,
      movieTitle: _title,
    );
  }

  Future<void> _loadDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final id = widget.movie.id.trim();
      if (!RegExp(r'^tt\d+$').hasMatch(id)) {
        throw Exception('Unable to load movie details.');
      }
      final response = await http
          .get(
            Uri.parse('$_baseUrl/meta/movie/$id.json'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception(
          'Failed to fetch movie details (${response.statusCode}).',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid API response format.');
      }
      final meta = decoded['meta'];
      if (meta is! Map<String, dynamic>) {
        throw Exception('Movie details not found.');
      }
      if (!mounted) return;

      setState(() {
        _details = meta;
        _isLoading = false;
      });

      _loadCastImages();
      _loadSimilarMovies();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCastImages() async {
    final cast = _cast;

    await Future.wait(
      cast.map((actor) async {
        if (_castImages.containsKey(actor)) return;
        String? imageUrl;
        try {
          final pageName = actor.trim().replaceAll(' ', '_');
          final uri = Uri.parse(
            '$_wikipediaUrl${Uri.encodeComponent(pageName)}',
          );
          final response = await http
              .get(
                uri,
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'MOVIEVERSE/1.0',
                },
              )
              .timeout(const Duration(seconds: 8));

          if (response.statusCode == 200) {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic>) {
              final thumbnail = decoded['thumbnail'];
              if (thumbnail is Map<String, dynamic>) {
                final source = thumbnail['source'];
                if (source is String && source.isNotEmpty) {
                  imageUrl = source;
                }
              }
              if (imageUrl == null) {
                final original = decoded['originalimage'];
                if (original is Map<String, dynamic>) {
                  final source = original['source'];
                  if (source is String && source.isNotEmpty) {
                    imageUrl = source;
                  }
                }
              }
            }
          }
        } catch (_) {}

        if (!mounted) return;
        setState(() {
          _castImages[actor] = imageUrl;
        });
      }),
    );
  }

  Future<void> _searchActorOnGoogle(String actor) async {
    final lang = LanguageStore.instance;
    final query = Uri.encodeComponent('$actor actor');
    final url = 'https://www.google.com/search?q=$query';
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        AnimatedPopup.showInfo(context, title: lang.tr('cast'), message: 'Unable to open Google.');
      }
    } catch (_) {
      if (mounted) {
        AnimatedPopup.showInfo(context, title: lang.tr('cast'), message: 'Unable to open Google.');
      }
    }
  }

  Future<void> _loadSimilarMovies() async {
    try {
      final catalog = await FetchMovie.fetchMovies();
      if (!mounted) return;
      final currentGenres = _genres;
      final filtered = catalog.where((m) {
        if (m.id == widget.movie.id) return false;
        if (currentGenres.isEmpty) return true;
        return m.genres.any((g) => currentGenres.contains(g));
      }).take(8).toList();

      setState(() {
        _similarMovies = filtered.isNotEmpty ? filtered : catalog.take(8).toList();
      });
    } catch (_) {}
  }

  Future<void> _submitUserReview() async {
    final lang = LanguageStore.instance;
    final text = _reviewController.text.trim();
    if (text.isEmpty) {
      AnimatedPopup.showInfo(
        context,
        title: lang.tr('write_a_review'),
        message: lang.getText('Please enter a review comment.', 'Harap isi komentar ulasan.'),
      );
      return;
    }

    await MovieReviewStore.instance.addReview(
      movieId: widget.movie.id,
      movieTitle: _title,
      rating: _userRatingInput,
      comment: text,
    );

    _reviewController.clear();
    if (!mounted) return;

    AnimatedPopup.showSuccess(
      context,
      title: lang.tr('review_submitted'),
      message: '⭐ ${_userRatingInput.toStringAsFixed(1)} - "$text"',
    );
  }

  Future<void> _deleteReview(String reviewId) async {
    final lang = LanguageStore.instance;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(lang.tr('delete'), style: const TextStyle(color: AppColors.textPrimary)),
        content: Text(lang.tr('review_deleted'), style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(lang.tr('cancel'), style: const TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(lang.tr('delete'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await MovieReviewStore.instance.deleteReview(reviewId);
      if (!mounted) return;
      AnimatedPopup.showSuccess(
        context,
        title: lang.tr('delete'),
        message: lang.tr('review_deleted'),
      );
    }
  }

  String _stringValue(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  List<String> _stringList(dynamic value) {
    if (value is! List) return [];
    final result = <String>[];
    final seen = <String>{};
    for (final item in value) {
      final name = _stringValue(item);
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    return result;
  }

  String _getFirstValue(List<String> keys) {
    final details = _details;
    if (details == null) return '';
    for (final key in keys) {
      final value = _stringValue(details[key]);
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  List<String> _getNames(List<String> keys) {
    final details = _details;
    if (details == null) return [];

    for (final key in keys) {
      final values = _stringList(details[key]);
      if (values.isNotEmpty) return values;
    }
    return [];
  }

  List<String> get _cast => _getNames(['cast']);
  List<String> get _directors => _getNames(['director', 'directors']);
  List<String> get _genres => _getNames(['genres']);
  String get _description => _getFirstValue(['description', 'overview']);
  String get _title {
    final value = _getFirstValue(['name']);
    return value.isNotEmpty ? value : widget.movie.title;
  }

  String get _poster {
    final value = _getFirstValue(['poster']);
    if (value.isNotEmpty) return value;
    return widget.movie.poster ?? '';
  }

  String get _background => _getFirstValue(['background']);

  String get _rating {
    final value = _getFirstValue(['imdbRating', 'rating']);
    return value.isNotEmpty ? value : widget.movie.ratingText;
  }

  String get _released {
    final value = _getFirstValue(['released']);
    if (value.isEmpty) return '';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  List<Map<String, String>> get _trailers {
    final details = _details;
    if (details == null) return [];
    final result = <Map<String, String>>[];
    final seen = <String>{};
    final rawTrailers = details['trailers'];
    if (rawTrailers is List) {
      for (final item in rawTrailers) {
        if (item is! Map) continue;
        final source = _stringValue(item['source']);
        final type = _stringValue(item['type']);
        if (source.isEmpty || !seen.add(source)) continue;

        result.add({
          'source': source,
          'type': type.isEmpty ? 'Trailer' : type,
        });
      }
    }
    final rawStreams = details['trailerStreams'];
    if (rawStreams is List) {
      for (final item in rawStreams) {
        if (item is! Map) continue;
        final source = _stringValue(item['ytId']).isNotEmpty
            ? _stringValue(item['ytId'])
            : _stringValue(item['url']);
        if (source.isEmpty || !seen.add(source)) continue;

        result.add({
          'source': source,
          'type': 'Trailer',
        });
      }
    }
    return result;
  }

  Future<void> _openTrailer(String source) async {
    final url = source.startsWith('http://') || source.startsWith('https://')
        ? source
        : 'https://www.youtube.com/watch?v=$source';
    final uri = Uri.tryParse(url);
    if (uri == null) {
      AnimatedPopup.showInfo(context, title: 'Trailer', message: 'Invalid trailer link.');
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        AnimatedPopup.showInfo(context, title: 'Trailer', message: 'Unable to open trailer.');
      }
    } catch (_) {
      if (mounted) {
        AnimatedPopup.showInfo(context, title: 'Trailer', message: 'Unable to open trailer.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _errorMessage != null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    final lang = LanguageStore.instance;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.error,
              size: 52,
            ),
            const SizedBox(height: 16),
            Text(
              lang.tr('failed_to_load_details'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'An error occurred.',
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadDetails,
              icon: Image.asset('assets/icons/refresh.png', width: 18, height: 18, color: AppColors.primary, errorBuilder: (context, error, stackTrace) => const Icon(Icons.refresh_rounded, size: 18)),
              label: Text(lang.tr('try_again')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.tr('back')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final lang = LanguageStore.instance;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeroHeader()),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildTitleSection(),
              if (_trailers.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildPlayTrailerButton(_trailers.first['source'] ?? ''),
              ],
              const SizedBox(height: 24),
              _buildOverview(),
              if (_genres.isNotEmpty) ...[
                const SizedBox(height: 24),
                _buildGenres(),
              ],
              const SizedBox(height: 28),
              _buildInformation(),
              if (_directors.isNotEmpty) ...[
                const SizedBox(height: 24),
                _buildTextSection(
                  title: lang.tr('director'),
                  assetIcon: 'assets/icons/director.png',
                  fallbackIcon: Icons.movie_creation_outlined,
                  content: _directors.join(', '),
                ),
              ],
              if (_cast.isNotEmpty) ...[
                const SizedBox(height: 24),
                _buildCast(),
              ],
              const SizedBox(height: 28),
              _buildReviewsSection(),
              if (_similarMovies.isNotEmpty) ...[
                const SizedBox(height: 28),
                _buildSimilarMoviesSection(),
              ],
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroHeader() {
    final isFav = FavoritesStore.instance.contains(widget.movie.id);
    return Stack(
      children: [
        SizedBox(
          height: 390,
          width: double.infinity,
          child: _background.isNotEmpty
              ? Image.network(
                  _background,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _buildPosterBackground(),
                )
              : _buildPosterBackground(),
        ),
        Container(
          height: 390,
          decoration: const BoxDecoration(
            gradient: AppColors.heroOverlayGradient,
          ),
        ),
        Positioned(
          top: 12,
          left: 16,
          child: _circleButton(
            iconWidget: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
            onTap: () => Navigator.pop(context),
          ),
        ),
        Positioned(
          top: 12,
          right: 16,
          child: _circleButton(
            iconWidget: isFav
                ? const Icon(
                    Icons.favorite_rounded,
                    color: AppColors.error,
                    size: 22,
                  )
                : Image.asset(
                    'assets/icons/heart.png',
                    width: 22,
                    height: 22,
                    color: Colors.white,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.favorite_border_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
            onTap: _toggleFavorite,
          ),
        ),
        Positioned(
          left: 22,
          right: 22,
          bottom: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SizedBox(
                    width: 125,
                    height: 185,
                    child: _poster.isNotEmpty
                        ? Image.network(
                            _poster,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _posterPlaceholder(),
                          )
                        : _posterPlaceholder(),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_rating.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset('assets/icons/star.png', width: 17, height: 17, color: AppColors.accent, errorBuilder: (context, error, stackTrace) => const Icon(Icons.star_rounded, color: AppColors.accent, size: 17)),
                              const SizedBox(width: 5),
                              Text(
                                _rating,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        _title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPosterBackground() {
    return Container(
      color: AppColors.surface,
      alignment: Alignment.center,
      child: const Icon(
        Icons.movie_outlined,
        size: 80,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _posterPlaceholder() {
    return Container(
      color: AppColors.surface,
      alignment: Alignment.center,
      child: const Icon(
        Icons.movie_outlined,
        size: 42,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _circleButton({
    required Widget iconWidget,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.65),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: iconWidget,
        ),
      ),
    );
  }

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
        if (_released.isNotEmpty) ...[
          const SizedBox(height: 10),
          _smallInfoAsset('assets/icons/release year.png', _released, fallbackIcon: Icons.event_rounded),
        ],
      ],
    );
  }

  Widget _buildPlayTrailerButton(String trailerSource) {
    final lang = LanguageStore.instance;
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () => _openTrailer(trailerSource),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: Image.asset('assets/icons/play button.png', width: 24, height: 24, errorBuilder: (context, error, stackTrace) => const Icon(Icons.play_circle_fill_rounded, color: Colors.black, size: 24)),
        label: Text(
          lang.tr('watch_trailer'),
          style: const TextStyle(
            color: Colors.black,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }

  Widget _smallInfoAsset(String assetPath, String text, {IconData fallbackIcon = Icons.info_outline_rounded}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          assetPath,
          width: 14,
          height: 14,
          color: AppColors.primary,
          errorBuilder: (context, error, stackTrace) => Icon(fallbackIcon, size: 14, color: AppColors.primary),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverview() {
    final lang = LanguageStore.instance;
    final description = _description;
    final isLong = description.length > 180;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(lang.tr('overview'), assetIcon: 'assets/icons/explore.png', fallbackIcon: Icons.subject_rounded),
        const SizedBox(height: 12),
        if (description.isEmpty)
          Text(
            lang.getText('Movie description is not available from Cinemeta API.', 'Deskripsi film belum tersedia dari API Cinemeta.'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
          )
        else ...[
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Text(
              description,
              maxLines: (isLong && !_showFullDescription) ? 4 : null,
              overflow: (isLong && !_showFullDescription) ? TextOverflow.ellipsis : TextOverflow.visible,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.8,
              ),
            ),
          ),
          if (isLong) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                setState(() {
                  _showFullDescription = !_showFullDescription;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showFullDescription ? lang.tr('see_less') : lang.tr('see_more'),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      _showFullDescription ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildGenres() {
    final lang = LanguageStore.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(lang.tr('genres'), assetIcon: 'assets/icons/genre.png', fallbackIcon: Icons.category_outlined),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _genres.map((genre) {
            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                genre,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildInformation() {
    final lang = LanguageStore.instance;
    final items = <MapEntry<String, String>>[
      MapEntry(lang.getText('Released', 'Tanggal Rilis'), _released),
      MapEntry(lang.getText('Runtime', 'Durasi'), _getFirstValue(['runtime'])),
      MapEntry(lang.getText('Country', 'Negara'), _getFirstValue(['country'])),
      MapEntry(lang.getText('Language', 'Bahasa'), _getFirstValue(['language'])),
      MapEntry(
        lang.getText('Certification', 'Sertifikasi Usia'),
        _getFirstValue(['certification', 'contentRating']),
      ),
      MapEntry(lang.getText('Awards', 'Penghargaan'), _getFirstValue(['awards'])),
      MapEntry(lang.getText('Writer', 'Penulis'), _getFirstValue(['writer', 'writers'])),
      MapEntry(lang.getText('Popularity', 'Popularitas'), _getFirstValue(['popularity'])),
    ].where((item) => item.value.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          lang.tr('movie_information'),
          assetIcon: 'assets/icons/information.png',
          fallbackIcon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            children: List.generate(items.length, (index) {
              final item = items[index];
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(
                            item.key,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.value,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (index != items.length - 1)
                    const Divider(height: 1, color: AppColors.divider),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildCast() {
    final lang = LanguageStore.instance;
    final cast = _cast;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          lang.tr('cast'),
          assetIcon: 'assets/icons/casts.png',
          fallbackIcon: Icons.people_alt_outlined,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 138,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cast.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final actor = cast[index];
              final imageUrl = _castImages[actor];

              return InkWell(
                onTap: () => _searchActorOnGoogle(actor),
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 92,
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: imageUrl != null && imageUrl.isNotEmpty
                              ? Image.network(
                                  imageUrl,
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover,
                                  errorBuilder: (
                                    context,
                                    error,
                                    stackTrace,
                                  ) =>
                                      _actorPlaceholder(),
                                )
                              : _actorPlaceholder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Text(
                          actor,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11,
                            height: 1.25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _actorPlaceholder() {
    return Container(
      color: AppColors.surface,
      alignment: Alignment.center,
      child: Image.asset(
        'assets/icons/cast.png',
        width: 36,
        height: 36,
        color: AppColors.primary,
        errorBuilder: (context, error, stackTrace) => const Icon(
          Icons.person_rounded,
          color: AppColors.primary,
          size: 36,
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    final lang = LanguageStore.instance;
    final currentUserEmail = UserAuthStore.instance.currentUser?.email ?? '';
    final reviews = MovieReviewStore.instance.getReviews(widget.movie.id);
    final avgRating = MovieReviewStore.instance.getAverageRating(widget.movie.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionHeading(
              lang.tr('user_reviews'),
              assetIcon: 'assets/icons/star.png',
              fallbackIcon: Icons.star_rounded,
            ),
            if (avgRating != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Image.asset('assets/icons/star.png', width: 14, height: 14, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(
                      avgRating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lang.tr('write_a_review'),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    lang.tr('rating'),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(width: 10),
                  Row(
                    children: List.generate(5, (index) {
                      final starVal = index + 1.0;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _userRatingInput = starVal;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            _userRatingInput >= starVal ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppColors.accent,
                            size: 26,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _reviewController,
                maxLines: 2,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: lang.tr('share_thoughts'),
                  hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.all(12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _submitUserReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    lang.tr('submit_review'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (reviews.isNotEmpty) ...[
          const SizedBox(height: 16),
          ...reviews.map((rev) {
            final isOwnReview = rev.userEmail.toLowerCase() == currentUserEmail.toLowerCase();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        rev.username,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: AppColors.accent, size: 16),
                          const SizedBox(width: 3),
                          Text(
                            rev.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (isOwnReview) ...[
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _deleteReview(rev.id),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rev.comment,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSimilarMoviesSection() {
    final lang = LanguageStore.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          lang.tr('recommended_movies'),
          assetIcon: 'assets/icons/explore.png',
          fallbackIcon: Icons.grid_view_rounded,
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _similarMovies.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final movie = _similarMovies[index];
              return SizedBox(
                width: 110,
                child: InkWell(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => MovieDetailPage(movie: movie)),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: movie.hasPoster
                              ? Image.network(
                                  movie.poster!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder: (context, error, stackTrace) => Container(color: AppColors.surface),
                                )
                              : Container(color: AppColors.surface),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        movie.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTextSection({
    required String title,
    required String assetIcon,
    required IconData fallbackIcon,
    required String content,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(title, assetIcon: assetIcon, fallbackIcon: fallbackIcon),
        const SizedBox(height: 12),
        Text(
          content,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeading(
    String title, {
    required String assetIcon,
    IconData fallbackIcon = Icons.movie_outlined,
  }) {
    return Row(
      children: [
        Image.asset(
          assetIcon,
          width: 21,
          height: 21,
          color: AppColors.primary,
          errorBuilder: (context, error, stackTrace) => Icon(fallbackIcon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
