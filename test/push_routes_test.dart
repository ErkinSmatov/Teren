import 'package:flutter_test/flutter_test.dart';
import 'package:teren/core/router/app_router.dart';
import 'package:teren/features/notifications/push_host.dart';

void main() {
  test('пуш открывает нужный экран', () {
    expect(routeForPushUrl('/app/(settings)/weeklyWeighIn'), Routes.weighIn);
    expect(routeForPushUrl('/app/(tabs)/maps'), Routes.maps);
    expect(routeForPushUrl('/app'), Routes.home);
    expect(routeForPushUrl(null), Routes.home);
  });
}
