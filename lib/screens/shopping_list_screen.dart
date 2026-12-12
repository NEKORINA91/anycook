import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';

/// Shopping list: things missing for recipes, plus anything typed in.
/// Tick items as you buy them, then move them all into the pantry in one go.
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _add(AppState s) {
    if (s.addToShoppingList([_input.text]) > 0) _input.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final wide = isWide(context);
    final items = s.shoppingList;
    final todo = items.where((i) => !i.done).toList();
    final done = items.where((i) => i.done).toList();

    Widget itemRow(ShoppingItem item) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => s.toggleShoppingItem(item),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: item.done ? AppColors.greenInk : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: item.done ? AppColors.greenInk : AppColors.dash, width: 2),
                    ),
                    child: item.done
                        ? Icon(Icons.check_rounded, size: 16, color: AppColors.surface,
                            semanticLabel: 'Bought')
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 16,
                            color: item.done ? AppColors.muted : AppColors.ink,
                            decoration: item.done ? TextDecoration.lineThrough : TextDecoration.none,
                          ),
                          child: Text(item.name),
                        ),
                        if (item.fromRecipe != null)
                          Text('For ${item.fromRecipe}',
                              style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove ${item.name}',
                    icon: Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                    onPressed: () => s.removeShoppingItem(item),
                  ),
                ],
              ),
            ),
          ),
        );

    final listCard = SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  onSubmitted: (_) => _add(s),
                  decoration: InputDecoration(hintText: 'Add something, like milk', fillColor: AppColors.bg),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => _add(s),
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
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(Icons.shopping_basket_outlined, size: 40, color: AppColors.muted),
                  const SizedBox(height: 10),
                  Text('Your list is empty', style: AppTheme.display(size: 22)),
                  const SizedBox(height: 6),
                  Text(
                    "On a recipe, tap 'Add missing to shopping list' and the things you don't have land here.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            )
          else ...[
            for (final i in todo) itemRow(i),
            if (done.isNotEmpty) ...[
              const SizedBox(height: 12),
              Eyebrow('In the basket (${done.length})'),
              const SizedBox(height: 4),
              for (final i in done) itemRow(i),
            ],
          ],
        ],
      ),
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: AppColors.night, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Eyebrow('Shopping', color: AppColors.nightMuted),
              const SizedBox(height: 12),
              Text(
                '${todo.length}',
                style: AppTheme.display(size: 56, weight: FontWeight.w300, color: AppColors.onNight, height: 1),
              ),
              const SizedBox(height: 6),
              Text(todo.length == 1 ? 'thing left to buy' : 'things left to buy',
                  style: TextStyle(color: AppColors.nightMuted, fontSize: 15)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: done.isEmpty
                    ? null
                    : () {
                        final n = s.moveDoneToPantry();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('$n ${n == 1 ? 'item' : 'items'} added to your pantry')),
                        );
                      },
                icon: const Icon(Icons.kitchen_outlined, size: 18),
                label: Text(done.isEmpty ? 'Tick items as you buy them' : 'Put ${done.length} in my pantry'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentBright,
                  foregroundColor: const Color(0xFF1C1917),
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.12),
                  disabledForegroundColor: AppColors.nightMuted,
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
            ],
          ),
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Clear the whole list?'),
                content: const Text("This removes every item, bought or not. You can't undo it."),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep it')),
                  TextButton(
                    onPressed: () {
                      s.clearShoppingList();
                      Navigator.pop(ctx);
                    },
                    child: Text('Clear list', style: TextStyle(color: AppColors.redInk)),
                  ),
                ],
              ),
            ),
            child: Text('Clear list', style: TextStyle(color: AppColors.redInk)),
          ),
        ],
      ],
    );

    return AppShell(
      current: NavTab.shopping,
      body: PageWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: staggerIn(context, [
            SizedBox(height: wide ? 24 : 8),
            PageTitle('Shopping list', eyebrow: 'Before you cook'),
            SizedBox(height: wide ? 32 : 20),
            SplitLayout(firstFlex: 2, secondFlex: 1, gap: 28, first: listCard, second: actions),
          ]),
        ),
      ),
    );
  }
}
