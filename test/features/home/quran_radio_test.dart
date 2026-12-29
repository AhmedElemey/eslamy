import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/navigation/now_playing_navigation.dart';
import 'package:eslamy/features/home/presentation/pages/quran_radio_page.dart';
import 'package:eslamy/features/home/presentation/widgets/quran_radio.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/service/quran_audio_handler.dart';
import 'package:eslamy/shared/widgets/list_error_view.dart';

class _FakeWebPlatform extends WebViewPlatform with MockPlatformInterfaceMixin {
  final loaded = <String>[];
  late _FakeDelegate delegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _FakeController(params, this);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _FakeDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakeWidget(params);
}

class _FakeController extends PlatformWebViewController
    with MockPlatformInterfaceMixin {
  _FakeController(super.params, this.web) : super.implementation();
  final _FakeWebPlatform web;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      web.loaded.add(params.uri.toString());
  @override
  Future<void> runJavaScript(String javaScript) async {}
}

class _FakeDelegate extends PlatformNavigationDelegate
    with MockPlatformInterfaceMixin {
  _FakeDelegate(super.params) : super.implementation();
  late NavigationRequestCallback onRequest;
  late WebResourceErrorCallback onError;
  late ProgressCallback onProgressed;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback cb) async =>
      onRequest = cb;
  @override
  Future<void> setOnPageStarted(PageEventCallback cb) async {}
  @override
  Future<void> setOnPageFinished(PageEventCallback cb) async {}
  @override
  Future<void> setOnProgress(ProgressCallback cb) async => onProgressed = cb;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback cb) async =>
      onError = cb;
}

class _FakeWidget extends PlatformWebViewWidget
    with MockPlatformInterfaceMixin {
  _FakeWidget(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const Text('web page');
}

class _FakeLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  final opened = <String>[];
  @override
  LinkDelegate? get linkDelegate => null;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}

void main() {
  const live = 'https://www.maspero.eg/stream/7';
  late _FakeWebPlatform web;
  late _FakeLauncher launcher;

  setUp(() {
    WebViewPlatform.instance = web = _FakeWebPlatform();
    UrlLauncherPlatform.instance = launcher = _FakeLauncher();
  });

  Future<void> openRadio(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranAudioHandlerProvider.overrideWithValue(QuranAudioHandler()),
        ],
        child: MaterialApp(
          navigatorObservers: [RootRouteTracker.instance],
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
          home: const Scaffold(body: QuranRadioCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(QuranRadioCard));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    web.delegate.onProgressed(100);
    await tester.pumpAndSettle();
  }

  testWidgets('opens the live page in the app and stops it on leaving', (
    tester,
  ) async {
    await openRadio(tester);
    expect(find.text('web page'), findsOneWidget);
    expect(web.loaded, [live]);
    expect(launcher.opened, isEmpty);
    // The mini player hides over the radio.
    expect(RootRouteTracker.instance.isQuranRadio, isTrue);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(QuranRadioPage), findsNothing);
    expect(web.loaded, [live, 'about:blank']);
  });

  testWidgets('only links to other sites open in the browser', (tester) async {
    await openRadio(tester);
    Future<NavigationDecision> go(String url, {bool main = true}) async =>
        web.delegate.onRequest(NavigationRequest(url: url, isMainFrame: main));

    expect(
      await go('https://www.maspero.eg/stream/8'),
      NavigationDecision.navigate,
    );
    expect(
      await go('https://player.example.com/', main: false),
      NavigationDecision.navigate,
    );
    expect(launcher.opened, isEmpty);
    expect(await go('https://example.com/'), NavigationDecision.prevent);
    expect(launcher.opened, ['https://example.com/']);
  });

  testWidgets('says so when the page does not load, and retries', (
    tester,
  ) async {
    await openRadio(tester);
    web.delegate.onError(
      const WebResourceError(
        errorCode: -2,
        description: 'offline',
        isForMainFrame: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListErrorView), findsNothing);

    web.delegate.onError(
      const WebResourceError(
        errorCode: -2,
        description: 'offline',
        isForMainFrame: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تعذّر فتح صفحة البث'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    expect(web.loaded, [live, live]);
    expect(find.text('web page'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await openRadio(
      tester,
      language: 'it',
      size: const Size(320, 600),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });

  test('site check rejects look-alikes', () {
    expect(isQuranRadioSite(live), isTrue);
    expect(isQuranRadioSite('https://maspero.eg.example.com/'), isFalse);
    expect(isQuranRadioSite('https://notmaspero.eg/'), isFalse);
    expect(isQuranRadioSite('intent://maspero.eg/'), isFalse);
  });
}
