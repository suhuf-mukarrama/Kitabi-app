import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/arabic.dart';
import '../core/qibla.dart';

/// بوصلة القبلة: قرص يدور مع اتجاه الموبايل وعلامة الكعبة،
/// واتجاه القبلة بالدرجات من الشمال والمسافة للكعبة.
/// الموقع وحساس الاتجاه من قنوات أندرويد مباشرة (من غير مكتبات
/// ولا Google Play Services)، والحساب على الجهاز من غير إنترنت.
/// لو الإذن اترفض أو مفيش حساس: اختيار مدينة يدويًا كبديل.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const _method = MethodChannel('kitabi/qibla');
  static const _events = EventChannel('kitabi/compass');

  StreamSubscription<dynamic>? _compassSub;
  double? _heading; // اتجاه الموبايل من الشمال المغناطيسي
  bool _noCompass = false;
  double? _lat;
  double? _lng;
  String? _placeLabel;
  String? _locationError;
  bool _loadingLocation = true;

  @override
  void initState() {
    super.initState();
    _listenCompass();
    _fetchLocation();
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  void _listenCompass() {
    _compassSub = _events.receiveBroadcastStream().listen(
      (value) {
        if (!mounted) return;
        setState(() => _heading = (value as num).toDouble());
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() => _noCompass = true);
      },
    );
  }

  Future<void> _fetchLocation() async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });
    try {
      final result = await _method.invokeMapMethod<String, dynamic>(
        'getLocation',
      );
      if (!mounted) return;
      setState(() {
        _lat = (result?['lat'] as num?)?.toDouble();
        _lng = (result?['lng'] as num?)?.toDouble();
        _placeLabel = 'موقعك الحالي';
        _loadingLocation = false;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
        _locationError = switch (e.code) {
          'permission_denied' =>
            'إذن الموقع اترفض، فمش قادر أحدد مكانك. اختار مدينتك من تحت أو فعّل الإذن من إعدادات الموبايل.',
          'timeout' =>
            'الموقع ما اتحددش، اتأكد إن GPS شغال وجرّب تاني، أو اختار مدينتك من تحت.',
          _ => 'الموقع مش متاح على الجهاز ده، اختار مدينتك من تحت.',
        };
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
        _locationError = 'الموقع مش متاح هنا، اختار مدينتك من تحت.';
        _noCompass = true;
      });
    }
  }

  void _pickCity(QiblaCity city) {
    setState(() {
      _lat = city.lat;
      _lng = city.lng;
      _placeLabel = city.name;
      _locationError = null;
      _loadingLocation = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPlace = _lat != null && _lng != null;
    final bearing = hasPlace ? qiblaBearing(_lat!, _lng!) : null;
    final distance = hasPlace ? qiblaDistanceKm(_lat!, _lng!) : null;
    return Scaffold(
      appBar: AppBar(title: const Text('القبلة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (_loadingLocation)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('بحدد موقعك…'),
                ],
              ),
            ),
          if (_locationError != null)
            Card(
              color: scheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(_locationError!,
                    style: TextStyle(color: scheme.onErrorContainer)),
              ),
            ),
          if (hasPlace) ...[
            Center(
              child: _CompassDial(
                heading: _heading ?? 0,
                qiblaBearing: bearing!,
                live: _heading != null && !_noCompass,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'اتجاه القبلة من ${_placeLabel ?? ''}: '
              '${arNum(bearing.round())}° من الشمال '
              '(${compassDirectionName(bearing)})',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'المسافة للكعبة حوالي ${arMoney(distance!)} كم',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
            ),
            if (_heading != null && !_noCompass) ...[
              const SizedBox(height: 6),
              Text(
                _facingLabel(bearing),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: scheme.primary),
              ),
            ],
          ],
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('معايرة البوصلة',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(
                    _noCompass
                        ? 'الجهاز ده مفيهوش حساس بوصلة، فالقرص ثابت والدرجة اللي فوق هي اتجاه القبلة من الشمال. استخدم بوصلة خارجية أو تطبيق بوصلة عشان توجه نفسك عليها.'
                        : 'ابعد عن المعدن والمغناطيس، وحرك الموبايل في الهوا على شكل ٨ كام مرة عشان البوصلة تتعاير. خلي الموبايل أفقي ولف بيه لحد ما علامة الكعبة تيجي فوق عند السهم.',
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('أو اختار مدينتك',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final city in qiblaCities)
                ChoiceChip(
                  label: Text(city.name),
                  selected: _placeLabel == city.name,
                  onSelected: (_) => _pickCity(city),
                ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _loadingLocation ? null : _fetchLocation,
            icon: const Icon(Icons.my_location_outlined),
            label: const Text('استخدم موقعي الحالي'),
          ),
        ],
      ),
    );
  }

  String _facingLabel(double bearing) {
    var diff = (bearing - (_heading ?? 0)) % 360;
    if (diff > 180) diff -= 360;
    if (diff.abs() <= 5) return 'إنت موجه للقبلة دلوقتي ✓';
    final side = diff > 0 ? 'يمين' : 'شمال';
    return 'لف ${arNum(diff.abs().round())}° $side عشان تواجه القبلة';
  }
}

/// قرص بوصلة: يدور عكس اتجاه الموبايل، وعلامة الكعبة عند درجة القبلة،
/// وسهم ثابت فوق بيشاور لاتجاه وش الموبايل.
class _CompassDial extends StatelessWidget {
  const _CompassDial({
    required this.heading,
    required this.qiblaBearing,
    required this.live,
  });

  final double heading;
  final double qiblaBearing;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 300,
      height: 320,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // سهم الاتجاه الثابت فوق.
          Positioned(
            top: 0,
            child: Icon(Icons.arrow_drop_down, size: 44, color: scheme.primary),
          ),
          Transform.rotate(
            angle: live ? -heading * math.pi / 180 : 0,
            child: CustomPaint(
              size: const Size(280, 280),
              painter: _DialPainter(
                qiblaBearing: qiblaBearing,
                ringColor: scheme.primary,
                tickColor: scheme.onSurfaceVariant,
                northColor: scheme.error,
                kaabaColor: scheme.primary,
                surfaceColor: scheme.surface,
              ),
            ),
          ),
          // علامة الكعبة في النص.
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.mosque_outlined, size: 34, color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.qiblaBearing,
    required this.ringColor,
    required this.tickColor,
    required this.northColor,
    required this.kaabaColor,
    required this.surfaceColor,
  });

  final double qiblaBearing;
  final Color ringColor;
  final Color tickColor;
  final Color northColor;
  final Color kaabaColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = surfaceColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // علامات كل ١٥ درجة، والجهات الأربع أطول.
    for (var deg = 0; deg < 360; deg += 15) {
      final major = deg % 90 == 0;
      final a = (deg - 90) * math.pi / 180;
      final outer = center + Offset(math.cos(a), math.sin(a)) * radius;
      final inner =
          center + Offset(math.cos(a), math.sin(a)) * (radius - (major ? 18 : 10));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = deg == 0 ? northColor : tickColor
          ..strokeWidth = major ? 3 : 1.5,
      );
    }
    // حروف الجهات: ش شمال، ق شرق، ج جنوب، غ غرب.
    const labels = {0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    for (final entry in labels.entries) {
      final a = (entry.key - 90) * math.pi / 180;
      final pos = center + Offset(math.cos(a), math.sin(a)) * (radius - 36);
      final painter = TextPainter(
        text: TextSpan(
          text: entry.value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: entry.key == 0 ? northColor : tickColor,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      painter.paint(
          canvas, pos - Offset(painter.width / 2, painter.height / 2));
    }
    // علامة الكعبة عند درجة القبلة: مربع صغير وخط من النص.
    final a = (qiblaBearing - 90) * math.pi / 180;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      center + dir * 40,
      center + dir * (radius - 24),
      Paint()
        ..color = kaabaColor
        ..strokeWidth = 3,
    );
    final kaabaPos = center + dir * (radius - 14);
    canvas.drawRect(
      Rect.fromCenter(center: kaabaPos, width: 20, height: 20),
      Paint()..color = kaabaColor,
    );
    canvas.drawRect(
      Rect.fromCenter(center: kaabaPos, width: 20, height: 5),
      Paint()..color = surfaceColor,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.qiblaBearing != qiblaBearing ||
      old.ringColor != ringColor ||
      old.surfaceColor != surfaceColor;
}
