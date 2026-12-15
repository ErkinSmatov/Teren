import 'package:dartvex/dartvex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/convex/convex_auth_provider.dart';
import '../../../core/convex/convex_providers.dart';
import '../domain/observers.dart';

/// Как Date.getTimezoneOffset() в JS: минуты до UTC, к западу > 0.
int jsTimezoneOffset() => -DateTime.now().timeZoneOffset.inMinutes;

AsyncValue<List<T>> _list<T>(
  Ref ref,
  String name,
  Map<String, Object> args,
  T Function(Map) parse,
) => ref
    .watch(convexQueryProvider(ConvexQuery(name, args)))
    .whenData((v) => [for (final i in v as List? ?? const []) parse(i as Map)]);

final observedProvider = Provider.autoDispose<AsyncValue<List<ObservedItem>>>(
  (ref) => _list(ref, 'observers/getObservedPatients:default', {
    'timezoneOffsetMinutes': jsTimezoneOffset(),
    'supportsPending': true,
  }, ObservedItem.fromJson),
);

final myObserversProvider = Provider.autoDispose<AsyncValue<List<Observer>>>(
  (ref) =>
      _list(ref, 'observers/getMyObservers:default', {}, Observer.fromJson),
);

/// Входящие запросы. Не autoDispose: на них подписан и лист-напоминание.
final incomingRequestsProvider = Provider<AsyncValue<List<ObservationRequest>>>(
  (ref) => _list(
    ref,
    'observers/getIncomingRequests:default',
    {},
    ObservationRequest.fromJson,
  ),
);

final patientTodayProvider = Provider.autoDispose
    .family<AsyncValue<PatientToday>, String>(
      (ref, patientId) => ref
          .watch(
            convexQueryProvider(
              ConvexQuery('observers/getPatientToday:default', {
                'patientId': patientId,
                'timezoneOffsetMinutes': jsTimezoneOffset(),
              }),
            ),
          )
          .whenData((v) => PatientToday.fromJson(v as Map)),
    );

final patientHistoryProvider = Provider.autoDispose
    .family<AsyncValue<List<PatientHistoryDay>>, String>(
      (ref, patientId) => _list(ref, 'observers/getPatientHistory:default', {
        'patientId': patientId,
        'timezoneOffsetMinutes': jsTimezoneOffset(),
      }, PatientHistoryDay.fromJson),
    );

class ObserverApi {
  ObserverApi(this._client);

  final ConvexClientWithAuth<ConvexAuthTokens> _client;

  /// Мой постоянный код (создаётся при первом запросе).
  Future<String> code() async =>
      await _client.mutate('observers/generateCode:default', {}) as String;

  Future<String> regenerateCode() async =>
      await _client.mutate('observers/regenerateCode:default', {}) as String;

  Future<RedeemOutcome> redeem(String code) async => redeemOutcome(
    await _client.mutate('observers/redeemCode:default', {
      'code': code,
      'supportsPending': true,
    }),
  );

  Future<void> respond(String linkId, {required bool accept}) => _client.mutate(
    'observers/respondToRequest:default',
    {'linkId': linkId, 'decision': accept ? 'accept' : 'decline'},
  );

  Future<void> revoke(String linkId) =>
      _client.mutate('observers/revokeLink:default', {'linkId': linkId});

  Future<void> cancel(String linkId) =>
      _client.mutate('observers/cancelRequest:default', {'linkId': linkId});

  /// Журнал доступа: пациент видит, кто и что смотрел.
  Future<void> logAccess(String patientId, List<String> sections) =>
      _client.mutate('observers/logAccess:default', {
        'patientId': patientId,
        'sections': sections,
      });
}

final observerApiProvider = Provider(
  (ref) => ObserverApi(ref.watch(convexClientProvider)),
);
