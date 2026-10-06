import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/dtos.dart';
import 'package:test_p1/core/network/providers.dart';

/// One probe result on the debug server-check screen.
class ProbeResult {
  const ProbeResult({
    required this.name,
    required this.ok,
    required this.summary,
    required this.latency,
    required this.requestId,
    this.failureMessage = '',
  });

  /// Localized probe name (`health` or `ready`).
  final String name;
  final bool ok;

  /// Already-localized summary line (payload or failure message).
  final String summary;

  /// Round-trip time of the probe.
  final Duration latency;
  final String? requestId;

  /// Machine-readable failure code, for tests and bug reports.
  final String failureMessage;
}

/// State of the debug server-check screen.
class ServerCheckState {
  const ServerCheckState({this.running = false, this.health, this.ready});

  final bool running;
  final ProbeResult? health;
  final ProbeResult? ready;

  ServerCheckState copyWith({
    bool? running,
    ProbeResult? health,
    ProbeResult? ready,
  }) {
    return ServerCheckState(
      running: running ?? this.running,
      health: health ?? this.health,
      ready: ready ?? this.ready,
    );
  }
}

/// Runs `GET /health` and `GET /ready` for the debug screen.
///
/// Widgets never touch [ApiClient] directly; this controller formats the
/// payloads and latencies for display. Request ids are kept for support,
/// never shown as raw identifiers beyond the debug screen.
class ServerCheckController extends Notifier<ServerCheckState> {
  @override
  ServerCheckState build() => const ServerCheckState();

  /// Runs both probes sequentially and publishes each result as it lands.
  Future<void> check() async {
    if (state.running) return;
    state = state.copyWith(running: true);
    final ApiClient client = ref.read(apiClientProvider);
    final ProbeResult health = await _probe(
      name: 'health',
      run: client.getHealth,
      describe: (HealthDto dto) =>
          '${dto.status} · ${dto.app} · ${dto.environment}',
    );
    state = state.copyWith(health: health);
    final ProbeResult ready = await _probe(
      name: 'ready',
      run: client.getReady,
      describe: (ReadyDto dto) => '${dto.status} · ${dto.database}',
    );
    state = state.copyWith(ready: ready, running: false);
  }

  Future<ProbeResult> _probe<T>({
    required String name,
    required Future<ApiResult<T>> Function() run,
    required String Function(T data) describe,
  }) async {
    final Stopwatch clock = Stopwatch()..start();
    final ApiResult<T> result = await run();
    clock.stop();
    return switch (result) {
      ApiOk<T>(:final T data, :final String? requestId) => ProbeResult(
        name: name,
        ok: true,
        summary: describe(data),
        latency: clock.elapsed,
        requestId: requestId,
      ),
      ApiErr<T>(:final failure) => ProbeResult(
        name: name,
        ok: false,
        summary: failure.code,
        latency: clock.elapsed,
        requestId: failure.requestId,
        failureMessage: failure.code,
      ),
    };
  }
}

/// Debug-only controller. Overridden in widget tests with a fake client.
final NotifierProvider<ServerCheckController, ServerCheckState>
serverCheckProvider = NotifierProvider<ServerCheckController, ServerCheckState>(
  ServerCheckController.new,
);
