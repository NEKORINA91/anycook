import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anycook/models/recipe.dart';
import 'package:anycook/screens/recipe_detail_screen.dart';
import 'package:anycook/state/app_state.dart';
import 'package:anycook/theme/app_theme.dart';
import 'package:anycook/widgets/ui.dart';
import 'package:anycook/widgets/photos.dart';

/// Recipe card: coloured image area with a pantry-match badge, name + rating
/// and a meta line. Glows softly, glows more on hover, and shows an orange
/// loading bar when tapped before opening the recipe.
class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final double imageHeight;

  const RecipeCard({super.key, required this.recipe, this.imageHeight = 180});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final pantry = s.pantryIngredients;
    final rating = s.ratingFor(recipe);
    final appliance = recipe.requiredAppliances.isEmpty ? 'Any kitchen' : recipe.requiredAppliances.join(', ');

    return GlowCard(
      semanticLabel: 'Open ${recipe.name}',
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RecipePhoto(
            url: recipe.photoUrls.isEmpty ? null : recipe.photoUrls.first,
            seed: recipe.name,
            height: imageHeight,
            iconSize: imageHeight * 0.3,
            badge: pantry.isEmpty ? null : TierBadge(recipe: recipe, pantry: pantry),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        recipe.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(size: 19, weight: FontWeight.w500),
                      ),
                    ),
                    if (rating > 0) ...[
                      const Icon(Icons.star_rounded, size: 16, color: AppColors.star),
                      const SizedBox(width: 2),
                      Text(
                        rating.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${recipe.timeMinutes} min · $appliance · ${recipe.creatorName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
