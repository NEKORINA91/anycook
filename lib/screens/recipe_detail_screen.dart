import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:anycook/models/recipe.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';
import 'package:anycook/widgets/photos.dart';
import 'package:anycook/screens/cooking_mode_screen.dart';
import 'package:anycook/screens/shopping_list_screen.dart';
import 'package:anycook/screens/recipe_upload_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int _currentPhoto = 0;
  final _methodKey = GlobalKey();
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _share(Recipe r) {
    final lines = <String>[
      '🍳 ${r.name} — ${r.timeMinutes} min'
          '${r.requiredAppliances.isEmpty ? '' : ' · ${r.requiredAppliances.join(', ')}'}',
      '',
      'Ingredients:',
      if (r.ingredientDetails.isNotEmpty)
        for (final i in r.ingredientDetails) '• ${i.amount % 1 == 0 ? i.amount.toInt() : i.amount} ${i.unit} ${i.name}'
      else
        for (final n in r.requiredIngredients) '• $n',
      if (r.steps.isNotEmpty) ...['', 'Steps:', for (var k = 0; k < r.steps.length; k++) '${k + 1}. ${r.steps[k].title}'],
      '',
      'Found on AnyCook — recipes that fit your kitchen.',
    ];
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recipe copied. Paste it into any chat or note.')),
    );
  }

  void _addMissing(AppState s, Recipe r, List<String> missing) {
    final added = s.addToShoppingList(missing, fromRecipe: r.name);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added == 0
            ? 'Those are already on your shopping list'
            : 'Added $added ${added == 1 ? 'item' : 'items'} to your shopping list'),
        action: SnackBarAction(
          label: 'View list',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ShoppingListScreen())),
        ),
      ),
    );
  }

  Future<void> _edit(Recipe r) async {
    final updated = await Navigator.push<Recipe>(
      context,
      MaterialPageRoute(builder: (_) => RecipeUploadScreen(editing: r)),
    );
    if (updated == null || !mounted) return;
    // Show the fresh version of the page.
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: updated)));
  }

  Future<void> _delete(AppState s, Recipe r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${r.name}?'),
        content: const Text('This removes the recipe, its comments and ratings from AnyCook. You can\'t undo it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: AppColors.redInk)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    s.deleteUserRecipe(r);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${r.name} deleted')));
  }

  void _postComment(AppState s, Recipe r) {
    if (_comment.text.trim().isEmpty) return;
    s.addComment(r, _comment.text);
    _comment.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final s = context.watch<AppState>();
    final wide = isWide(context);
    final pantry = s.pantryIngredients;
    final missing = missingFor(recipe, pantry);
    final comments = s.commentsFor(recipe);
    final missingAppliances = s.appliances.isEmpty
        ? <String>[]
        : recipe.requiredAppliances.where((a) => !s.appliances.contains(a)).toList();
    final rank = recipe.creatorName == s.username ? s.chefRank : ChefRank.sousChef; // placeholder for sample chefs
    final photoCount = recipe.photoUrls.isEmpty ? 1 : recipe.photoUrls.length;

    // ── Left: photo + thumbnails ───────────────────────────────────────────
    final gallery = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RecipePhoto(
          url: recipe.photoUrls.isEmpty ? null : recipe.photoUrls[_currentPhoto < recipe.photoUrls.length ? _currentPhoto : 0],
          seed: '${recipe.name}$_currentPhoto',
          height: wide ? 440 : 260,
          radius: 28,
          iconSize: wide ? 120 : 80,
        ),
        if (photoCount > 1) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < photoCount; i++)
                Semantics(
                  button: true,
                  label: 'Photo ${i + 1}',
                  selected: i == _currentPhoto,
                  child: GestureDetector(
                    onTap: () => setState(() => _currentPhoto = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: i == _currentPhoto ? AppColors.ink : Colors.transparent, width: 2),
                      ),
                      child: SizedBox(
                        width: 80,
                        height: 60,
                        child: RecipePhoto(url: recipe.photoUrls.isEmpty ? null : recipe.photoUrls[i], seed: '${recipe.name}$i', height: 60, radius: 12, iconSize: 22),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );

    // ── Right: title, chef, stats, actions ─────────────────────────────────
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (missingAppliances.isNotEmpty)
              Tag(label: 'Needs ${missingAppliances.join(', ').toLowerCase()}', bg: AppColors.redBg, ink: AppColors.redInk)
            else if (recipe.requiredAppliances.isNotEmpty)
              Tag(label: 'Works in your kitchen', bg: AppColors.greenBg, ink: AppColors.greenInk),
            if (pantry.isNotEmpty) TierBadge(recipe: recipe, pantry: pantry),
          ],
        ),
        const SizedBox(height: 16),
        Text(recipe.name, style: AppTheme.display(size: wide ? 60 : 38, weight: FontWeight.w300, height: 1.02)),
        const SizedBox(height: 18),
        Row(
          children: [
            Avatar(name: recipe.creatorName, size: 40),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.creatorName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                Text(rank.displayName, style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: _StatTile(label: 'Time', value: '${recipe.timeMinutes} min')),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: 'Rating',
                value: s.ratingCountFor(recipe) == 0 ? 'New' : '${s.ratingFor(recipe).toStringAsFixed(1)} ★',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: 'Appliance',
                value: recipe.requiredAppliances.isEmpty ? 'None' : recipe.requiredAppliances.first,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CookingModeScreen(recipe: recipe)),
              ),
              child: const Text('Start cooking'),
            ),
            _RoundIconButton(
              tooltip: s.isSaved(recipe) ? 'Remove from saved' : 'Save recipe',
              icon: s.isSaved(recipe) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: s.isSaved(recipe) ? AppColors.redInk : AppColors.ink,
              onTap: () => s.toggleSaved(recipe),
            ),
            _RoundIconButton(
              tooltip: 'Share',
              icon: Icons.ios_share_rounded,
              onTap: () => _share(recipe),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              s.myRating(recipe) == null ? 'Tried it? Rate it' : 'Your rating',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            StarRating(
              value: s.myRating(recipe) ?? 0,
              size: 28,
              onChanged: (v) => s.rate(recipe, v),
            ),
          ],
        ),
        if (s.isMine(recipe)) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _edit(recipe),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit recipe'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              TextButton.icon(
                onPressed: () => _delete(s, recipe),
                icon: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.redInk),
                label: Text('Delete', style: TextStyle(color: AppColors.redInk)),
              ),
            ],
          ),
        ],
      ],
    );

    // ── Ingredients card ────────────────────────────────────────────────────
    final haveSet = pantry.map((p) => p.toLowerCase().trim()).toSet();
    final List<({String name, String amount})> rows = recipe.ingredientDetails.isNotEmpty
        ? [
            for (final i in recipe.ingredientDetails)
              () {
                final c = i.convertedTo(s.measurementUnit);
                final amt = c.amount % 1 == 0 ? c.amount.toInt().toString() : c.amount.toStringAsFixed(1);
                return (name: i.name, amount: '$amt ${c.unit}');
              }(),
          ]
        : [for (final n in recipe.requiredIngredients) (name: n, amount: '')];

    final ingredients = SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Text('Ingredients', style: AppTheme.display(size: 26)),
              SegmentedPill(
                options: const ['Metric', 'Imperial'],
                selected: s.measurementUnit == MeasurementUnit.metric ? 0 : 1,
                onChanged: (i) => s.setMeasurementUnit(i == 0 ? MeasurementUnit.metric : MeasurementUnit.imperial),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final r in rows)
            _IngredientRow(
              name: _capitalise(r.name),
              amount: r.amount,
              have: pantry.isEmpty ? null : haveSet.contains(r.name.toLowerCase().trim()),
            ),
          if (pantry.isNotEmpty && missing.isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => _addMissing(s, recipe, missing),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.accentSoft,
                foregroundColor: AppColors.accentInk,
                minimumSize: const Size.fromHeight(46),
              ),
              child: Text('Add ${missing.length} missing to shopping list'),
            ),
          ],
          if (pantry.isEmpty) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => goToTab(context, NavTab.kitchen),
              child: const Text('Add your pantry to see what you have'),
            ),
          ],
        ],
      ),
    );

    // ── Method + comments ───────────────────────────────────────────────────
    final method = Column(
      key: _methodKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Method', style: AppTheme.display(size: 26)),
        const SizedBox(height: 8),
        if (recipe.steps.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No steps added yet.', style: TextStyle(color: AppColors.muted)),
          )
        else
          for (var i = 0; i < recipe.steps.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 52,
                    child: Text(
                      (i + 1).toString().padLeft(2, '0'),
                      style: AppTheme.display(size: 36, weight: FontWeight.w300, color: AppColors.accent, height: 1),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(recipe.steps[i].title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        if (recipe.steps[i].description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(recipe.steps[i].description,
                              style: TextStyle(fontSize: 15, height: 1.6, color: AppColors.muted)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 20),
        SectionCard(
          color: AppColors.stone,
          border: false,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                comments.isEmpty ? 'Comments' : 'Comments (${comments.length})',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              if (comments.isEmpty)
                Text('No comments yet. Cooked it? Tell ${recipe.creatorName} how it went.',
                    style: TextStyle(fontSize: 14, color: AppColors.muted))
              else
                for (final c in comments)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Avatar(name: c.author, size: 34),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.author} · ${_ago(c.time)}',
                                style: TextStyle(fontSize: 12, color: AppColors.muted),
                              ),
                              const SizedBox(height: 3),
                              Text(c.text, style: const TextStyle(fontSize: 15, height: 1.45)),
                            ],
                          ),
                        ),
                        if (c.author == s.username)
                          IconButton(
                            tooltip: 'Delete comment',
                            icon: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.muted),
                            onPressed: () => s.deleteComment(recipe, c),
                          ),
                      ],
                    ),
                  ),
              const SizedBox(height: 12),
              // Backend needed: comments are stored on this device until there's a server.
              TextField(
                controller: _comment,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(hintText: 'Mine came out fluffy, I swapped butter for oil'),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => _postComment(s, recipe),
                  child: const Text('Post comment'),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return AppShell(
      current: NavTab.none,
      body: PageWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: staggerIn(context, [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Back'),
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              ),
            ),
            const SizedBox(height: 12),
            SplitLayout(first: gallery, second: info, firstFlex: 11, secondFlex: 9, gap: 40),
            SizedBox(height: wide ? 48 : 32),
            SplitLayout(first: ingredients, second: method, firstFlex: 2, secondFlex: 3, gap: 40),
          ]),
        ),
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    if (d.inDays < 30) return '${d.inDays} d ago';
    return '${t.day}/${t.month}/${t.year}';
  }

  static String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.display(size: 20)),
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  final String name;
  final String amount;
  final bool? have; // null = pantry not set up

  const _IngredientRow({required this.name, required this.amount, required this.have});

  @override
  Widget build(BuildContext context) {
    final h = have;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: h == null ? AppColors.stone : (h ? AppColors.greenInk : AppColors.amberDot),
              shape: BoxShape.circle,
            ),
            child: h == null
                ? null
                : Icon(h ? Icons.check_rounded : Icons.add_rounded, size: 14, color: AppColors.surface,
                    semanticLabel: h ? 'You have this' : 'Missing'),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 15))),
          Text(amount, style: TextStyle(fontSize: 14, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? color;
  final VoidCallback onTap;

  const _RoundIconButton({required this.tooltip, required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, color: color ?? AppColors.ink, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: AppColors.surface,
        side: BorderSide(color: AppColors.lineStrong),
      ),
    );
  }
}
