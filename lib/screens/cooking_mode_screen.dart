import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:anycook/models/recipe.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

/// Step-by-step cooking view: one big step at a time, swipe or use the
/// buttons (or ← → keys on a computer), with an optional timer per step.
class CookingModeScreen extends StatefulWidget {
  final Recipe recipe;
  const CookingModeScreen({super.key, required this.recipe});

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  final _pages = PageController();
  int _index = 0;

  // Timer
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  Duration _set = Duration.zero;
  bool _ringing = false;

  List<RecipeStep> get _steps => widget.recipe.steps;
  int get _count => _steps.length + 1; // last page = "done"

  @override
  void dispose() {
    _ticker?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0 || i >= _count) return;
    _pages.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  // ── Timer ────────────────────────────────────────────────────────────────
  void _setTimer(Duration d) {
    _ticker?.cancel();
    setState(() {
      _set = d;
      _remaining = d;
      _ringing = false;
    });
    _start();
  }

  void _start() {
    if (_remaining <= Duration.zero) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _remaining -= const Duration(seconds: 1));
      if (_remaining <= Duration.zero) {
        t.cancel();
        setState(() {
          _remaining = Duration.zero;
          _ringing = true;
        });
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Time's up!"), duration: Duration(seconds: 4)),
        );
      }
    });
    setState(() {});
  }

  void _pause() {
    _ticker?.cancel();
    setState(() => _ticker = null);
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      _ticker = null;
      _remaining = Duration.zero;
      _set = Duration.zero;
      _ringing = false;
    });
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  // ── Ingredients sheet ────────────────────────────────────────────────────
  void _showIngredients(AppState s) {
    final have = s.pantryIngredients.map((p) => p.toLowerCase().trim()).toSet();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              Text('Ingredients', style: AppTheme.display(size: 24)),
              const SizedBox(height: 8),
              if (widget.recipe.ingredientDetails.isNotEmpty)
                for (final i in widget.recipe.ingredientDetails)
                  Builder(builder: (_) {
                    final c = i.convertedTo(s.measurementUnit);
                    final amt = c.amount % 1 == 0 ? c.amount.toInt().toString() : c.amount.toStringAsFixed(1);
                    final ok = have.contains(i.name.toLowerCase().trim());
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: ok ? AppColors.greenInk : AppColors.dash),
                      title: Text(i.name[0].toUpperCase() + i.name.substring(1)),
                      trailing: Text('$amt ${c.unit}', style: TextStyle(color: AppColors.muted)),
                    );
                  })
              else
                for (final n in widget.recipe.requiredIngredients)
                  ListTile(contentPadding: EdgeInsets.zero, title: Text(n)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final wide = isWide(context);
    final onDone = _index >= _steps.length;
    final timerActive = _set > Duration.zero;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(wide ? 24 : 8, 8, wide ? 24 : 12, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Leave cooking mode',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Cooking mode', dot: true),
                Text(widget.recipe.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(size: 20, weight: FontWeight.w500)),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => _showIngredients(s),
            icon: const Icon(Icons.list_alt_rounded, size: 18),
            label: Text(wide ? 'Ingredients' : 'List'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 14)),
          ),
        ],
      ),
    );

    // Segmented progress bar
    final progress = Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 18, vertical: 14),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => _go(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: i <= _index ? AppColors.accent : AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final pages = PageView.builder(
      controller: _pages,
      itemCount: _count,
      onPageChanged: (i) => setState(() => _index = i),
      itemBuilder: (context, i) {
        if (i >= _steps.length) return _DonePage(recipe: widget.recipe);
        final step = _steps[i];
        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step ${i + 1} of ${_steps.length}',
                    style: AppTheme.eyebrow(color: AppColors.accent),
                  ),
                  const SizedBox(height: 14),
                  Text(step.title,
                      style: AppTheme.display(size: wide ? 52 : 34, weight: FontWeight.w300, height: 1.08)),
                  if (step.description.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(step.description,
                        style: TextStyle(fontSize: wide ? 22 : 19, height: 1.55, color: AppColors.muted)),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

    final timer = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ringing ? AppColors.accentSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _ringing ? AppColors.accent : AppColors.line, width: _ringing ? 2 : 1),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_outlined, color: _ringing ? AppColors.accent : AppColors.muted),
              const SizedBox(width: 10),
              Text(
                timerActive || _ringing ? _fmt(_remaining) : 'Timer',
                style: AppTheme.display(
                  size: timerActive ? 30 : 20,
                  weight: FontWeight.w400,
                  color: _ringing ? AppColors.accent : AppColors.ink,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          if (!timerActive)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [1, 5, 10, 15, 30])
                  FilterPill(label: '$m min', selected: false, onTap: () => _setTimer(Duration(minutes: m))),
              ],
            )
          else
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _setTimer(_remaining + const Duration(minutes: 1)),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  child: const Text('+1 min'),
                ),
                if (!_ringing)
                  FilledButton(
                    onPressed: _ticker == null ? _start : _pause,
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                    child: Text(_ticker == null ? 'Resume' : 'Pause'),
                  ),
                TextButton(onPressed: _reset, child: Text(_ringing ? 'Done' : 'Reset')),
              ],
            ),
        ],
      ),
    );

    final nav = Row(
      children: [
        OutlinedButton.icon(
          onPressed: _index == 0 ? null : () => _go(_index - 1),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('Back'),
        ),
        const Spacer(),
        FilledButton.icon(
          onPressed: onDone ? () => Navigator.maybePop(context) : () => _go(_index + 1),
          icon: Icon(onDone ? Icons.check_rounded : Icons.arrow_forward_rounded, size: 18),
          iconAlignment: IconAlignment.end,
          label: Text(onDone ? 'Finish' : (_index == _steps.length - 1 ? 'Last step done' : 'Next step')),
        ),
      ],
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(_index + 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(_index - 1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: Column(
              children: [
                header,
                if (_steps.isNotEmpty) progress,
                Expanded(
                  child: _steps.isEmpty
                      ? Center(
                          child: Text('This recipe has no steps yet.', style: TextStyle(color: AppColors.muted)),
                        )
                      : pages,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 8, wide ? 32 : 16, wide ? 24 : 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!onDone && _steps.isNotEmpty) ...[timer, const SizedBox(height: 14)],
                          nav,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonePage extends StatelessWidget {
  final Recipe recipe;
  const _DonePage({required this.recipe});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final saved = s.isSaved(recipe);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: AppColors.greenBg, shape: BoxShape.circle),
              child: Icon(Icons.restaurant_rounded, size: 40, color: AppColors.greenInk),
            ),
            const SizedBox(height: 20),
            Text('Dinner is served', style: AppTheme.display(size: 40, weight: FontWeight.w300), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('You cooked ${recipe.name}. Enjoy!',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: AppColors.muted)),
            const SizedBox(height: 22),
            Text(s.myRating(recipe) == null ? 'How was it?' : 'Thanks for rating!',
                style: TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 6),
            StarRating(value: s.myRating(recipe) ?? 0, size: 36, onChanged: (v) => s.rate(recipe, v)),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => s.toggleSaved(recipe),
              icon: Icon(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: saved ? AppColors.redInk : AppColors.ink, size: 18),
              label: Text(saved ? 'Saved to your recipes' : 'Save this recipe'),
            ),
          ],
        ),
      ),
    );
  }
}
