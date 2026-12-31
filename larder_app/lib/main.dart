import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'models/recipe_models.dart';
import 'providers/app_provider.dart';
import 'services/image_cache_service.dart';
import 'services/meal_reminder_service.dart';
import 'screens/home/collection_recipes_screen.dart';
import 'screens/home/discover_screen.dart';
import 'screens/home/main_shell.dart';
import 'screens/onboarding/create_profile_screen.dart';
import 'screens/onboarding/intro_flow_screen.dart';
import 'screens/onboarding/splash_screen.dart';
import 'screens/pantry/pantry_screen.dart';
import 'screens/planner/meal_planner_screen.dart';
import 'screens/planner/meal_reminder_screen.dart';
import 'screens/profile/kitchen_profile_screen.dart';
import 'screens/recipe/guided_cooking_screen.dart';
import 'screens/recipe/new_recipe_screen.dart';
import 'screens/recipe/recipe_detail_screen.dart';
import 'screens/saved/saved_collections_screen.dart';
import 'screens/settings/premium_screen.dart';
import 'screens/settings/settings_screen.dart';

final GlobalKey<NavigatorState> larderNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LarderImageCache.configureMemoryCache();
  MealReminderService.instance.initialize(
    onOpenReminder: (payload) {
      larderNavigatorKey.currentState?.pushNamed(
        '/meal-reminder',
        arguments: payload,
      );
    },
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider()..initialize(),
      child: const LarderApp(),
    ),
  );
}

class LarderApp extends StatelessWidget {
  const LarderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return MaterialApp(
      navigatorKey: larderNavigatorKey,
      title: 'Larder',
      debugShowCheckedModeBanner: false,
      theme: LarderTheme.buildTheme(),
      locale: provider.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/',
      onGenerateRoute: (settings) {
        Widget page;
        switch (settings.name) {
          case '/':
            page = const SplashScreen();
            break;
          case '/intro':
            page = const IntroFlowScreen();
            break;
          case '/create-profile':
            page = const CreateProfileScreen();
            break;
          case '/home':
            page = MainShell(
              tabBuilders: [
                (switchTab) => DiscoverScreen(onSwitchTab: switchTab),
                (switchTab) => PantryScreen(onSwitchTab: switchTab),
                (switchTab) => MealPlannerScreen(onSwitchTab: switchTab),
                (switchTab) => SavedCollectionsScreen(onSwitchTab: switchTab),
              ],
            );
            break;
          case '/collection':
            final args = settings.arguments as CollectionRouteArgs;
            page = CollectionRecipesScreen(args: args);
            break;
          case '/recipe-detail':
            final recipe = settings.arguments as Recipe;
            page = RecipeDetailScreen(recipe: recipe);
            break;
          case '/guided-cooking':
            final recipe = settings.arguments as Recipe;
            page = GuidedCookingScreen(recipe: recipe);
            break;
          case '/profile':
            page = const KitchenProfileScreen();
            break;
          case '/new-recipe':
            page = const NewRecipeScreen();
            break;
          case '/settings':
            page = const SettingsScreen();
            break;
          case '/meal-reminder':
            final payload = settings.arguments as MealReminderPayload;
            page = MealReminderScreen(payload: payload);
            break;
          case '/premium':
            page = const PremiumScreen();
            break;
          default:
            page = const SplashScreen();
        }

        return PageRouteBuilder(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.045),
                  end: Offset.zero,
                ).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
