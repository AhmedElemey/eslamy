import 'package:flutter/material.dart';

/// Shared with `MyApp`'s `MaterialApp(navigatorKey: ...)`. Anything that
/// needs to push a route from OUTSIDE the Navigator's own subtree — the
/// persistent audio FAB (a `Stack` sibling of `MaterialApp`'s `child` inside
/// its `builder`, not a descendant) or a callback fired from `main()` itself
/// — must go through this key rather than `Navigator.of(context)`, which
/// throws once nothing above `context` is a Navigator.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// For messages raised outside any page, such as a failed skip or reciter
/// change started from the mini player or the notification.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
