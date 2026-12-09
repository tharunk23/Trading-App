import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../domain/models/quote.dart';
import '../../domain/models/stock.dart';
import 'market_feed.dart';

const double kDefaultTickRate = 1.0; // ticks per second per stock
const int _tickSizePaise = 5; // NSE tick size: Rs 0.05

int _roundToTick(double paise) => (paise / _tickSizePaise).round() * _tickSizePaise;

class _Book {
  _Book(this.prevClose)
      : ltp = prevClose,
        lower = _roundToTick(prevClose * 0.9),
        upper = _roundToTick(prevClose * 1.1);

  final int prevClose;
  final int lower; // circuit limits: +/-10% of previous close
  final int upper;
  int ltp;
}

/// Random-walk price simulator.
///
/// - Prices are simulated in integer paise, then converted to Decimal.
/// - A 20 ms frame timer emits however many ticks the elapsed time and
///   [tickRate] call for, so any rate works (including stress rates).
/// - Ticks are coalesced per frame: each symbol is published at most once per
///   frame, so UI work is bounded by (symbols x frames), not by tick rate.
class MockMarketFeed implements MarketFeed {
  MockMarketFeed({
    required List<Stock> stocks,
    double ticksPerSecondPerStock = kDefaultTickRate,
    int? seed,
  })  : _random = math.Random(seed),
        _tickRate = ValueNotifier(ticksPerSecondPerStock) {
    final now = DateTime.now();
    for (final s in stocks) {
      _symbols.add(s.symbol);
      _books[s.symbol] = _Book(s.basePaise);
      _quotes[s.symbol] = ValueNotifier(Quote(
        symbol: s.symbol,
        ltp: s.basePrice,
        prevClose: s.basePrice,
        direction: PriceDirection.flat,
        timestamp: now,
      ));
    }
  }

  static const _frame = Duration(milliseconds: 20);
  static const _maxShock = 0.0006; // up to 6 bps per tick
  static const _meanReversion = 0.02;
  static const _maxTicksPerFrame = 500; // guards against a backlog after backgrounding

  final math.Random _random;
  final ValueNotifier<double> _tickRate;
  final List<String> _symbols = [];
  final Map<String, _Book> _books = {};
  final Map<String, ValueNotifier<Quote>> _quotes = {};

  final Stopwatch _clock = Stopwatch()..start();
  int _lastMicros = 0;
  double _budget = 0; // fractional ticks carried between frames
  Timer? _timer;

  @override
  List<String> get symbols => List.unmodifiable(_symbols);

  @override
  ValueListenable<Quote> quoteOf(String symbol) =>
      _quotes[symbol] ?? (throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol'));

  @override
  ValueListenable<double> get tickRate => _tickRate;

  @override
  void setTickRate(double ticksPerSecondPerStock) {
    _tickRate.value = ticksPerSecondPerStock.clamp(0.0, 1000.0).toDouble();
  }

  @override
  void start() {
    if (_timer != null) return;
    _lastMicros = _clock.elapsedMicroseconds;
    _budget = 0;
    _timer = Timer.periodic(_frame, (_) => _onFrame());
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    stop();
    for (final n in _quotes.values) {
      n.dispose();
    }
    _tickRate.dispose();
  }

  void _onFrame() {
    final nowMicros = _clock.elapsedMicroseconds;
    final dt = (nowMicros - _lastMicros) / 1e6;
    _lastMicros = nowMicros;

    _budget += dt * _tickRate.value * _symbols.length;
    var n = _budget.floor();
    _budget -= n;
    if (n > _maxTicksPerFrame) n = _maxTicksPerFrame;
    if (n <= 0) return;

    final dirty = <String>{};
    for (var i = 0; i < n; i++) {
      final symbol = _symbols[_random.nextInt(_symbols.length)];
      if (_step(_books[symbol]!)) dirty.add(symbol);
    }

    final ts = DateTime.now();
    for (final symbol in dirty) {
      _publish(symbol, ts);
    }
  }

  /// Advances one book by one tick. Returns false if the price did not move.
  bool _step(_Book b) {
    final shock = (_random.nextDouble() * 2 - 1) * _maxShock;
    final pull = (b.prevClose - b.ltp) / b.prevClose * _meanReversion;
    var next = _roundToTick(b.ltp * (1 + shock + pull));
    if (next == b.ltp) next += _random.nextBool() ? _tickSizePaise : -_tickSizePaise;
    next = math.max(b.lower, math.min(b.upper, next));
    final moved = next != b.ltp;
    b.ltp = next;
    return moved;
  }

  void _publish(String symbol, DateTime ts) {
    final notifier = _quotes[symbol]!;
    final prev = notifier.value;
    final ltp = paiseToDecimal(_books[symbol]!.ltp);
    if (ltp == prev.ltp) return; // moved and came back within the same frame

    notifier.value = Quote(
      symbol: symbol,
      ltp: ltp,
      prevClose: prev.prevClose,
      direction: ltp > prev.ltp ? PriceDirection.up : PriceDirection.down,
      timestamp: ts,
    );
  }
}
