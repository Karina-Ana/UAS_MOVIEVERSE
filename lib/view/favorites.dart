import 'package:flutter/material.dart';
import '../model/movie.dart';
import '../viewmodel/fetchmovie.dart';
import '../viewmodel/favorites_store.dart';
import '../viewmodel/language_store.dart';
import 'app_colors.dart';
import 'detail.dart';

class FavoritesPage extends StatefulWidget {
  final int refreshToken;
  const FavoritesPage({super.key, this.refreshToken = 0});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    FavoritesStore.instance.init();
    FavoritesStore.instance.addListener(_onFavoritesChanged);
    LanguageStore.instance.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    FavoritesStore.instance.removeListener(_onFavoritesChanged);
    LanguageStore.instance.removeListener(_onLanguageChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _reload() async {
    await FavoritesStore.instance.refresh();
  }

  Future<void> _openMovie(Movie movie) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MovieDetailPage(movie: movie)),
    );
    if (!mounted) return;
    await FavoritesStore.instance.refresh();
  }

  Future<void> _removeFavorite(Movie movie) async {
    final lang = LanguageStore.instance;
    try {
      await FavoritesStore.instance.toggle(movie);
      await FetchMovie.toggleFavorite(movie.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.getText('${movie.title} removed from favorites.', '${movie.title} dihapus dari favorit.'),
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.getText('Failed to remove movie from favorites.', 'Gagal menghapus film dari favorit.'),
          ),
        ),
      );
    }
  }

  List<Movie> _getFilteredFavorites(List<Movie> movies) {
    List<Movie> result = List.from(movies);
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((m) {
        return m.title.toLowerCase().contains(q) ||
            m.genres.any((g) => g.toLowerCase().contains(q)) ||
            m.year.toLowerCase().contains(q);
      }).toList();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageStore.instance;
    final allFavorites = FavoritesStore.instance.movies;
    final filteredFavorites = _getFilteredFavorites(allFavorites);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _reload,
          child: !FavoritesStore.instance.isInitialized
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 250),
                    const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    const SizedBox(height: 16),
                    Center(child: Text(lang.getText('Loading favorite movies...', 'Memuat film favorit...'))),
                  ],
                )
              : allFavorites.isEmpty
                  ? _buildMessageState(
                      icon: Icons.favorite_border_rounded,
                      title: lang.getText('Your favorites list is empty', 'Daftar favorit Anda kosong'),
                      subtitle: lang.getText('Save movies you love and they will appear here.', 'Simpan film yang Anda sukai dan film akan muncul di sini.'),
                    )
                  : _buildMovieList(allFavorites, filteredFavorites),
        ),
      ),
    );
  }

  Widget _buildMovieList(List<Movie> allFavorites, List<Movie> filteredFavorites) {
    final lang = LanguageStore.instance;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: Image.asset(
                        'assets/icons/heart.png',
                        color: AppColors.error,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.favorite_rounded, color: AppColors.error, size: 24),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.getText('MY FAVORITES', 'FAVORIT SAYA'),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${allFavorites.length} ${lang.getText("saved movies", "film tersimpan")}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _isSearching = !_isSearching;
                          if (!_isSearching) {
                            _searchQuery = '';
                            _searchController.clear();
                          }
                        });
                      },
                      tooltip: lang.getText('Search favorites', 'Cari favorit'),
                      style: IconButton.styleFrom(
                        backgroundColor: _isSearching
                            ? AppColors.primary.withValues(alpha: 0.18)
                            : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: _isSearching ? AppColors.primary : AppColors.divider,
                          ),
                        ),
                      ),
                      icon: Image.asset(
                        'assets/icons/search.png',
                        width: 20,
                        height: 20,
                        color: AppColors.primary,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                      ),
                    ),
                  ],
                ),
                if (_isSearching) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                    },
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: lang.getText('Search saved favorites...', 'Cari di antara film favorit...'),
                      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Image.asset(
                          'assets/icons/search.png',
                          width: 18,
                          height: 18,
                          color: AppColors.primary,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.search_rounded, color: AppColors.primary, size: 18),
                        ),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (filteredFavorites.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.movie_filter_outlined,
                      color: AppColors.textSecondary,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _searchQuery.isNotEmpty
                          ? lang.getText('No matching favorites found', 'Tidak ada favorit yang cocok')
                          : lang.getText('No favorite movies yet', 'Belum ada film favorit'),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _searchQuery.isNotEmpty
                          ? lang.getText('Try a different search keyword.', 'Coba kata kunci pencarian favorit lainnya.')
                          : lang.getText('Save movies you love and they will appear here.', 'Simpan film yang Anda sukai dan film akan muncul di sini.'),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 95),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final movie = filteredFavorites[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _FavoriteMovieTile(
                    movie: movie,
                    onTap: () => _openMovie(movie),
                    onRemove: () => _removeFavorite(movie),
                  ),
                );
              }, childCount: filteredFavorites.length),
            ),
          ),
      ],
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? action,
    VoidCallback? onPressed,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Image.asset(
                'assets/icons/heart.png',
                width: 64,
                height: 64,
                color: AppColors.error,
                errorBuilder: (context, error, stackTrace) => Icon(icon, size: 64, color: AppColors.error),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              if (action != null && onPressed != null) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                  ),
                  child: Text(action),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FavoriteMovieTile extends StatelessWidget {
  final Movie movie;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  const _FavoriteMovieTile({
    required this.movie,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 105,
                  width: 72,
                  child: movie.hasPoster
                      ? Image.network(
                          movie.poster!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => _posterFallback(),
                        )
                      : _posterFallback(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (movie.year.isNotEmpty) ...[
                          Image.asset('assets/icons/release year.png', width: 12, height: 12, color: AppColors.primary, errorBuilder: (context, error, stackTrace) => const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.primary)),
                          const SizedBox(width: 4),
                          Text(
                            movie.year,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (movie.rating != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset('assets/icons/star.png', width: 14, height: 14, color: AppColors.accent, errorBuilder: (context, error, stackTrace) => const Icon(Icons.star_rounded, color: AppColors.accent, size: 14)),
                              const SizedBox(width: 3),
                              Text(
                                movie.ratingText,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (movie.genres.isNotEmpty)
                      Text(
                        movie.genres.take(2).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: 'Remove from favorites',
                icon: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.error,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: AppColors.surfaceLight,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: AppColors.textSecondary),
    );
  }
}
