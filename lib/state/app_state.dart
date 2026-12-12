import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anycook/models/recipe.dart';
import 'package:anycook/data/sample_recipes.dart';

class AppState extends ChangeNotifier {
  // ── Existing fields (unchanged API) ──────────────────────────────────────
  bool isLoggedIn = false;
  List<String> appliances = [];
  List<String> pantryIngredients = [];

  // ── Auth / identity ──────────────────────────────────────────────────────
  String _username = 'Guest';
  String get username => _username;

  // ⚠️  LOCAL-ONLY MOCK — plaintext password stored purely for the
  //     change-password UI demo.  When a real backend is built, replace this
  //     with proper hashed/server-side auth.  NEVER ship plaintext passwords.
  String _password = '';
  String get password => _password;

  String _email = ''; // captured at sign-up; never displayed elsewhere
  String get email => _email;

  // ── User-uploaded recipes ────────────────────────────────────────────────
  final List<Recipe> _userRecipes = [];
  List<Recipe> get userRecipes => List.unmodifiable(_userRecipes);

  /// Combined view: sample data + anything the user uploaded this session.
  List<Recipe> get allRecipes => [...sampleRecipes, ..._userRecipes];

  void addUserRecipe(Recipe recipe) {
    _userRecipes.add(recipe);
    _chefScore += 50; // gamification: uploading a recipe earns points
    // Backend needed: persist recipe to database
    notifyListeners();
  }

  // ── Preferences ──────────────────────────────────────────────────────────
  MeasurementUnit _measurementUnit = MeasurementUnit.metric;
  MeasurementUnit get measurementUnit => _measurementUnit;
  void setMeasurementUnit(MeasurementUnit unit) {
    _measurementUnit = unit;
    notifyListeners();
  }

  bool _hideUnmakeableRecipes = false;
  bool get hideUnmakeableRecipes => _hideUnmakeableRecipes;
  void setHideUnmakeableRecipes(bool value) {
    _hideUnmakeableRecipes = value;
    notifyListeners();
  }

  // ── Search history ───────────────────────────────────────────────────────
  final List<String> _searchHistory = [];
  List<String> get searchHistory => List.unmodifiable(_searchHistory);

  void addSearchTerm(String term) {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return;
    _searchHistory.remove(trimmed); // deduplicate
    _searchHistory.insert(0, trimmed); // most recent first
    if (_searchHistory.length > 10) _searchHistory.removeLast();
    notifyListeners();
  }

  void clearSearchHistory() {
    _searchHistory.clear();
    notifyListeners();
  }

  // ── Gamification ─────────────────────────────────────────────────────────
  int _chefScore = 0;
  int get chefScore => _chefScore;
  ChefRank get chefRank => chefRankFromScore(_chefScore);

  // ── Profile ──────────────────────────────────────────────────────────────
  String _bio = '';
  String get bio => _bio;

  String _location = '';
  String get location => _location;

  String? _profilePhotoUrl;
  String? get profilePhotoUrl => _profilePhotoUrl;

  void clearProfilePhoto() {
    if (_profilePhotoUrl == null) return;
    _profilePhotoUrl = null;
    notifyListeners();
  }

  void updateProfile({String? bio, String? location, String? photoUrl}) {
    if (bio != null) _bio = bio;
    if (location != null) _location = location;
    if (photoUrl != null) _profilePhotoUrl = photoUrl;
    // Backend needed: persist profile to database
    notifyListeners();
  }

  // ── Pantry helpers (were missing) ────────────────────────────────────────
  void addIngredient(String ingredient) {
    final trimmed = ingredient.trim();
    if (trimmed.isEmpty || pantryIngredients.contains(trimmed)) return;
    pantryIngredients.add(trimmed);
    notifyListeners();
  }

  void removeIngredient(String ingredient) {
    pantryIngredients.remove(ingredient);
    notifyListeners();
  }

  // ── Auth methods ─────────────────────────────────────────────────────────

  /// Existing login — now also stores username.
  void logIn({String username = 'User'}) {
    _hasEntered = true;
    isLoggedIn = true;
    _username = username;
    notifyListeners();
  }

  /// Existing guest/skip — unchanged semantics.
  void skipLogin() {
    _hasEntered = true;
    isLoggedIn = false;
    _username = 'Guest';
    notifyListeners();
  }

  /// Login with credentials (local-only mock — no real auth).
  void loginWithUsername(String username, String password) {
    _hasEntered = true;
    // ⚠️  LOCAL-ONLY MOCK — see password field note above.
    _username = username;
    _password = password;
    isLoggedIn = true;
    // Backend needed: validate credentials against server
    notifyListeners();
  }

  /// Sign-up (local-only mock).
  void signup(String username, String password, String email) {
    _hasEntered = true;
    _username = username;
    _password = password; // ⚠️  LOCAL-ONLY MOCK
    _email = email;
    isLoggedIn = true;
    // Backend needed: create account on server, send verification email
    notifyListeners();
  }

  /// Change password (local-only mock validation).
  /// Returns true if old password matched and was changed, false otherwise.
  bool changePassword(String oldPassword, String newPassword) {
    // ⚠️  LOCAL-ONLY MOCK — real implementation needs server-side hashing.
    // Passwords are never saved to the device, so after a restart there is
    // nothing to compare against: accept the change in that case.
    if (_password.isNotEmpty && oldPassword != _password) return false;
    _password = newPassword;
    // Backend needed: update password hash on server
    notifyListeners();
    return true;
  }

  /// Log out — resets everything back to guest state.
  void logout() {
    isLoggedIn = false;
    _username = 'Guest';
    _password = '';
    _email = '';
    appliances = [];
    pantryIngredients = [];
    _userRecipes.clear();
    _measurementUnit = MeasurementUnit.metric;
    _hideUnmakeableRecipes = false;
    _searchHistory.clear();
    _chefScore = 0;
    _bio = '';
    _location = '';
    _profilePhotoUrl = null;
    _hasEntered = false;
    _onboarded = false;
    _shoppingList.clear();
    _savedRecipes.clear();
    _draft = null;
    // Comments and the day/night choice are kept: they belong to the device.
    notifyListeners();
  }

  // ── Existing ─────────────────────────────────────────────────────────────
  void setAppliances(List<String> selected) {
    appliances = selected;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Day / night mode
  // ════════════════════════════════════════════════════════════════════════
  bool _darkMode = false;
  bool get darkMode => _darkMode;
  void toggleDarkMode() {
    _darkMode = !_darkMode;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Has the user got past the login screen (signed in or chose guest)?
  // Used to skip the login screen on the next visit.
  // ════════════════════════════════════════════════════════════════════════
  bool _hasEntered = false;
  bool get hasEntered => _hasEntered;
  void markEntered() {
    if (_hasEntered) return;
    _hasEntered = true;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Shopping list
  // ════════════════════════════════════════════════════════════════════════
  final List<ShoppingItem> _shoppingList = [];
  List<ShoppingItem> get shoppingList => List.unmodifiable(_shoppingList);

  /// Adds items that aren't already on the list. Returns how many were added.
  int addToShoppingList(List<String> names, {String? fromRecipe}) {
    var added = 0;
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final exists = _shoppingList.any((i) => i.name.toLowerCase() == name.toLowerCase() && !i.done);
      if (exists) continue;
      _shoppingList.add(ShoppingItem(name: _capitalise(name), fromRecipe: fromRecipe));
      added++;
    }
    if (added > 0) notifyListeners();
    return added;
  }

  void toggleShoppingItem(ShoppingItem item) {
    item.done = !item.done;
    notifyListeners();
  }

  void removeShoppingItem(ShoppingItem item) {
    _shoppingList.remove(item);
    notifyListeners();
  }

  /// Moves everything ticked off into the pantry and removes it from the list.
  int moveDoneToPantry() {
    final done = _shoppingList.where((i) => i.done).toList();
    for (final item in done) {
      if (!pantryIngredients.any((p) => p.toLowerCase() == item.name.toLowerCase())) {
        pantryIngredients.add(item.name);
      }
      _shoppingList.remove(item);
    }
    if (done.isNotEmpty) notifyListeners();
    return done.length;
  }

  void clearShoppingList() {
    _shoppingList.clear();
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Saved recipes (the heart button) — stored by recipe name
  // ════════════════════════════════════════════════════════════════════════
  final Set<String> _savedRecipes = {};
  bool isSaved(Recipe r) => _savedRecipes.contains(r.name);
  List<Recipe> get savedRecipes => allRecipes.where((r) => _savedRecipes.contains(r.name)).toList();
  void toggleSaved(Recipe r) {
    if (!_savedRecipes.remove(r.name)) _savedRecipes.add(r.name);
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Upload draft (one at a time)
  // ════════════════════════════════════════════════════════════════════════
  Map<String, dynamic>? _draft;
  Map<String, dynamic>? get draft => _draft;
  void saveDraft(Map<String, dynamic> data) {
    _draft = data;
    notifyListeners();
  }

  void clearDraft() {
    if (_draft == null) return;
    _draft = null;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Comments — kept on this device until there's a backend
  // ════════════════════════════════════════════════════════════════════════
  final Map<String, List<RecipeComment>> _comments = {};
  List<RecipeComment> commentsFor(Recipe r) => List.unmodifiable(_comments[r.name] ?? const []);
  void addComment(Recipe r, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    (_comments[r.name] ??= []).add(RecipeComment(author: _username, text: t, time: DateTime.now()));
    // Backend needed: post the comment to the server
    notifyListeners();
  }

  void deleteComment(Recipe r, RecipeComment c) {
    _comments[r.name]?.remove(c);
    notifyListeners();
  }


  // ════════════════════════════════════════════════════════════════════════
  // First-time setup (appliances → pantry → matches)
  // ════════════════════════════════════════════════════════════════════════
  bool _onboarded = false;
  bool get onboarded => _onboarded;
  void markOnboarded() {
    if (_onboarded) return;
    _onboarded = true;
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Editing and deleting your own recipes
  // ════════════════════════════════════════════════════════════════════════
  bool isMine(Recipe r) => _userRecipes.any((u) => u.name == r.name);

  /// True if another recipe (not [except]) already uses this name.
  bool nameTaken(String name, {String? except}) {
    final n = name.trim().toLowerCase();
    return allRecipes.any((r) => r.name.toLowerCase() == n && r.name != except);
  }

  /// Replaces your recipe called [oldName]. Saved hearts, comments and your
  /// rating follow the recipe if its name changes.
  void updateUserRecipe(String oldName, Recipe updated) {
    final i = _userRecipes.indexWhere((r) => r.name == oldName);
    if (i == -1) return;
    _userRecipes[i] = updated;
    if (oldName != updated.name) {
      if (_savedRecipes.remove(oldName)) _savedRecipes.add(updated.name);
      final c = _comments.remove(oldName);
      if (c != null) _comments[updated.name] = c;
      final r = _myRatings.remove(oldName);
      if (r != null) _myRatings[updated.name] = r;
    }
    // Backend needed: update the recipe on the server
    notifyListeners();
  }

  void deleteUserRecipe(Recipe r) {
    final before = _userRecipes.length;
    _userRecipes.removeWhere((u) => u.name == r.name);
    if (_userRecipes.length == before) return;
    _savedRecipes.remove(r.name);
    _comments.remove(r.name);
    _myRatings.remove(r.name);
    _chefScore = _chefScore >= 50 ? _chefScore - 50 : 0; // take back the upload points
    // Backend needed: delete the recipe on the server
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════════════
  // Star ratings — your own rating, blended into the recipe's average
  // ════════════════════════════════════════════════════════════════════════
  final Map<String, int> _myRatings = {};
  int? myRating(Recipe r) => _myRatings[r.name];

  void rate(Recipe r, int stars) {
    final v = stars < 1 ? 1 : (stars > 5 ? 5 : stars);
    if (_myRatings[r.name] == v) return;
    _myRatings[r.name] = v;
    // Backend needed: send the rating to the server
    notifyListeners();
  }

  void clearRating(Recipe r) {
    if (_myRatings.remove(r.name) != null) notifyListeners();
  }

  /// Average including your own rating (0 = nobody has rated it yet).
  double ratingFor(Recipe r) {
    final mine = _myRatings[r.name];
    if (mine == null) return r.rating;
    return (r.rating * r.ratingCount + mine) / (r.ratingCount + 1);
  }

  int ratingCountFor(Recipe r) => r.ratingCount + (_myRatings.containsKey(r.name) ? 1 : 0);

  // ════════════════════════════════════════════════════════════════════════
  // Saving to the device
  //
  // Every change calls notifyListeners(), so we save shortly after each one
  // (batched, so typing in a field doesn't write on every key press).
  // Passwords are deliberately NOT saved.
  // ════════════════════════════════════════════════════════════════════════
  static const _storageKey = 'anycook_state_v1';
  Timer? _saveTimer;
  bool _loading = false;

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (_loading) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _toJson() => {
        'isLoggedIn': isLoggedIn,
        'hasEntered': _hasEntered,
        'username': _username,
        'email': _email,
        'appliances': appliances,
        'pantry': pantryIngredients,
        'userRecipes': _userRecipes.map((r) => r.toJson()).toList(),
        'measurementUnit': _measurementUnit.name,
        'hideUnmakeable': _hideUnmakeableRecipes,
        'searchHistory': _searchHistory,
        'chefScore': _chefScore,
        'bio': _bio,
        'location': _location,
        'profilePhotoUrl': _profilePhotoUrl,
        'darkMode': _darkMode,
        'shoppingList': _shoppingList.map((i) => i.toJson()).toList(),
        'savedRecipes': _savedRecipes.toList(),
        'draft': _draft,
        'onboarded': _onboarded,
        'myRatings': _myRatings,
        'comments': _comments.map((k, v) => MapEntry(k, v.map((c) => c.toJson()).toList())),
      };

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_toJson()));
    } catch (e) {
      debugPrint('AnyCook: could not save state: $e');
    }
  }

  /// Loads what was saved last time. Call once at startup, before runApp.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _loading = true;

      List<String> strings(Object? v) => (v as List?)?.map((e) => e.toString()).toList() ?? <String>[];
      List<Map<String, dynamic>> maps(Object? v) =>
          (v as List?)?.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList() ?? [];

      isLoggedIn = j['isLoggedIn'] as bool? ?? false;
      _hasEntered = j['hasEntered'] as bool? ?? false;
      _username = j['username'] as String? ?? 'Guest';
      _email = j['email'] as String? ?? '';
      appliances = strings(j['appliances']);
      pantryIngredients = strings(j['pantry']);
      _userRecipes
        ..clear()
        ..addAll(maps(j['userRecipes']).map(recipeFromJson));
      _measurementUnit = MeasurementUnit.values.firstWhere(
        (u) => u.name == j['measurementUnit'],
        orElse: () => MeasurementUnit.metric,
      );
      _hideUnmakeableRecipes = j['hideUnmakeable'] as bool? ?? false;
      _searchHistory
        ..clear()
        ..addAll(strings(j['searchHistory']));
      _chefScore = (j['chefScore'] as num?)?.toInt() ?? 0;
      _bio = j['bio'] as String? ?? '';
      _location = j['location'] as String? ?? '';
      _profilePhotoUrl = j['profilePhotoUrl'] as String?;
      _darkMode = j['darkMode'] as bool? ?? false;
      _shoppingList
        ..clear()
        ..addAll(maps(j['shoppingList']).map(ShoppingItem.fromJson));
      _savedRecipes
        ..clear()
        ..addAll(strings(j['savedRecipes']));
      // People who set up their kitchen before this screen existed skip it.
      _onboarded = j['onboarded'] as bool? ?? (appliances.isNotEmpty || pantryIngredients.isNotEmpty);
      _myRatings.clear();
      final mr = j['myRatings'];
      if (mr is Map) {
        mr.forEach((k, v) {
          if (v is num) {
            final n = v.toInt();
            _myRatings[k.toString()] = n < 1 ? 1 : (n > 5 ? 5 : n);
          }
        });
      }
      final d = j['draft'];
      _draft = d is Map ? Map<String, dynamic>.from(d) : null;
      _comments.clear();
      final c = j['comments'];
      if (c is Map) {
        c.forEach((key, value) {
          _comments[key.toString()] = maps(value).map(RecipeComment.fromJson).toList();
        });
      }
    } catch (e) {
      debugPrint('AnyCook: saved data could not be read, starting fresh: $e');
    } finally {
      _loading = false;
    }
  }

  static String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class ShoppingItem {
  final String name;
  final String? fromRecipe;
  bool done;

  ShoppingItem({required this.name, this.fromRecipe, this.done = false});

  Map<String, dynamic> toJson() => {'name': name, 'fromRecipe': fromRecipe, 'done': done};

  static ShoppingItem fromJson(Map<String, dynamic> j) => ShoppingItem(
        name: j['name'] as String? ?? '',
        fromRecipe: j['fromRecipe'] as String?,
        done: j['done'] as bool? ?? false,
      );
}

class RecipeComment {
  final String author;
  final String text;
  final DateTime time;

  const RecipeComment({required this.author, required this.text, required this.time});

  Map<String, dynamic> toJson() => {'author': author, 'text': text, 'time': time.toIso8601String()};

  static RecipeComment fromJson(Map<String, dynamic> j) => RecipeComment(
        author: j['author'] as String? ?? 'Someone',
        text: j['text'] as String? ?? '',
        time: DateTime.tryParse(j['time'] as String? ?? '') ?? DateTime.now(),
      );
}
