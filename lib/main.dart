import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/viewer_screen.dart';
import 'services/recent_files_service.dart';
import 'services/settings_service.dart';
import 'utils/app_theme.dart';

final GlobalKey<NavigatorState> rootNavKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AllDocViewerApp());
}

class AllDocViewerApp extends StatefulWidget {
  const AllDocViewerApp({super.key});

  @override
  State<AllDocViewerApp> createState() => _AllDocViewerAppState();
}

class _AllDocViewerAppState extends State<AllDocViewerApp> {
  @override
  void initState() {
    super.initState();
    SettingsService.instance.load();
    SettingsService.instance.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    SettingsService.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AllDocViewer',
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: SettingsService.instance.themeMode,
      home: const AppEntryPoint(),
    );
  }
}

class AppEntryPoint extends StatefulWidget {
  const AppEntryPoint({super.key});
  @override
  State<AppEntryPoint> createState() => _AppEntryPointState();
}

class _AppEntryPointState extends State<AppEntryPoint> {
  StreamSubscription? _intentSub;
  bool _ready = false;
  String? _initialFilePath;
  bool? _onboardingDone;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Read onboarding flag
    final prefs = await SharedPreferences.getInstance();
    _onboardingDone = prefs.getBool('onboarding_complete') ?? false;

    // Request permissions only after onboarding (onboarding handles initial req)
    if (_onboardingDone == true) {
      await _requestPermissions();
    }

    // Cold-start file intent
    final initial = await ReceiveSharingIntent.instance.getInitialMedia();
    if (initial.isNotEmpty) {
      final path = _resolve(initial.first);
      if (path != null) {
        _initialFilePath = path;
        await RecentFilesService.addRecentFile(path);
      }
    }

    // Live intent stream
    _intentSub = ReceiveSharingIntent.instance.getMediaStream().listen((files) async {
      if (files.isEmpty) return;
      final path = _resolve(files.first);
      if (path == null) return;
      await RecentFilesService.addRecentFile(path);
      rootNavKey.currentState?.push(MaterialPageRoute(
        builder: (_) => ViewerScreen(filePath: path)));
    });

    if (!mounted) return;
    setState(() => _ready = true);

    // After first build, if we cold-started with a file, open the viewer
    if (_initialFilePath != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        rootNavKey.currentState?.push(MaterialPageRoute(
          builder: (_) => ViewerScreen(filePath: _initialFilePath!)));
      });
    }
  }

  String? _resolve(SharedMediaFile media) {
    final path = media.path;
    if (path.isEmpty) return null;
    return File(path).existsSync() ? path : null;
  }

  Future<void> _requestPermissions() async {
    if (!Platform.isAndroid) return;
    final sdk = await _sdkInt();
    if (sdk >= 33) {
      await [Permission.photos, Permission.videos, Permission.audio].request();
    } else if (sdk >= 30) {
      if (!(await Permission.manageExternalStorage.isGranted)) {
        await Permission.manageExternalStorage.request();
      }
      await Permission.storage.request();
    } else {
      await Permission.storage.request();
    }
  }

  Future<int> _sdkInt() async {
    try {
      const ch = MethodChannel('com.alldocsviewer.dotwellabs/sdk');
      return await ch.invokeMethod<int>('getSdkVersion') ?? 29;
    } catch (_) { return 29; }
  }

  @override
  void dispose() {
    _intentSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_onboardingDone == false) return const OnboardingScreen();
    return const MainShell();
  }
}
