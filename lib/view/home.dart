import 'dart:async';
import 'package:flutter/material.dart';
import '../model/movie.dart';
import '../viewmodel/fetchmovie.dart';
import '../viewmodel/favorites_store.dart';
import '../viewmodel/language_store.dart';
import '../viewmodel/user_auth_store.dart';
import 'animated_popup.dart';
import 'app_colors.dart';
import 'detail.dart';
import 'shimmer_loading.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<List<Movie>> _moviesFuture;
  late Future<RecentMoviesResult> _recentFuture;
  List<Movie> _catalogMovies = [
    const Movie(
      id: 'tt1234567',
      title: 'MOVIEVERSE Featured Movie',
      released: '2024-01-01',
      rating: 8.8,
      genres: ['Action', 'Sci-Fi'],
      country: 'United States',
      description: 'Explore popular movies, high-rated releases, and top cinema selections in MOVIEVERSE.',
    ),
  ];
  List<Movie> _movies = [];
  List<Movie> _filteredMovies = [];
  Set<String> _favoriteIds = {};
  String _selectedGenre = 'All';
  String _selectedYear = 'All Years';
  String _selectedCountry = 'All Countries';
  String _sortBy = 'Popular';
  String _searchQuery = '';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;
  int _searchRequestId = 0;

  // Carousel Controller & Timer
  late PageController _heroPageController;
  Timer? _carouselTimer;
  int _currentCarouselIndex = 0;

  final List<String> _sortOptions = [
    'Popular',
    'Top Rated',
    'Title A–Z',
  ];

  @override
  void initState() {
    super.initState();
    _heroPageController = PageController(viewportFraction: 1.0);
    _movies = List.from(_catalogMovies);
    _filteredMovies = _getFilteredMovies();
    FavoritesStore.instance.init().then((_) {
      if (mounted) {
        setState(() {
          _favoriteIds = FavoritesStore.instance.movies.map((m) => m.id).toSet();
        });
      }
    });
    FavoritesStore.instance.addListener(_onFavoritesChanged);
    UserAuthStore.instance.addListener(_onUserChanged);
    LanguageStore.instance.addListener(_onLanguageChanged);
    _moviesFuture = _loadMovies();
    _recentFuture = _loadRecent();
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _heroPageController.dispose();
    UserAuthStore.instance.removeListener(_onUserChanged);
    FavoritesStore.instance.removeListener(_onFavoritesChanged);
    LanguageStore.instance.removeListener(_onLanguageChanged);
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (!mounted) return;
    setState(() {
      _favoriteIds = FavoritesStore.instance.movies.map((m) => m.id).toSet();
    });
  }

  void _onUserChanged() {
    if (!mounted) return;
    FavoritesStore.instance.refresh().then((_) {
      if (!mounted) return;
      setState(() {
        _favoriteIds = FavoritesStore.instance.movies.map((m) => m.id).toSet();
      });
    });
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  void _startCarouselAutoPlay(int itemCount) {
    _carouselTimer?.cancel();
    if (itemCount <= 1) return;
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted || !_heroPageController.hasClients) return;
      _currentCarouselIndex = (_currentCarouselIndex + 1) % itemCount;
      _heroPageController.animateToPage(
        _currentCarouselIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  Future<List<Movie>> _loadMovies() async {
    try {
      final results = await Future.wait<Object>([
        FetchMovie.fetchMovies(),
        FetchMovie.getFavoriteIds(),
      ]);
      final movies = results[0] as List<Movie>;
      final favoriteIds = results[1] as List<String>;
      if (!mounted) return movies;
      setState(() {
        _catalogMovies = movies;
        _favoriteIds = {
          ...favoriteIds,
          ...FavoritesStore.instance.movies.map((m) => m.id),
        };
        if (_searchQuery.trim().isEmpty) {
          _movies = movies;
        }
        _filteredMovies = _getFilteredMovies();
      });
      _startCarouselAutoPlay(_catalogMovies.take(5).length);
      return movies;
    } catch (_) {
      final favoriteIds = await FetchMovie.getFavoriteIds();
      if (!mounted) return _catalogMovies;
      setState(() {
        _favoriteIds = {
          ...favoriteIds,
          ...FavoritesStore.instance.movies.map((m) => m.id),
        };
        _filteredMovies = _getFilteredMovies();
      });
      return _catalogMovies;
    }
  }

  Future<RecentMoviesResult> _loadRecent() async {
    try {
      return await FetchMovie.fetchRecentMovies();
    } catch (_) {
      return RecentMoviesResult(
        movies: [
          const Movie(
            id: 'tt1234567',
            title: 'MOVIEVERSE Featured Movie',
            released: '2024-01-01',
            rating: 8.8,
            genres: ['Action', 'Sci-Fi'],
            country: 'United States',
          ),
        ],
        periodLabel: '2024 RELEASES',
        description: 'Recently released movies',
      );
    }
  }

  Future<void> _refreshMovies() async {
    final moviesFuture = _loadMovies();
    final recentFuture = _loadRecent();
    await FavoritesStore.instance.refresh();
    setState(() {
      _moviesFuture = moviesFuture;
      _recentFuture = recentFuture;
    });
    try {
      await Future.wait<Object>([
        moviesFuture,
        recentFuture,
      ]);
    } catch (_) {}
  }

  void _onSearchChanged(String value) {
    _searchQuery = value;
    _searchTimer?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _movies = _catalogMovies;
        _filteredMovies = _getFilteredMovies();
      });
      return;
    }
    setState(() {
      _filteredMovies = _getFilteredMovies();
    });
    if (value.trim().length < 2) return;
    _searchTimer = Timer(
      const Duration(milliseconds: 500),
      () => _searchFromApi(value.trim()),
    );
  }

  Future<void> _searchFromApi(String query) async {
    final requestId = ++_searchRequestId;
    try {
      final results = await FetchMovie.searchMovies(query);
      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _movies = results;
        _filteredMovies = _getFilteredMovies();
      });
    } catch (_) {
      if (!mounted || requestId != _searchRequestId) return;
      setState(() {
        _movies = _catalogMovies;
        _filteredMovies = _getFilteredMovies();
      });
    }
  }

  List<Movie> _getFilteredMovies() {
    List<Movie> result = List<Movie>.from(_movies);
    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.trim().toLowerCase();
      result = result.where((movie) {
        return movie.title.toLowerCase().contains(query) ||
            movie.genres.any((genre) => genre.toLowerCase().contains(query)) ||
            (movie.country?.toLowerCase().contains(query) ?? false) ||
            movie.year.toLowerCase().contains(query);
      }).toList();
    }
    if (_selectedGenre != 'All') {
      result = result.where((movie) {
        return movie.genres.any(
          (genre) => genre.toLowerCase() == _selectedGenre.toLowerCase(),
        );
      }).toList();
    }
    if (_selectedYear != 'All Years') {
      if (_selectedYear == '≤ 2016' || _selectedYear == '2016 ke Bawah') {
        result = result.where((movie) {
          final y = int.tryParse(movie.year);
          return y != null && y <= 2016;
        }).toList();
      } else {
        result = result.where((movie) {
          return movie.year == _selectedYear;
        }).toList();
      }
    }
    if (_selectedCountry != 'All Countries') {
      result = result.where((movie) {
        final countryStr = movie.country?.toLowerCase() ?? '';
        return countryStr.contains(_selectedCountry.toLowerCase());
      }).toList();
    }
    switch (_sortBy) {
      case 'Top Rated':
        result.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
        break;
      case 'Title A–Z':
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'Popular':
      default:
        result.sort((a, b) => (b.popularity ?? 0).compareTo(a.popularity ?? 0));
    }
    return result;
  }

  List<String> get _genres {
    final genres = _catalogMovies
        .expand((movie) => movie.genres)
        .where((genre) => genre.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['All', ...genres];
  }

  List<String> get _years {
    final currentYear = DateTime.now().year;
    final startYear = currentYear;
    final endYear = 2017;
    final yearsList = List.generate(startYear - endYear + 1, (i) => (startYear - i).toString());
    return ['All Years', ...yearsList, '≤ 2016'];
  }

  List<String> get _countries {
    final Set<String> countrySet = {};
    for (final movie in _catalogMovies) {
      final countryStr = movie.country?.trim();
      if (countryStr != null && countryStr.isNotEmpty) {
        for (final c in countryStr.split(',')) {
          final cleaned = c.trim();
          if (cleaned.isNotEmpty) {
            countrySet.add(cleaned);
          }
        }
      }
    }
    final sortedList = countrySet.toList()..sort();
    return ['All Countries', ...sortedList];
  }

  int get _activeFilterCount {
    int count = 0;
    if (_selectedGenre != 'All') count++;
    if (_selectedYear != 'All Years') count++;
    if (_selectedCountry != 'All Countries') count++;
    if (_sortBy != 'Popular') count++;
    return count;
  }

  void _resetAllFilters() {
    setState(() {
      _selectedGenre = 'All';
      _selectedYear = 'All Years';
      _selectedCountry = 'All Countries';
      _sortBy = 'Popular';
      _filteredMovies = _getFilteredMovies();
    });
  }

  Future<void> _toggleFavorite(Movie movie) async {
    try {
      await FavoritesStore.instance.toggle(movie);
      await FetchMovie.toggleFavorite(movie.id);
      final ids = await FetchMovie.getFavoriteIds();
      if (!mounted) return;
      setState(() {
        _favoriteIds = {
          ...ids,
          ...FavoritesStore.instance.movies.map((m) => m.id),
        };
      });
      final isFav = _favoriteIds.contains(movie.id);
      AnimatedPopup.showFavoritePopup(
        context,
        isAdded: isFav,
        movieTitle: movie.title,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageStore.instance.getText('Failed to update favorites.', 'Gagal memperbarui favorit.'),
          ),
        ),
      );
    }
  }

  Future<void> _openDetails(Movie movie) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MovieDetailPage(movie: movie),
      ),
    );
    if (!mounted) return;
    await FavoritesStore.instance.refresh();
    final ids = await FetchMovie.getFavoriteIds();
    if (!mounted) return;
    setState(() {
      _favoriteIds = {
        ...ids,
        ...FavoritesStore.instance.movies.map((m) => m.id),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: _buildFilterDrawer(),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshMovies,
          child: FutureBuilder<List<Movie>>(
            future: _moviesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && _movies.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildHeader(),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: ShimmerBox(width: double.infinity, height: 200, borderRadius: 22),
                    ),
                    const SizedBox(height: 20),
                    const ShimmerMovieGrid(itemCount: 6),
                  ],
                );
              }
              return _buildContent();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900
        ? 4 : width >= 600 ? 3 : 2;
    final hasActiveFilters = _activeFilterCount > 0;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _buildHeader(),
        ),
        if (hasActiveFilters)
          SliverToBoxAdapter(
            child: _buildActiveFilterTags(),
          ),
        if (_catalogMovies.isNotEmpty &&
            _searchQuery.trim().isEmpty &&
            !hasActiveFilters)
          SliverToBoxAdapter(
            child: _buildHeroCarousel(_catalogMovies.take(5).toList()),
          ),
        if (_searchQuery.trim().isEmpty && !hasActiveFilters)
          SliverToBoxAdapter(
            child: _buildRecentReleases(),
          ),
        SliverToBoxAdapter(
          child: _buildResultsHeader(),
        ),
        if (_filteredMovies.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmpty(),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 95),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 18,
                childAspectRatio: width >= 600 ? 0.65 : 0.58,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final movie = _filteredMovies[index];
                  return _MovieCard(
                    movie: movie,
                    isFavorite: _favoriteIds.contains(movie.id),
                    onTap: () => _openDetails(movie),
                    onFavorite: () => _toggleFavorite(movie),
                  );
                },
                childCount: _filteredMovies.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    final lang = LanguageStore.instance;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/logo/Movieverse Neon Filmstrip Logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                        child: const Icon(Icons.movie_creation_rounded, color: Colors.white, size: 26),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => AppColors.primaryGradient.createShader(bounds),
                      child: const Text(
                        'MOVIEVERSE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lang.getText('Discover your next favorite', 'Temukan film favorit Anda'),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: lang.getText('Search', 'Pencarian'),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchTimer?.cancel();
                      _searchRequestId++;
                      _searchController.clear();
                      _searchQuery = '';
                      _movies = _catalogMovies;
                      _filteredMovies = _getFilteredMovies();
                    }
                  });
                },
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
              const SizedBox(width: 8),
              Stack(
                children: [
                  IconButton(
                    tooltip: lang.getText('Filter & Sort', 'Filter & Urutkan'),
                    onPressed: () {
                      _scaffoldKey.currentState?.openEndDrawer();
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: _activeFilterCount > 0
                          ? AppColors.primary.withValues(alpha: 0.18)
                          : AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _activeFilterCount > 0 ? AppColors.primary : AppColors.divider,
                        ),
                      ),
                    ),
                    icon: Image.asset(
                      'assets/icons/explore.png',
                      width: 20,
                      height: 20,
                      color: AppColors.primary,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.tune_rounded, color: AppColors.primary, size: 20),
                    ),
                  ),
                  if (_activeFilterCount > 0)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$_activeFilterCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (_isSearching) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _onSearchChanged,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: lang.getText('Search movies, genres, countries, or years...', 'Cari film, genre, negara, atau tahun...'),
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
                          _searchTimer?.cancel();
                          _searchRequestId++;
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _movies = _catalogMovies;
                            _filteredMovies = _getFilteredMovies();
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
    );
  }

  Widget _buildActiveFilterTags() {
    final lang = LanguageStore.instance;
    final tags = <Map<String, dynamic>>[];
    if (_sortBy != 'Popular') {
      tags.add({'label': '${lang.getText("Sort", "Urutan")}: $_sortBy', 'onRemove': () => setState(() { _sortBy = 'Popular'; _filteredMovies = _getFilteredMovies(); })});
    }
    if (_selectedGenre != 'All') {
      tags.add({'label': 'Genre: $_selectedGenre', 'onRemove': () => setState(() { _selectedGenre = 'All'; _filteredMovies = _getFilteredMovies(); })});
    }
    if (_selectedYear != 'All Years') {
      tags.add({'label': '${lang.getText("Year", "Tahun")}: $_selectedYear', 'onRemove': () => setState(() { _selectedYear = 'All Years'; _filteredMovies = _getFilteredMovies(); })});
    }
    if (_selectedCountry != 'All Countries') {
      tags.add({'label': '${lang.getText("Country", "Negara")}: $_selectedCountry', 'onRemove': () => setState(() { _selectedCountry = 'All Countries'; _filteredMovies = _getFilteredMovies(); })});
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Row(
        children: [
          ...tags.map((tag) {
            return Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Text(
                    tag['label'] as String,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: tag['onRemove'] as VoidCallback,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded, size: 14, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            );
          }),
          TextButton(
            onPressed: _resetAllFilters,
            child: Text(
              lang.getText('Reset All', 'Reset Semua'),
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDrawer() {
    final lang = LanguageStore.instance;
    return Drawer(
      backgroundColor: AppColors.surface,
      width: MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icons/explore.png',
                    width: 22,
                    height: 22,
                    color: AppColors.primary,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.tune_rounded, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      lang.getText('FILTER & SORT', 'FILTER & URUTKAN'),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  if (_activeFilterCount > 0)
                    TextButton(
                      onPressed: () {
                        _resetAllFilters();
                      },
                      child: Text(
                        lang.getText('Reset', 'Reset'),
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Image.asset(
                      'assets/icons/close.png',
                      width: 18,
                      height: 18,
                      color: AppColors.textSecondary,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  _drawerSectionHeader(lang.getText('SORT BY', 'URUTKAN BERDASARKAN'), 'assets/icons/popular.png', Icons.swap_vert_rounded),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _sortOptions.map((option) {
                      final selected = _sortBy == option;
                      return ChoiceChip(
                        label: Text(option),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _sortBy = option;
                            _filteredMovies = _getFilteredMovies();
                          });
                        },
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                        ),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.background,
                        side: BorderSide(
                          color: selected ? AppColors.primary : AppColors.divider,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  _drawerSectionHeader(lang.getText('GENRE', 'GENRE FILM'), 'assets/icons/genre.png', Icons.category_rounded),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _genres.map((genre) {
                      final selected = _selectedGenre == genre;
                      return ChoiceChip(
                        label: Text(genre),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _selectedGenre = genre;
                            _filteredMovies = _getFilteredMovies();
                          });
                        },
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                        ),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.background,
                        side: BorderSide(
                          color: selected ? AppColors.primary : AppColors.divider,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  _drawerSectionHeader(lang.getText('RELEASE YEAR', 'TAHUN RILIS'), 'assets/icons/release year.png', Icons.calendar_today_rounded),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _years.map((year) {
                      final selected = _selectedYear == year;
                      return ChoiceChip(
                        label: Text(year),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _selectedYear = year;
                            _filteredMovies = _getFilteredMovies();
                          });
                        },
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                        ),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.background,
                        side: BorderSide(
                          color: selected ? AppColors.primary : AppColors.divider,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  if (_countries.length > 1) ...[
                    const SizedBox(height: 24),
                    _drawerSectionHeader(lang.getText('COUNTRY OF ORIGIN', 'NEGARA ASAL'), 'assets/icons/country.png', Icons.public_rounded),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _countries.map((country) {
                        final selected = _selectedCountry == country;
                        return ChoiceChip(
                          label: Text(country),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedCountry = country;
                              _filteredMovies = _getFilteredMovies();
                            });
                          },
                          labelStyle: TextStyle(
                            color: selected ? Colors.black : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          ),
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.background,
                          side: BorderSide(
                            color: selected ? AppColors.primary : AppColors.divider,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    lang.getText('APPLY FILTER (${_filteredMovies.length} MOVIES)', 'TERAPKAN FILTER (${_filteredMovies.length} FILM)'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerSectionHeader(String title, String assetPath, IconData fallbackIcon) {
    return Row(
      children: [
        Image.asset(
          assetPath,
          width: 16,
          height: 16,
          color: AppColors.primary,
          errorBuilder: (context, error, stackTrace) => Icon(fallbackIcon, color: AppColors.primary, size: 16),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCarousel(List<Movie> heroMovies) {
    if (heroMovies.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _heroPageController,
            itemCount: heroMovies.length,
            onPageChanged: (idx) {
              setState(() {
                _currentCarouselIndex = idx;
              });
            },
            itemBuilder: (context, index) {
              final movie = heroMovies[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildHeroBannerCard(movie),
              );
            },
          ),
        ),
        if (heroMovies.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(heroMovies.length, (i) {
              final isSelected = i == _currentCarouselIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isSelected ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildHeroBannerCard(Movie movie) {
    return InkWell(
      onTap: () => _openDetails(movie),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned.fill(
                child: movie.hasBackground || movie.hasPoster
                    ? Image.network(
                        movie.background ?? movie.poster!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(color: AppColors.surface),
                      )
                    : Container(color: AppColors.surface),
              ),
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroOverlayGradient,
                  ),
                ),
              ),
              Positioned(
                left: 18,
                bottom: 18,
                right: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'FEATURED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        if (movie.rating != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Image.asset('assets/icons/star.png', width: 13, height: 13, color: AppColors.accent, errorBuilder: (context, error, stackTrace) => const Icon(Icons.star_rounded, color: AppColors.accent, size: 13)),
                                const SizedBox(width: 4),
                                Text(
                                  movie.ratingText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      movie.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      movie.genres.take(3).join(' • '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentReleases() {
    return FutureBuilder<RecentMoviesResult>(
      future: _recentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: ShimmerBox(width: double.infinity, height: 180, borderRadius: 18),
          );
        }

        final result = snapshot.data;
        if (result == null || result.movies.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 0, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _sectionTitle(
                        'LATEST RELEASES',
                        'assets/icons/last release.png',
                        fallbackIcon: Icons.new_releases_rounded,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        result.periodLabel,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Text(
                  result.description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 274,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 20),
                  itemCount: result.movies.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final movie = result.movies[index];
                    return _RecentMovieCard(
                      movie: movie,
                      onTap: () => _openDetails(movie),
                      onFavorite: () => _toggleFavorite(movie),
                      isFavorite: _favoriteIds.contains(movie.id),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResultsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      child: _sectionTitle(
        'EXPLORE MOVIES',
        'assets/icons/explore.png',
        fallbackIcon: Icons.grid_view_rounded,
      ),
    );
  }

  Widget _sectionTitle(String title, String assetPath, {IconData fallbackIcon = Icons.grid_view_rounded}) {
    return Row(
      children: [
        Image.asset(
          assetPath,
          width: 20,
          height: 20,
          color: AppColors.primary,
          errorBuilder: (context, error, stackTrace) => Icon(fallbackIcon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.movie_filter_outlined,
              color: AppColors.textSecondary,
              size: 54,
            ),
            SizedBox(height: 12),
            Text(
              'No movies found',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Try another search, genre, country, or release year.',
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentMovieCard extends StatelessWidget {
  final Movie movie;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _RecentMovieCard({
    required this.movie,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  String _formatReleaseDate() {
    final value = movie.released?.trim();
    if (value != null && value.isNotEmpty) {
      final date = DateTime.tryParse(value);
      if (date != null) {
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ];
        return '${date.day} ${months[date.month - 1]} ${date.year}';
      }
    }
    return movie.year.isNotEmpty ? movie.year : 'Recently Released';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: movie.hasPoster
                          ? Image.network(
                              movie.poster!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _posterFallback(),
                            )
                          : _posterFallback(),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onFavorite,
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: isFavorite
                              ? const Icon(Icons.favorite_rounded, color: AppColors.error, size: 18)
                              : Image.asset(
                                  'assets/icons/heart.png',
                                  width: 18,
                                  height: 18,
                                  color: Colors.white,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.favorite_border_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (movie.rating != null)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            Image.asset('assets/icons/star.png', width: 13, height: 13, color: AppColors.accent, errorBuilder: (context, error, stackTrace) => const Icon(Icons.star_rounded, color: AppColors.accent, size: 13)),
                            const SizedBox(width: 3),
                            Text(
                              movie.ratingText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Text(
              movie.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Image.asset('assets/icons/release year.png', width: 11, height: 11, color: AppColors.primary, errorBuilder: (context, error, stackTrace) => const Icon(Icons.calendar_today_rounded, size: 11, color: AppColors.primary)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _formatReleaseDate(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: AppColors.surfaceLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.movie_outlined,
        color: AppColors.textSecondary,
        size: 40,
      ),
    );
  }
}

class _MovieCard extends StatelessWidget {
  final Movie movie;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _MovieCard({
    required this.movie,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: movie.hasPoster
                          ? Image.network(
                              movie.poster!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _posterFallback(),
                            )
                          : _posterFallback(),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onFavorite,
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: isFavorite
                              ? const Icon(Icons.favorite_rounded, color: AppColors.error, size: 18)
                              : Image.asset(
                                  'assets/icons/heart.png',
                                  width: 18,
                                  height: 18,
                                  color: Colors.white,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.favorite_border_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (movie.rating != null)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Image.asset('assets/icons/star.png', width: 13, height: 13, color: AppColors.accent, errorBuilder: (context, error, stackTrace) => const Icon(Icons.star_rounded, color: AppColors.accent, size: 13)),
                            const SizedBox(width: 3),
                            Text(
                              movie.ratingText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            movie.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Image.asset('assets/icons/release year.png', width: 11, height: 11, color: AppColors.primary, errorBuilder: (context, error, stackTrace) => const Icon(Icons.calendar_today_rounded, size: 11, color: AppColors.primary)),
              const SizedBox(width: 4),
              Text(
                movie.year.isNotEmpty ? movie.year : 'Movie',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: AppColors.surfaceLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.movie_outlined,
        color: AppColors.textSecondary,
        size: 40,
      ),
    );
  }
}
