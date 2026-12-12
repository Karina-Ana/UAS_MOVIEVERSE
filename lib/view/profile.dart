import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../viewmodel/favorites_store.dart';
import '../viewmodel/language_store.dart';
import '../viewmodel/movie_review_store.dart';
import '../viewmodel/user_auth_store.dart';
import 'animated_popup.dart';
import 'app_colors.dart';
import 'login.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback? onOpenFavorites;
  const ProfilePage({super.key, this.onOpenFavorites});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _isEditingUsername = false;
  bool _isChangingPassword = false;
  bool _isOldObscured = true;
  bool _isNewObscured = true;
  bool _isConfirmObscured = true;
  String? _selectedAvatarKey;

  final List<Map<String, String>> _avatarPresets = [
    {'name': 'Profile', 'icon': 'assets/icons/profil.png'},
    {'name': 'Page Profile', 'icon': 'assets/icons/page profil.png'},
    {'name': 'Filmstrip', 'icon': 'assets/logo/Movieverse Neon Filmstrip Logo.png'},
    {'name': 'Cast', 'icon': 'assets/icons/cast.png'},
    {'name': 'Director', 'icon': 'assets/icons/director.png'},
    {'name': 'Star', 'icon': 'assets/icons/star.png'},
  ];

  @override
  void initState() {
    super.initState();
    UserAuthStore.instance.addListener(_onUserChanged);
    FavoritesStore.instance.addListener(_onFavoritesChanged);
    MovieReviewStore.instance.addListener(_onReviewsChanged);
    LanguageStore.instance.addListener(_onLanguageChanged);
    _populateFields();
  }

  @override
  void dispose() {
    UserAuthStore.instance.removeListener(_onUserChanged);
    FavoritesStore.instance.removeListener(_onFavoritesChanged);
    MovieReviewStore.instance.removeListener(_onReviewsChanged);
    LanguageStore.instance.removeListener(_onLanguageChanged);
    _usernameController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onUserChanged() {
    if (mounted) {
      setState(() {
        _populateFields();
      });
    }
  }

  void _onFavoritesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onReviewsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _populateFields() {
    final user = UserAuthStore.instance.currentUser;
    if (user != null) {
      _usernameController.text = user.username;
      _selectedAvatarKey = user.avatarData;
    }
  }

  Future<void> _saveUsername() async {
    final lang = LanguageStore.instance;
    final newName = _usernameController.text.trim();
    if (newName.isEmpty) return;

    final error = await UserAuthStore.instance.updateProfile(newUsername: newName);
    if (!mounted) return;

    if (error != null) {
      AnimatedPopup.showInfo(context, title: 'Error', message: error);
    } else {
      setState(() {
        _isEditingUsername = false;
      });
      AnimatedPopup.showSuccess(
        context,
        title: lang.tr('my_profile'),
        message: lang.tr('edit_username'),
      );
    }
  }

  Future<void> _handleChangePassword() async {
    final lang = LanguageStore.instance;
    final oldPass = _oldPasswordController.text;
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (oldPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      AnimatedPopup.showInfo(
        context,
        title: lang.tr('account_info'),
        message: lang.tr('current_password'),
      );
      return;
    }

    if (newPass != confirmPass) {
      AnimatedPopup.showInfo(
        context,
        title: lang.tr('account_info'),
        message: lang.tr('confirm_new_password'),
      );
      return;
    }

    final error = await UserAuthStore.instance.changePassword(
      oldPassword: oldPass,
      newPassword: newPass,
    );

    if (!mounted) return;

    if (error != null) {
      AnimatedPopup.showInfo(context, title: 'Error', message: error);
    } else {
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {
        _isChangingPassword = false;
      });
      AnimatedPopup.showSuccess(
        context,
        title: lang.tr('change_password'),
        message: lang.tr('change_password'),
      );
    }
  }

  Future<void> _pickImageFromSource(ImageSource source) async {
    final lang = LanguageStore.instance;
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image == null) return;
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);

      await UserAuthStore.instance.updateProfile(
        newUsername: UserAuthStore.instance.currentUser?.username ?? 'User',
        newAvatarData: base64String,
      );

      if (!mounted) return;
      Navigator.pop(context);
      AnimatedPopup.showSuccess(
        context,
        title: lang.tr('choose_profile_picture'),
        message: lang.tr('my_profile'),
      );
    } catch (_) {
      if (!mounted) return;
      AnimatedPopup.showInfo(
        context,
        title: 'Error',
        message: 'Failed to select image.',
      );
    }
  }

  Future<void> _selectAvatarPreset(String iconPath) async {
    final lang = LanguageStore.instance;
    await UserAuthStore.instance.updateProfile(
      newUsername: UserAuthStore.instance.currentUser?.username ?? 'User',
      newAvatarData: iconPath,
    );
    if (!mounted) return;
    Navigator.pop(context);
    AnimatedPopup.showSuccess(
      context,
      title: lang.tr('choose_profile_picture'),
      message: lang.tr('my_profile'),
    );
  }

  void _showAvatarPickerModal() {
    final lang = LanguageStore.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr('choose_profile_picture'),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _pickImageFromSource(ImageSource.camera),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.camera_alt_rounded, size: 20),
                      label: Text(lang.tr('camera')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _pickImageFromSource(ImageSource.gallery),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.photo_library_rounded, size: 20),
                      label: Text(lang.tr('gallery')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                lang.tr('or_choose_preset'),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: _avatarPresets.map((preset) {
                  final path = preset['icon']!;
                  final isSelected = _selectedAvatarKey == path;
                  return GestureDetector(
                    onTap: () => _selectAvatarPreset(path),
                    child: Container(
                      width: 58,
                      height: 58,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.divider,
                          width: isSelected ? 3 : 1.5,
                        ),
                      ),
                      child: Image.asset(
                        path,
                        fit: BoxFit.contain,
                        color: path.contains('Logo') ? null : AppColors.surface,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.person_rounded,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showLanguagePickerModal() {
    final lang = LanguageStore.instance;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final allLangs = lang.availableLanguages;

        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr('select_language'),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: allLangs.length,
                  separatorBuilder: (context, index) => const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (context, index) {
                    final option = allLangs[index];
                    final isSelected = lang.currentLanguageCode == option.code;
                    return ListTile(
                      onTap: () {
                        lang.setLanguageCode(option.code);
                        Navigator.pop(context);
                        AnimatedPopup.showSuccess(
                          context,
                          title: lang.tr('language_settings'),
                          message: option.name,
                        );
                      },
                      leading: Text(option.flag, style: const TextStyle(fontSize: 22)),
                      title: Text(
                        option.name,
                        style: TextStyle(
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                          : null,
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

  Future<void> _handleLogout() async {
    final lang = LanguageStore.instance;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(lang.tr('confirm_logout_title'), style: const TextStyle(color: AppColors.textPrimary)),
        content: Text(lang.tr('confirm_logout_msg'), style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(lang.tr('cancel'), style: const TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(lang.tr('log_out_account'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await UserAuthStore.instance.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  Widget _buildAvatarImage(String? avatarData) {
    if (avatarData != null && avatarData.isNotEmpty) {
      if (avatarData.startsWith('assets/')) {
        return Image.asset(
          avatarData,
          fit: BoxFit.contain,
          color: avatarData.contains('Logo') ? null : AppColors.surface,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.person_rounded,
            color: AppColors.surface,
            size: 52,
          ),
        );
      } else {
        try {
          final bytes = base64Decode(avatarData);
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.person_rounded,
              color: AppColors.surface,
              size: 52,
            ),
          );
        } catch (_) {}
      }
    }

    return Image.asset(
      'assets/icons/profil.png',
      color: AppColors.surface,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.person_rounded,
        color: AppColors.surface,
        size: 52,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageStore.instance;
    final user = UserAuthStore.instance.currentUser;
    final favoriteCount = FavoritesStore.instance.movies.length;
    final userReviews = MovieReviewStore.instance.getUserReviews(user?.email ?? '');
    final avatarData = user?.avatarData;

    final currentLangOpt = lang.availableLanguages.firstWhere(
      (l) => l.code == lang.currentLanguageCode,
      orElse: () => LanguageStore.defaultOptions.first,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 95),
          children: [
            Text(
              lang.tr('account_settings'),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 20),

            // Profile Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: _buildAvatarImage(avatarData),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: InkWell(
                          onTap: _showAvatarPickerModal,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black, width: 1.5),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.black,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.username ?? 'Movieverse User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            lang.tr('active_member'),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick Stats Row
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: widget.onOpenFavorites,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Image.asset('assets/icons/heart.png', width: 20, height: 20, color: AppColors.error),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.tr('tab_favorite'),
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                  ),
                                  Text(
                                    '$favoriteCount',
                                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Image.asset('assets/icons/star.png', width: 20, height: 20, color: AppColors.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr('user_reviews'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              ),
                              Text(
                                '${userReviews.length}',
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Settings Group 1: ACCOUNT
            _buildGroupTitle(lang.tr('account_info')),
            const SizedBox(height: 8),
            _buildSettingsContainer(
              children: [
                _buildSectionCard(
                  title: lang.tr('edit_username'),
                  icon: Icons.edit_outlined,
                  child: Column(
                    children: [
                      if (!_isEditingUsername) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              user?.username ?? '',
                              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _isEditingUsername = true),
                              child: Text(lang.tr('edit'), style: const TextStyle(color: AppColors.primary)),
                            ),
                          ],
                        ),
                      ] else ...[
                        TextField(
                          controller: _usernameController,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: lang.tr('new_username'),
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => setState(() => _isEditingUsername = false),
                              child: Text(lang.tr('cancel'), style: const TextStyle(color: AppColors.textSecondary)),
                            ),
                            ElevatedButton(
                              onPressed: _saveUsername,
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                              child: Text(lang.tr('save'), style: const TextStyle(color: Colors.black)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),
                _buildSectionCard(
                  title: lang.tr('change_password'),
                  icon: Icons.lock_reset_rounded,
                  child: Column(
                    children: [
                      if (!_isChangingPassword) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('••••••••', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, letterSpacing: 2.0)),
                            TextButton(
                              onPressed: () => setState(() => _isChangingPassword = true),
                              child: Text(lang.tr('change_password'), style: const TextStyle(color: AppColors.primary)),
                            ),
                          ],
                        ),
                      ] else ...[
                        _buildPasswordField(
                          controller: _oldPasswordController,
                          hint: lang.tr('current_password'),
                          isObscured: _isOldObscured,
                          onToggle: () => setState(() => _isOldObscured = !_isOldObscured),
                        ),
                        const SizedBox(height: 10),
                        _buildPasswordField(
                          controller: _newPasswordController,
                          hint: lang.tr('new_password'),
                          isObscured: _isNewObscured,
                          onToggle: () => setState(() => _isNewObscured = !_isNewObscured),
                        ),
                        const SizedBox(height: 10),
                        _buildPasswordField(
                          controller: _confirmPasswordController,
                          hint: lang.tr('confirm_new_password'),
                          isObscured: _isConfirmObscured,
                          onToggle: () => setState(() => _isConfirmObscured = !_isConfirmObscured),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                _oldPasswordController.clear();
                                _newPasswordController.clear();
                                _confirmPasswordController.clear();
                                setState(() => _isChangingPassword = false);
                              },
                              child: Text(lang.tr('cancel'), style: const TextStyle(color: AppColors.textSecondary)),
                            ),
                            ElevatedButton(
                              onPressed: _handleChangePassword,
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                              child: Text(lang.tr('save'), style: const TextStyle(color: Colors.black)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Settings Group 2: PREFERENCES
            _buildGroupTitle(lang.tr('app_preferences')),
            const SizedBox(height: 8),
            _buildSettingsContainer(
              children: [
                // Language Settings Tile
                _buildSectionCard(
                  title: lang.tr('language_settings'),
                  icon: Icons.language_rounded,
                  child: InkWell(
                    onTap: _showLanguagePickerModal,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(currentLangOpt.flag, style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 10),
                              Text(
                                currentLangOpt.name,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.primary, size: 14),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Settings Group 3: ACTIVITY HISTORY
            _buildGroupTitle(lang.tr('my_reviews_history')),
            const SizedBox(height: 8),
            if (userReviews.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Center(
                  child: Text(
                    lang.tr('no_reviews_yet'),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...userReviews.map((rev) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.movie_rounded, color: AppColors.primary, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    rev.movieTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: lang.tr('delete'),
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                            onPressed: () => _deleteReview(rev.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Row(
                            children: List.generate(5, (idx) {
                              return Icon(
                                rev.rating >= (idx + 1) ? Icons.star_rounded : Icons.star_border_rounded,
                                color: AppColors.accent,
                                size: 16,
                              );
                            }),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            rev.rating.toStringAsFixed(1),
                            style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        rev.comment,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                );
              }),

            const SizedBox(height: 28),

            // Settings Group 4: LOGOUT
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _handleLogout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error.withValues(alpha: 0.15),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                label: Text(
                  lang.tr('log_out_account'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _buildSettingsContainer({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool isObscured,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: isObscured,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        suffixIcon: IconButton(
          icon: Icon(
            isObscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: AppColors.textSecondary,
            size: 18,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}
