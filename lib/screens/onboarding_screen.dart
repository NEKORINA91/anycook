import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/screens/discovery_screen.dart';
import 'package:anycook/screens/kitchen_setup_screen.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/theme/theme_reveal.dart';
import 'package:anycook/widgets/ui.dart';

/// Where to go after signing in / continuing as guest:
/// first-timers get the quick setup, everyone else goes straight home.
Widget homeAfterSignIn(AppState s) => s.onboarded ? DiscoveryScreen() : OnboardingScreen();

/// Three quick steps for new users: appliances → pantry → your matches.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  final _ingredient = TextEditingController();
  int _step = 0;

  static const _quickPantry = [
    'Eggs', 'Rice', 'Bread', 'Milk', 'Butter', 'Cheese', 'Flour', 'Sugar',
    'Onion', 'Garlic', 'Tomato', 'Potato', 'Chicken', 'Pasta', 'Oil',
  ];

  @override
  void dispose() {
    _pages.dispose();
    _ingredient.dispose();
    super.dispose();
  }

  void _go(int i) {
    FocusScope.of(context).unfocus();
    _pages.animateToPage(i, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  void _finish() {
    final s = context.read<AppState>();
    s.markOnboarded();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => DiscoveryScreen()),
      (_) => false,
    );
  }

  void _toggleAppliance(AppState s, String a) {
    final next = List<String>.from(s.appliances);
    if (next.contains(a)) {
      next.remove(a);
    } else {
      next.add(a);
    }
    s.setAppliances(next);
  }

  void _togglePantry(AppState s, String item) {
    final has = s.pantryIngredients.any((p) => p.toLowerCase() == item.toLowerCase());
    if (has) {
      s.removeIngredient(s.pantryIngredients.firstWhere((p) => p.toLowerCase() == item.toLowerCase()));
    } else {
      s.addIngredient(item);
    }
  }

  void _addTyped(AppState s) {
    final v = _ingredient.text.trim();
    if (v.isEmpty) return;
    s.addIngredient(v[0].toUpperCase() + v.substring(1));
    _ingredient.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final wide = isWide(context);

    final makeable = s.allRecipes.where((r) => s.appliances.isEmpty || r.hasRequiredAppliances(s.appliances)).toList();
    final ready = makeable.where((r) => missingFor(r, s.pantryIngredients).isEmpty).length;
    final close = makeable.where((r) {
      final m = missingFor(r, s.pantryIngredients).length;
      return m > 0 && m <= 2;
    }).length;

    Widget page({required String eyebrow, required String title, required String text, required Widget child}) {
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 22, vertical: 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: staggerIn(context, [
                Eyebrow(eyebrow, dot: true),
                const SizedBox(height: 12),
                Text(title, style: AppTheme.display(size: wide ? 52 : 34, weight: FontWeight.w300, height: 1.05)),
                const SizedBox(height: 12),
                Text(text, style: TextStyle(fontSize: 17, height: 1.55, color: AppColors.muted)),
                SizedBox(height: wide ? 32 : 24),
                child,
              ]),
            ),
          ),
        ),
      );
    }

    final step1 = page(
      eyebrow: 'Step 1 of 3',
      title: 'What do you cook with?',
      text: "Tap everything you have. We'll hide recipes that need things you don't own.",
      child: AutoGrid(
        minItemWidth: wide ? 160 : 140,
        gap: 12,
        children: [
          for (final a in kAllAppliances)
            ApplianceTile(
              name: a,
              icon: kApplianceIcons[a] ?? Icons.kitchen_outlined,
              selected: s.appliances.contains(a),
              onTap: () => _toggleAppliance(s, a),
            ),
        ],
      ),
    );

    final step2 = page(
      eyebrow: 'Step 2 of 3',
      title: "What's in your cupboard?",
      text: 'Tap the basics you have right now, or type anything else. You can change this any time in My kitchen.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _quickPantry)
                FilterPill(
                  label: item,
                  selected: s.pantryIngredients.any((p) => p.toLowerCase() == item.toLowerCase()),
                  onTap: () => _togglePantry(s, item),
                ),
              for (final p in s.pantryIngredients.where(
                  (p) => !_quickPantry.any((q) => q.toLowerCase() == p.toLowerCase())))
                FilterPill(label: p, selected: true, onTap: () => s.removeIngredient(p)),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ingredient,
                  onSubmitted: (_) => _addTyped(s),
                  decoration: const InputDecoration(hintText: 'Something else, like coconut milk'),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => _addTyped(s),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: AppColors.onInk,
                  minimumSize: const Size(0, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${s.pantryIngredients.length} in your pantry',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );

    final step3 = page(
      eyebrow: 'Step 3 of 3',
      title: "You're all set.",
      text: 'Here is what your kitchen can make right now.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AutoGrid(
            minItemWidth: 200,
            gap: 12,
            children: [
              _StatCard(value: '${makeable.length}', label: 'recipes fit your appliances', bg: AppColors.accentSoft, ink: AppColors.accentInk),
              _StatCard(value: '$ready', label: 'you can cook right now', bg: AppColors.greenBg, ink: AppColors.greenInk),
              _StatCard(value: '$close', label: 'need just 1–2 more things', bg: AppColors.amberBg, ink: AppColors.amberInk),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.appliances.isEmpty
                ? "You didn't pick any appliances, so you'll see every recipe for now."
                : 'Showing recipes for: ${s.appliances.join(', ')}.',
            style: TextStyle(color: AppColors.muted, fontSize: 14),
          ),
        ],
      ),
    );

    final last = _step == 2;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: GlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: logo, step dots, theme, skip
              Padding(
                padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 14, wide ? 32 : 12, 8),
                child: Row(
                  children: [
                    Logo(),
                    const Spacer(),
                    ThemeToggleButton(dark: s.darkMode, onToggle: s.toggleDarkMode),
                    const SizedBox(width: 4),
                    TextButton(onPressed: _finish, child: const Text('Skip')),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 18, vertical: 6),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i <= _step ? AppColors.accent : AppColors.lineStrong,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _step = i),
                  children: [step1, step2, step3],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 8, wide ? 32 : 18, wide ? 28 : 18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Row(
                      children: [
                        if (_step > 0)
                          OutlinedButton.icon(
                            onPressed: () => _go(_step - 1),
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: const Text('Back'),
                          ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: last ? _finish : () => _go(_step + 1),
                          icon: Icon(last ? Icons.restaurant_rounded : Icons.arrow_forward_rounded, size: 18),
                          iconAlignment: IconAlignment.end,
                          label: Text(last ? "Let's cook" : 'Next'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final Color bg;
  final Color ink;

  const _StatCard({required this.value, required this.label, required this.bg, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTheme.display(size: 52, weight: FontWeight.w300, color: ink, height: 1)),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 15, color: ink)),
        ],
      ),
    );
  }
}
