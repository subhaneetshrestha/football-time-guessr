import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Calls [onTick] every [interval] while it is mounted, so the screen re-reads
/// the clock. The ticks only repaint; they decide nothing.
class RoundTicker extends StatefulWidget {
  const RoundTicker({
    super.key,
    required this.onTick,
    required this.child,
    this.interval = const Duration(milliseconds: 250),
  });

  final VoidCallback onTick;
  final Duration interval;
  final Widget child;

  @override
  State<RoundTicker> createState() => _RoundTickerState();
}

class _RoundTickerState extends State<RoundTicker> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => widget.onTick());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
