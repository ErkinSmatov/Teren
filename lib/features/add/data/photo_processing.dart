import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Самая длинная сторона снимка после сжатия. Больше ИИ не нужно,
/// а загрузка и анализ идут быстрее.
const _maxSide = 1080;

/// Готовит снимок к загрузке: обрезает по [aspect] (ширина / высота),
/// если он задан, уменьшает и сжимает в JPEG. Работает в отдельном
/// изоляте, чтобы не подвешивать интерфейс.
Future<Uint8List> prepareMealPhoto(Uint8List bytes, {double? aspect}) =>
    compute(_prepare, (bytes, aspect));

Uint8List _prepare((Uint8List, double?) args) {
  final (bytes, aspect) = args;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  var image = img.bakeOrientation(decoded);

  if (aspect != null && aspect > 0) {
    final current = image.width / image.height;
    if ((current - aspect).abs() > 0.001) {
      if (current > aspect) {
        final w = (image.height * aspect).round().clamp(1, image.width);
        image = img.copyCrop(
          image,
          x: (image.width - w) ~/ 2,
          y: 0,
          width: w,
          height: image.height,
        );
      } else {
        final h = (image.width / aspect).round().clamp(1, image.height);
        image = img.copyCrop(
          image,
          x: 0,
          y: (image.height - h) ~/ 2,
          width: image.width,
          height: h,
        );
      }
    }
  }

  if (image.width > _maxSide || image.height > _maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: _maxSide)
        : img.copyResize(image, height: _maxSide);
  }
  return img.encodeJpg(image, quality: 70);
}
