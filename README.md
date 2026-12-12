<p align="center">
  <img src="assets/icon/icon.png" width="96" alt="AnyCook app icon: a steaming bowl on an orange tile">
</p>

<h1 align="center">AnyCook</h1>
<p align="center"><b>Recipes that fit the kitchen you actually have.</b></p>
<p align="center">
  Flutter · Dart · Provider · Web, Android and Windows from one codebase
</p>

---

## The idea

Most recipe apps assume you own an oven, an air fryer and a fully stocked fridge.
AnyCook starts from the other end: tell it which **appliances** you own and what's in your **pantry**,
and it only shows recipes you can actually cook, with a clear badge for how close you are.

| Badge | Meaning |
|---|---|
| 🟢 **All ingredients** | You can cook it right now |
| 🟠 **Missing 1–2** | One quick shop away |
| 🔴 **Missing 3+** | Save it for later |

Appliances are a **hard filter** (no oven, no cake). Ingredients are a **soft filter** (you see what's missing and can add it to your shopping list in one tap).

<!--
## Screenshots
| Home (day) | Home (night) | Recipe | Cooking mode |
|---|---|---|---|
| ![](docs/screenshots/home-day.png) | ![](docs/screenshots/home-night.png) | ![](docs/screenshots/recipe.png) | ![](docs/screenshots/cooking.png) |
-->

## Features

**Finding food**
- Kitchen-aware matching across 28 built-in recipes (kettle-only, microwave, air fryer, rice cooker, blender, toaster, oven and Sri Lankan classics)
- Search by name or ingredient, with filters for time, pantry match and "hide what I can't make"
- First-time setup: pick appliances → tap your pantry basics → see your matches

**Cooking**
- Recipe pages with metric / imperial switching and have / missing ingredient markers
- **Cooking mode**: one big step at a time, swipe or arrow keys, built-in timers
- **Shopping list** with a live count badge; tick items off and move them straight into your pantry
- Save recipes with a heart, rate them 1–5 stars, leave comments, share a recipe as text

**Creating**
- Upload your own recipes with photos, appliances, ingredients and steps
- Drafts that survive closing the app; edit or delete anything you've published
- Chef ranks from *Taste Tester* to *Head Chef* (points for sharing recipes)

**Feel**
- Soft-glow design with Inter / Inter Tight, glowing cards and an orange "loading" bar on tap
- **Day / night mode** with a circular reveal that spreads from the toggle button
- Fully responsive: desktop browser layout with top navigation, phone layout with a floating nav bar
- Respects "reduce motion"; colours checked for readable contrast in both themes
- Everything is remembered on the device between visits (no account or server needed yet)

## Tech

| Area | What's used |
|---|---|
| Framework | Flutter (Material 3), Dart 3 |
| State | `provider` with a single `AppState` (`ChangeNotifier`) |
| Saving | `shared_preferences`, JSON-encoded, debounced writes (passwords are never stored) |
| Motion | `flutter_animate` (staggered entrances), `animations` (shared-axis page transitions), custom circular theme reveal |
| Photos | `image_picker`, resized on pick and stored as data URLs until a backend exists |
| Fonts | Inter and Inter Tight, bundled (SIL Open Font License) |
| Tooling | `flutter_launcher_icons`, `flutter_native_splash` |

```
lib/
├── data/         built-in recipes
├── models/       Recipe, Ingredient, RecipeStep (+ JSON)
├── state/        AppState: kitchen, pantry, lists, ratings, saving
├── theme/        day/night palette, theme, circular reveal
├── widgets/      design kit (nav, cards, grids, photos), recipe card, search
└── screens/      home, search, recipe, cooking mode, kitchen, shopping list,
                  upload/edit, profile, onboarding, sign in / up, passwords
```

## Run it

```bash
flutter pub get
flutter run -d chrome          # or: -d windows, or an Android device
```

Regenerating the icon or phone splash after changing `assets/icon/`:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## Roadmap

- **Backend**: ASP.NET Core API + Microsoft SQL Server for real accounts, shared recipes, comments and ratings
- Photo storage on the server instead of on the device
- Verified chef profiles, success-rate scoring and direct messages
- Regional ingredient availability

## Credits

Built by **NEKORINA91** as a portfolio project.
Fonts: [Inter](https://github.com/rsms/inter) and Inter Tight, © The Inter Project Authors, SIL Open Font License 1.1.
