import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/feature_flags.dart';
import 'core/config/supabase_config.dart';
import 'core/local/app_lock_service.dart';
import 'core/services/supabase_auth_bridge.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_typography.dart';
import 'features/auth/presentation/app_lock_screen.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'firebase_options.dart';
import 'shared/widgets/phone_frame.dart';

/// Routes Firebase Auth + Firestore to the local Emulator Suite when the
/// `USE_FIREBASE_EMULATOR=true` dart-define is set. No-op otherwise so
/// production builds are unaffected. Exposed so integration tests can call
/// it from `setUpAll` without booting `main()`.
Future<void> useFirebaseEmulatorsIfConfigured() async {
  const enabled = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
  if (!enabled) return;
  // Android emulator reaches host via 10.0.2.2; iOS sim + desktop use localhost.
  final host = (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
      ? '10.0.2.2'
      : 'localhost';
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('app_prefs');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await useFirebaseEmulatorsIfConfigured();
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
    accessToken: SupabaseAuthBridge.instance.currentToken,
  );
  SupabaseAuthBridge.instance.startSync();

  if (!kIsWeb) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  final flags = await FeatureFlags.initialize();

  runApp(
    ProviderScope(
      overrides: [featureFlagsProvider.overrideWithValue(flags)],
      child: const RepairApp(),
    ),
  );
}

class RepairApp extends ConsumerStatefulWidget {
  const RepairApp({super.key});

  @override
  ConsumerState<RepairApp> createState() => _RepairAppState();
}

class _RepairAppState extends ConsumerState<RepairApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Save timestamp so we can detect a long absence on next resume.
      AppLockService().markActive();
    } else if (state == AppLifecycleState.resumed) {
      ref.read(appLockProvider.notifier).checkResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Refix',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          onPrimary: AppColors.primaryOn,
          secondary: AppColors.accent,
          onSecondary: AppColors.accentOn,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          error: AppColors.error,
        ),
        textTheme: GoogleFonts.interTextTheme().copyWith(
          displayLarge: AppTypography.displayL,
          displayMedium: AppTypography.displayM,
          titleLarge: AppTypography.headingL,
          titleMedium: AppTypography.headingM,
          bodyLarge: AppTypography.bodyL,
          bodyMedium: AppTypography.bodyM,
          bodySmall: AppTypography.bodyS,
          labelLarge: AppTypography.button,
          labelMedium: AppTypography.label,
        ),
      ),
      routerConfig: router,
      builder: (context, child) {
        // Dynamic type (R5 a11y): honour the OS text-scale setting but clamp it
        // so extreme values can't shatter the fixed-size PhoneFrame layout.
        // PhoneFrame's inner MediaQuery copyWith only overrides size/padding,
        // so the clamped textScaler set here propagates through unchanged.
        final clamped = MediaQuery.textScalerOf(
          context,
        ).clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: clamped),
          child: Consumer(
            builder: (ctx, ref, _) {
              final locked = ref.watch(appLockProvider);
              return PhoneFrame(
                child: locked
                    ? const AppLockScreen()
                    : (child ?? const SizedBox()),
              );
            },
          ),
        );
      },
    );
  }
}
