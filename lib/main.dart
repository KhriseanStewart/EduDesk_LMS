import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mac_app/src/desktop/main/MainLayout.dart';
import 'package:mac_app/src/mobile/main/MainLayout.dart';
import 'package:mac_app/src/screens/AuthScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> _loadEnv() async {
  if (!kIsWeb &&
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
    final envFile = File('.env');
    final localFile = File('.env.local');
    if (envFile.existsSync()) {
      dotenv.loadFromString(envString: envFile.readAsStringSync());
      return;
    }
    if (localFile.existsSync()) {
      dotenv.loadFromString(envString: localFile.readAsStringSync());
      return;
    }
  }
  await dotenv.load(fileName: '.env', isOptional: true);
}

String _supabaseUrl() {
  const fromDefine = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.maybeGet('SUPABASE_URL') ??
      dotenv.maybeGet('supabase_url') ??
      '';
}

String _supabaseAnonKey() {
  const fromDefine =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.maybeGet('SUPABASE_ANON_KEY') ??
      dotenv.maybeGet('supabase_anon_key') ??
      '';
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _loadEnv();

  final url = _supabaseUrl();
  final anonKey = _supabaseAnonKey();
  if (url.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'Missing Supabase configuration. Add SUPABASE_URL and SUPABASE_ANON_KEY '
      'to a root .env or .env.local file (see .env.example), or pass '
      '--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
    );
  }

  await Supabase.initialize(
    url: url,
    anonKey: anonKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduDesk - Terobytez',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4DA3B6)),
        useMaterial3: true,
      ),
      home: Platform.isAndroid || Platform.isIOS
          ? const _AuthGate(child: MobileLayout())
          : const _AuthGate(child: MainLayout()),
    );
  }
}

/// Shows [AuthScreen] when not signed in, otherwise [child] (MainLayout).
class _AuthGate extends StatefulWidget {
  final Widget child;

  const _AuthGate({required this.child});

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late bool _isSignedIn;

  @override
  void initState() {
    super.initState();
    _isSignedIn = Supabase.instance.client.auth.currentSession != null;
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (mounted) {
        setState(() {
          _isSignedIn = data.session != null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) {
      return widget.child;
    }
    return const AuthScreen();
  }
}
