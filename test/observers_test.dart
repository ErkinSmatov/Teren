import 'package:flutter_test/flutter_test.dart';
import 'package:teren/features/observers/domain/observers.dart';

void main() {
  test('исход ввода кода', () {
    expect(
      redeemOutcome({'ok': true, 'status': 'pending'}),
      RedeemOutcome.pending,
    );
    expect(
      redeemOutcome({'ok': true, 'status': 'active'}),
      RedeemOutcome.active,
    );
    expect(
      redeemOutcome({'ok': false, 'error': 'CODE_NOT_FOUND'}),
      RedeemOutcome.notFound,
    );
    expect(
      redeemOutcome({'ok': false, 'error': 'CANNOT_OBSERVE_SELF'}),
      RedeemOutcome.self,
    );
    expect(
      redeemOutcome({'ok': false, 'error': 'REQUEST_NOT_ACCEPTED'}),
      RedeemOutcome.rejected,
    );
  });

  test('наблюдаемый: активный и ожидающий', () {
    final pending = ObservedItem.fromJson({
      'status': 'pending',
      'linkId': 'l1',
      'requestedAt': 1789116360226.0,
    });
    expect(pending, isA<PendingObserved>());

    final active = ObservedItem.fromJson({
      'status': 'active',
      'linkId': 'l2',
      'patientId': 'u1',
      'displayName': 'Анна',
      'caloriesTotal': 1234.0,
      'isCaloriesExceeded': false,
      'latestGlucose': {'value': 6.1, 'unit': 'mmol/L', 'recordedAt': 1.0},
      'isGlucoseOutOfRange': false,
      'steps': null,
      'distanceMeters': null,
    });
    expect(active, isA<ObservedPatient>());
    expect((active as ObservedPatient).latestGlucose?.value, 6.1);
    expect(active.steps, isNull);
  });
}
