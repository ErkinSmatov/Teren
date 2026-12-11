import 'package:camera/camera.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../meal/ui/confirm_meal_screen.dart';

enum CameraMode { photo, barcode }

/// Камера: снимок блюда для ИИ или скан штрихкода упаковки.
///
/// Для фото используется пакет `camera`, для штрихкода — `mobile_scanner`.
/// Одновременно камеру может держать только один из них, поэтому при
/// смене режима старый контроллер освобождается.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraMode _mode = CameraMode.photo;
  CameraController? _camera;
  MobileScannerController? _scanner;
  bool _cameraUnavailable = false;
  bool _torch = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startMode(_mode);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _scanner?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Камеру отпускаем в фоне, иначе iOS и Android отберут её сами.
    if (_mode != CameraMode.photo) return;
    if (state == AppLifecycleState.inactive) {
      final old = _camera;
      setState(() => _camera = null);
      old?.dispose();
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _startPhoto();
    }
  }

  Future<void> _startMode(CameraMode mode) async {
    final oldCamera = _camera;
    final oldScanner = _scanner;
    setState(() {
      _mode = mode;
      _camera = null;
      _scanner = null;
      _torch = false;
      _cameraUnavailable = false;
    });
    await oldCamera?.dispose();
    await oldScanner?.dispose();
    if (!mounted) return;
    if (mode == CameraMode.photo) {
      await _startPhoto();
    } else {
      setState(() {
        _scanner = MobileScannerController(
          formats: const [
            BarcodeFormat.ean13,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
          ],
          detectionSpeed: DetectionSpeed.noDuplicates,
        );
      });
    }
  }

  Future<void> _startPhoto() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.where(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (back.isEmpty && cameras.isEmpty) {
        if (mounted) setState(() => _cameraUnavailable = true);
        return;
      }
      final controller = CameraController(
        back.isNotEmpty ? back.first : cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted || _mode != CameraMode.photo) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } on CameraException {
      if (mounted) setState(() => _cameraUnavailable = true);
    }
  }

  Future<void> _toggleTorch() async {
    final next = !_torch;
    try {
      if (_mode == CameraMode.photo) {
        await _camera?.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      } else {
        await _scanner?.toggleTorch();
      }
      if (mounted) setState(() => _torch = next);
    } catch (_) {
      // Фонарика может не быть (симулятор, часть планшетов).
    }
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (_busy || camera == null || !camera.value.isInitialized) return;
    _busy = true;
    try {
      final file = await camera.takePicture();
      if (!mounted) return;
      final size = MediaQuery.sizeOf(context);
      context.pushReplacement(
        Routes.confirmMeal,
        extra: ConfirmMealSource.photo(
          file.path,
          aspect: size.width / size.height,
        ),
      );
    } on CameraException {
      if (mounted) showToast(context, 'Не удалось сделать снимок', error: true);
    } finally {
      _busy = false;
    }
  }

  Future<void> _pickFromLibrary() async {
    if (_busy) return;
    _busy = true;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 70,
      );
      if (file == null || !mounted) return;
      context.pushReplacement(
        Routes.confirmMeal,
        extra: ConfirmMealSource.photo(file.path),
      );
    } catch (_) {
      if (mounted) showToast(context, 'Не удалось открыть фото', error: true);
    } finally {
      _busy = false;
    }
  }

  /// Ручной ввод — если штрихкод помят или камера не видит его.
  Future<void> _enterBarcode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _BarcodeDialog(),
    );
    if (code == null || !mounted || _busy) return;
    _busy = true;
    context.pushReplacement(Routes.barcodeMeal(code));
  }

  void _onBarcode(BarcodeCapture capture) {
    if (_busy) return;
    final code = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (code == null || code.isEmpty) return;
    _busy = true;
    context.pushReplacement(Routes.barcodeMeal(code));
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _Preview(
            mode: _mode,
            camera: _camera,
            scanner: _scanner,
            unavailable: _cameraUnavailable,
            onBarcode: _onBarcode,
          ),
          _mode == CameraMode.photo
              ? const _PhotoFrame()
              : const _BarcodeFrame(),
          Positioned(
            top: padding.top + 8,
            left: 16,
            child: _RoundButton(
              icon: LucideIcons.x,
              tooltip: 'Закрыть',
              onPressed: () => context.pop(),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: padding.bottom + 16,
            child: Column(
              children: [
                Text(
                  _mode == CameraMode.photo
                      ? 'Поместите блюдо в рамку'
                      : 'Наведите камеру на штрихкод',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_mode == CameraMode.barcode)
                  TextButton(
                    onPressed: _enterBarcode,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text(
                      'Ввести код вручную',
                      style: TextStyle(decoration: TextDecoration.underline),
                    ),
                  )
                else
                  const SizedBox(height: 48),
                const SizedBox(height: 8),
                _ModeSwitch(
                  mode: _mode,
                  onChanged: (m) {
                    if (m != _mode) _startMode(m);
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Visibility(
                      visible: _mode == CameraMode.photo,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: _RoundButton(
                        icon: LucideIcons.images,
                        tooltip: 'Выбрать из галереи',
                        onPressed: _pickFromLibrary,
                      ),
                    ),
                    // В режиме штрихкода снимать не нужно: скан идёт сам.
                    Visibility(
                      visible: _mode == CameraMode.photo,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: _Shutter(
                        enabled: _camera != null,
                        onPressed: _takePhoto,
                      ),
                    ),
                    _RoundButton(
                      icon: _torch
                          ? LucideIcons.flashlightOff
                          : LucideIcons.flashlight,
                      tooltip: _torch ? 'Выключить фонарик' : 'Фонарик',
                      onPressed: _toggleTorch,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.mode,
    required this.camera,
    required this.scanner,
    required this.unavailable,
    required this.onBarcode,
  });

  final CameraMode mode;
  final CameraController? camera;
  final MobileScannerController? scanner;
  final bool unavailable;
  final void Function(BarcodeCapture) onBarcode;

  @override
  Widget build(BuildContext context) {
    if (mode == CameraMode.barcode && scanner != null) {
      return MobileScanner(
        controller: scanner,
        onDetect: onBarcode,
        errorBuilder: (context, _) => const _NoCamera(),
      );
    }
    if (unavailable) return const _NoCamera();
    final c = camera;
    if (c == null || !c.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    // Превью заполняет экран целиком (как cover), лишнее обрезается.
    final previewSize = c.value.previewSize;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // previewSize приходит в альбомной ориентации.
          width: previewSize?.height ?? 1,
          height: previewSize?.width ?? 1,
          child: CameraPreview(c),
        ),
      ),
    );
  }
}

class _NoCamera extends StatelessWidget {
  const _NoCamera();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.cameraOff, color: Colors.white70, size: 40),
            SizedBox(height: 12),
            Text(
              'Камера недоступна. Разрешите доступ к камере в настройках '
              'или выберите фото из галереи.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Уголки рамки для фото блюда.
class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.82,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(painter: _CornersPainter()),
          ),
        ),
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 36.0;
    const r = 20.0;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final corners = [
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
        ..lineTo(len, 0),
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w - r, 0)
        ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
        ..lineTo(w, len),
      Path()
        ..moveTo(w, h - len)
        ..lineTo(w, h - r)
        ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
        ..lineTo(w - len, h),
      Path()
        ..moveTo(len, h)
        ..lineTo(r, h)
        ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
        ..lineTo(0, h - len),
    ];
    for (final p in corners) {
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}

/// Окно для штрихкода: вокруг затемнение, внутри прозрачно.
class _BarcodeFrame extends StatelessWidget {
  const _BarcodeFrame();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth * 0.86;
          final rect = Rect.fromCenter(
            center: box.biggest.center(Offset.zero),
            width: w,
            height: w / 1.6,
          );
          return CustomPaint(painter: _WindowPainter(rect));
        },
      ),
    );
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter(this.window);

  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(window, const Radius.circular(20));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(rrect),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.5),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_WindowPainter oldDelegate) =>
      oldDelegate.window != window;
}

/// Переключатель «Фото / Штрихкод».
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final CameraMode mode;
  final ValueChanged<CameraMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget item(CameraMode m, IconData icon, String label) {
      final selected = m == mode;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: () => onChanged(m),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 40,
              decoration: BoxDecoration(
                color: selected ? c.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? c.primaryForeground : Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? c.primaryForeground : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 260,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          item(CameraMode.photo, LucideIcons.camera, 'Фото'),
          item(CameraMode.barcode, LucideIcons.scanBarcode, 'Штрихкод'),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.35 : 1,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        style: IconButton.styleFrom(
          fixedSize: const Size(52, 52),
          backgroundColor: Colors.black.withValues(alpha: 0.45),
          foregroundColor: Colors.white,
        ),
        icon: Icon(icon),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Сделать снимок',
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.35,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarcodeDialog extends StatefulWidget {
  const _BarcodeDialog();

  @override
  State<_BarcodeDialog> createState() => _BarcodeDialogState();
}

class _BarcodeDialogState extends State<_BarcodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  // EAN-13, UPC-A и UPC-E: от 8 до 13 цифр.
  bool get _valid => RegExp(r'^\d{8,13}$').hasMatch(_code.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Штрихкод'),
      content: TextField(
        controller: _code,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 13,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Цифры под штрихкодом',
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: context.colors.foreground, width: 2),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        TextButton(
          onPressed: _valid
              ? () => Navigator.pop(context, _code.text.trim())
              : null,
          child: const Text('Найти'),
        ),
      ],
    );
  }
}
