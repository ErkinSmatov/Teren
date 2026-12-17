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

  test('кнопки пуша о еде', () {
    const data = {'url': '/app', 'mealPoint': 'lunch'};
    final photo = pushTapFor(addPhotoAction, data);
    expect(photo, isA<OpenRoute>());
    expect((photo as OpenRoute).route, Routes.camera);

    final skip = pushTapFor(skipMealAction, data);
    expect(skip, isA<SkipMeal>());
    expect((skip as SkipMeal).mealPoint, 'lunch');

    // Без приёма пищи «Пропускаю» просто открывает приложение.
    expect(pushTapFor(skipMealAction, const {'url': '/app'}), isA<OpenRoute>());
    expect((pushTapFor(null, data) as OpenRoute).route, Routes.home);
  });
}
