import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/auth_gate.dart';
import 'core/auth_provider.dart';
import 'core/env.dart';
import 'providers/decorations_provider.dart';
import 'providers/entries_provider.dart';
import 'providers/lighting_provider.dart';
import 'providers/placements_provider.dart';
import 'providers/profile_provider.dart';
import 'theme/palette.dart';
import 'widgets/common/plant_preview.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => LightingProvider()),
        ChangeNotifierProvider(create: (_) => ModelPreviewCache()),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (ctx) => ProfileProvider(ctx.read<AuthProvider>()),
          update: (_, auth, prev) => prev ?? ProfileProvider(auth),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, ProfileProvider,
            EntriesProvider>(
          create: (ctx) => EntriesProvider(
            ctx.read<AuthProvider>(),
            ctx.read<ProfileProvider>(),
          ),
          update: (_, auth, profile, prev) =>
              prev ?? EntriesProvider(auth, profile),
        ),
        ChangeNotifierProxyProvider<AuthProvider, PlacementsProvider>(
          create: (ctx) => PlacementsProvider(ctx.read<AuthProvider>()),
          update: (_, auth, prev) => prev ?? PlacementsProvider(auth),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, ProfileProvider,
            DecorationsProvider>(
          create: (ctx) => DecorationsProvider(
            ctx.read<AuthProvider>(),
            ctx.read<ProfileProvider>(),
          ),
          update: (_, auth, profile, prev) =>
              prev ?? DecorationsProvider(auth, profile),
        ),
      ],
      child: const ThriveApp(),
    ),
  );
}

class ThriveApp extends StatelessWidget {
  const ThriveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gratitude Garden',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Palette.cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Palette.moss,
          primary: Palette.mossDk,
          surface: Palette.cream,
        ),
        textTheme: GoogleFonts.nunitoTextTheme(),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}
