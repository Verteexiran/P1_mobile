import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/sign_out_bus.dart';
import 'package:test_p1/features/auth/auth_repository.dart';

/// Scriptable, in-memory [AuthRepository] for controller tests.
///
/// Each test registers exact responses for the methods it wants to exercise
/// in the order they must be consumed. Every call is recorded so tests can
/// assert the identifier value, password, provider, id token, etc.
///
/// A process-local [SignOutBus] is exposed so tests can drive the session
/// gate (for example, to simulate a refresh failure or a forced sign-out).
class FakeAuthRepository implements AuthRepository {
  /// Answers popped from here, newest first; empty queue -> 500.
  ///
  /// Answers are stored per call (LIFO): the last answer queued is the
  /// first consumed. Tests declare the final response last, which reads
  /// naturally - setup first, outcome last.
  final List<Future<ApiResult<dynamic>> Function()> _queue =
      <Future<ApiResult<dynamic>> Function()>[];

  final Map<String, int> _counts = <String, int>{};

  /// Args per call, in order, so tests can assert on the latest call.
  final List<Map<String, Object?>> _argHistory = <Map<String, Object?>>[];

  /// Latest args per method name (convenience for single-call tests).
  final Map<String, Map<String, Object?>> _latestArgs =
      <String, Map<String, Object?>>{};

  final List<String> _methods = <String>[];

  final SignOutBus _signOutBus = SignOutBus();

  /// Number of recorded calls to [methodName].
  int count(String methodName) => _counts[methodName] ?? 0;

  /// Args of the latest recorded call to [methodName], or null.
  Map<String, Object?>? lastArgs(String methodName) => _latestArgs[methodName];

  /// Args of every recorded call, in order.
  List<Map<String, Object?>> get argHistory => List.unmodifiable(_argHistory);

  List<String> get methods => List.unmodifiable(_methods);

  /// Registers a scripted response consumed by the *next* repository call,
  /// whatever method that call is.
  ///
  /// The queue is LIFO: the last answer queued is the first consumed.
  /// Declare shared fixtures first and the call-specific outcome last.
  /// Each answer is type-checked when it is consumed: queuing a challenge
  /// answer and consuming it as a session throws a loud cast error
  /// instead of a silent wrong-type success.
  void expectNext<T>(ApiResult<T> result) {
    _queue.add(() async => result);
  }

  /// Backwards-compatible alias: queues the next answer (call order).
  void queue<T>(ApiResult<T> result) => expectNext<T>(result);

  Future<ApiResult<T>> _answer<T>(String method) async {
    if (_queue.isEmpty) {
      return ApiErr<T>(failure: const UnknownFailure(statusCode: 500));
    }
    final Future<ApiResult<dynamic>> Function() queued = _queue.removeLast();
    final ApiResult<dynamic> result = await queued();
    return result as ApiResult<T>;
  }

  @override
  Future<ApiResult<SignupResponseDto>> signUp({
    required AuthIdentifier identifier,
    required String password,
  }) {
    _record('signUp', <String, Object?>{
      'identifier.value': identifier.value,
      'identifier.isEmail': identifier.isEmail,
      'password': password,
    });
    return _answer<SignupResponseDto>('signUp');
  }

  @override
  Future<ApiResult<SessionResponseDto>> verify({
    required AuthIdentifier identifier,
    required String code,
  }) {
    _record('verify', <String, Object?>{
      'identifier.value': identifier.value,
      'identifier.isEmail': identifier.isEmail,
      'code': code,
    });
    return _answer<SessionResponseDto>('verify');
  }

  @override
  Future<ApiResult<VerificationChallengeDto>> resendCode({
    required AuthIdentifier identifier,
  }) {
    _record('resendCode', <String, Object?>{
      'identifier.value': identifier.value,
      'identifier.isEmail': identifier.isEmail,
    });
    return _answer<VerificationChallengeDto>('resendCode');
  }

  @override
  Future<ApiResult<SessionResponseDto>> login({
    required AuthIdentifier identifier,
    required String password,
  }) {
    _record('login', <String, Object?>{
      'identifier.value': identifier.value,
      'identifier.isEmail': identifier.isEmail,
      'password': password,
    });
    return _answer<SessionResponseDto>('login');
  }

  @override
  Future<ApiResult<SessionResponseDto>> socialLogin({
    required String provider,
    required String idToken,
  }) {
    _record('socialLogin', <String, Object?>{
      'provider': provider,
      'idToken.length': idToken.length,
    });
    return _answer<SessionResponseDto>('socialLogin');
  }

  @override
  Future<ApiResult<OkResponseDto>> logout() {
    _record('logout', <String, Object?>{});
    return _answer<OkResponseDto>('logout');
  }

  @override
  Future<ApiResult<OkResponseDto>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    _record('changePassword', <String, Object?>{
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    return _answer<OkResponseDto>('changePassword');
  }

  void _record(String method, Map<String, Object?> args) {
    _methods.add(method);
    _argHistory.add(args);
    _latestArgs[method] = args;
    _counts[method] = (_counts[method] ?? 0) + 1;
  }

  void signOutOfBus() => _signOutBus.emit();

  SignOutBus get signOutBus => _signOutBus;
}
