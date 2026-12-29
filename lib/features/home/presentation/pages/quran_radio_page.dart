import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../shared/widgets/list_error_view.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';

/// The official live page of the Holy Quran Radio from Cairo. The broadcast
/// belongs to the National Media Authority, so their own page and player are
/// shown, not a direct link to the stream.
final Uri quranRadioUri = Uri.parse('https://www.maspero.eg/stream/7');

/// Whether [url] stays on the station's website. Anything else (an advert, a
/// social link) opens in the browser instead of replacing the radio.
bool isQuranRadioSite(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  if (uri.scheme == 'about') return true;
  final host = uri.host;
  return uri.scheme == 'https' &&
      (host == 'maspero.eg' || host.endsWith('.maspero.eg'));
}

/// Shows [quranRadioUri] inside the app. The radio stops on leaving the page.
class QuranRadioPage extends ConsumerStatefulWidget {
  const QuranRadioPage({super.key});

  @override
  ConsumerState<QuranRadioPage> createState() => _QuranRadioPageState();
}

class _QuranRadioPageState extends ConsumerState<QuranRadioPage> {
  // The page has a news header above the player.
  static const String _showPlayer = '''
(function () {
  var player = document.querySelector('video, audio, main iframe, iframe[allow*="autoplay"]');
  if (player) player.scrollIntoView({block: 'center'});
})();''';

  final WebViewController _controller = WebViewController();
  StreamSubscription<bool>? _recitation;
  int _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      // The app's own recitation and the radio must not overlap.
      final handler = ref.read(quranAudioHandlerProvider);
      if (handler.player.playing) await handler.pause();
      if (!mounted) return;
      _recitation = handler.player.playingStream.listen((playing) {
        if (playing) _close();
      });
      final platform = _controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setMediaPlaybackRequiresUserGesture(false);
      }
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onPageFinished: (_) {
            if (!mounted || _failed) return;
            unawaited(
              _controller.runJavaScript(_showPlayer).catchError((_) {}),
            );
          },
          onWebResourceError: (error) {
            if (mounted && (error.isForMainFrame ?? false)) {
              setState(() => _failed = true);
            }
          },
          onNavigationRequest: (request) {
            if (!request.isMainFrame || isQuranRadioSite(request.url)) {
              return NavigationDecision.navigate;
            }
            final uri = Uri.tryParse(request.url);
            if (uri != null) {
              unawaited(
                launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                ).catchError((_) => false),
              );
            }
            return NavigationDecision.prevent;
          },
        ),
      );
      if (mounted) await _controller.loadRequest(quranRadioUri);
    } catch (e) {
      debugPrint('Could not open the Quran radio: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  /// A recitation was started from the notification or the lock screen.
  void _close() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  void _retry() {
    setState(() {
      _failed = false;
      _progress = 0;
    });
    unawaited(_controller.loadRequest(quranRadioUri));
  }

  @override
  void dispose() {
    unawaited(_recitation?.cancel());
    // The native web view outlives this page until it is garbage collected,
    // and would keep playing.
    unawaited(
      _controller.loadRequest(Uri.parse('about:blank')).catchError((_) {}),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.quranRadioTitle)),
      body: SafeArea(
        top: false,
        child:
            _failed
                ? ListErrorView(
                  message: l10n.quranRadioCouldNotOpen,
                  onRetry: _retry,
                )
                : Column(
                  children: [
                    if (_progress < 100)
                      LinearProgressIndicator(
                        value: _progress == 0 ? null : _progress / 100,
                        minHeight: 3,
                      ),
                    Expanded(child: WebViewWidget(controller: _controller)),
                  ],
                ),
      ),
    );
  }
}
