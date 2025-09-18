// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sensor/main_scaffold.dart';
import 'package:sensor/parking_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

// Use environment variables for Supabase credentials
const String supabaseUrl = String.fromEnvironment('FLUTTER_WEB_SUPABASE_URL');
const String supabaseAnonKey = String.fromEnvironment('FLUTTER_WEB_SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // WebViewPlatform.instance is only needed if you use WebView in your app.
  // It seems it's not used in the provided files, but I'll leave it commented
  // in case you use it elsewhere.
  await initializeDateFormatting('tr_TR', null);

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    runApp(const MissingConfigurationError(message: 'Supabase URL/Key not provided. Please set FLUTTER_WEB_SUPABASE_URL and FLUTTER_WEB_SUPABASE_ANON_KEY environment variables.'));
    return;
  }

  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const MyAppWrapper());
}

class MyAppWrapper extends StatelessWidget {
  const MyAppWrapper({super.key});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ParkingProvider(),
      child: const MyApp(),
    );
  }
}

class MissingConfigurationError extends StatelessWidget {
  final String message;
  const MissingConfigurationError({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

final supabase = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Otopark Uygulaması',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)),
      darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark)),
      themeMode: ThemeMode.system,
      home: const MainScaffold(),
    );
  }
}