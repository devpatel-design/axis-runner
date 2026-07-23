import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait — this is a portrait-only endless runner.
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Fullscreen immersive mode: hide the status bar and nav bar for a real
  // game feel. `immersiveSticky` (swipe-to-reveal-then-auto-hide) is
  // Android-only; on iOS the status bar is hidden via Info.plist +
  // AxisFlutterViewController, and the home indicator via the same
  // controller's `prefersHomeIndicatorAutoHidden` override, so here we just
  // hide the status bar overlay for iOS through the cross-platform manual
  // mode.
  SystemChrome.setEnabledSystemUIMode(
    Platform.isIOS ? SystemUiMode.manual : SystemUiMode.immersiveSticky,
    overlays: Platform.isIOS ? const [] : SystemUiOverlay.values,
  );

  runApp(const AxisApp());
}

class AxisApp extends StatelessWidget {
  const AxisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Axis',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A12),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

enum _LoadState { loading, ready, error }

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final WebViewController _controller;
  _LoadState _state = _LoadState.loading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable(); // keep the screen on during gameplay
    _initController();
  }

  void _initController() {
    // On iOS, go through WebKit's params so we can turn off the edge-swipe
    // back/forward gesture — the game already uses horizontal swipes for
    // lane changes, and that gesture would otherwise fight with it and can
    // navigate the WebView away from the game entirely.
    final params = Platform.isIOS
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();

    final controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0A0A12))
      ..addJavaScriptChannel(
        'AxisHaptics',
        onMessageReceived: (_) => HapticFeedback.lightImpact(),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            // WKWebView's JS engine has no `navigator.vibrate` at all, so
            // the game's haptic() calls are silent no-ops on iOS. Shim it
            // onto the native haptics channel so tap/crash feedback matches
            // Android. Runs before the game's own scripts, since it only
            // needs to exist by the time the game first calls it.
            _controller.runJavaScript('''
              navigator.vibrate = function() {
                try { AxisHaptics.postMessage("1"); } catch (e) {}
                return true;
              };
            ''');
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _state = _LoadState.ready);
          },
          onWebResourceError: (error) {
            // Only treat main-frame failures as fatal; ignore errors from
            // sub-resources (e.g. a blocked favicon request) that don't
            // affect the game itself.
            if (error.isForMainFrame ?? true) {
              if (mounted) setState(() => _state = _LoadState.error);
            }
          },
        ),
      )
      ..loadFlutterAsset('assets/game/index.html');

    if (controller.platform is WebKitWebViewController) {
      (controller.platform as WebKitWebViewController)
          .setAllowsBackForwardNavigationGestures(false);
    }

    _controller = controller;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-apply immersive mode when returning to the app — Android tends to
    // reveal the system bars again after a resume.
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(
        Platform.isIOS ? SystemUiMode.manual : SystemUiMode.immersiveSticky,
        overlays: Platform.isIOS ? const [] : SystemUiOverlay.values,
      );
    }
  }

  void _retry() {
    setState(() => _state = _LoadState.loading);
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_state == _LoadState.loading) const _LoadingOverlay(),
            if (_state == _LoadState.error) _ErrorOverlay(onRetry: _retry),
          ],
        ),
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A12),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF4DF3FF)),
          SizedBox(height: 16),
          Text(
            'AXIS',
            style: TextStyle(
              color: Color(0xFF4DF3FF),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorOverlay extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorOverlay({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A12),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 48),
          const SizedBox(height: 16),
          const Text(
            "Couldn't load the game",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
