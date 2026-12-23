import 'dart:async';

import 'package:flutter/material.dart';

/// Rebuilds itself with the current time every [interval], for countdowns and
/// anything else that changes as time passes.
class TickingBuilder extends StatefulWidget {
  const TickingBuilder({
    super.key,
    required this.interval,
    required this.builder,
  });

  final Duration interval;
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<TickingBuilder> createState() => _TickingBuilderState();
}

class _TickingBuilderState extends State<TickingBuilder> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
