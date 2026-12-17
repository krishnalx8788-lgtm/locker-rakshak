import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const LockerRakshakApp());
}

class LockerRakshakApp extends StatelessWidget {
  const LockerRakshakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Locker Rakshak',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0A84FF),
          secondary: Color(0xFF34C759),
          surface: Color(0xFF1C1C1E),
        ),
        useMaterial3: true,
      ),
      home: const LockerHomeScreen(),
    );
  }
}

class _IntruderLog {
  final String id;
  final String event;
  final String time;
  final int epochMs;

  const _IntruderLog({
    required this.id,
    required this.event,
    required this.time,
    required this.epochMs,
  });
}

class LockerHomeScreen extends StatefulWidget {
  const LockerHomeScreen({super.key});

  @override
  State<LockerHomeScreen> createState() => _LockerHomeScreenState();
}

class _LockerHomeScreenState extends State<LockerHomeScreen>
    with SingleTickerProviderStateMixin {
  static const String _databaseUrl =
      'https://locker-rakshak-5495c-default-rtdb.asia-southeast1.firebasedatabase.app';

  late final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  );

  DatabaseReference get _mpuRef => _db.ref('MPU6050');
  DatabaseReference get _controlRef => _db.ref('MPU6050/Control');
  DatabaseReference get _logsRef => _db.ref('MPU6050/Logs');

  double _accelX = 0.0;
  double _accelY = 0.0;
  double _accelZ = 0.0;
  bool _isIntruder = false;
  bool _isOn = true;
  bool _wasIntruder = false;
  String? _lastIntruderTime;
  List<_IntruderLog> _logs = [];

  StreamSubscription<DatabaseEvent>? _mpuSubscription;
  StreamSubscription<DatabaseEvent>? _logsSubscription;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _listenToMpu();
    _listenToLogs();
  }

  void _listenToMpu() {
    _mpuSubscription = _mpuRef.onValue.listen((event) {
      final raw = event.snapshot.value;
      final Map<dynamic, dynamic> data =
          raw is Map<dynamic, dynamic> ? raw : <dynamic, dynamic>{};

      final double accelX = (data['AccelX'] as num?)?.toDouble() ?? 0.0;
      final double accelY = (data['AccelY'] as num?)?.toDouble() ?? 0.0;
      final double accelZ = (data['AccelZ'] as num?)?.toDouble() ?? 0.0;

      final alertStatus =
          (data['Alert'] ?? 'NORMAL').toString().trim().toUpperCase();
      final bool isIntruder = (alertStatus == 'INTRUDER');

      final controlStatus =
          (data['Control'] ?? 'ON').toString().trim().toUpperCase();
      final bool isOn = (controlStatus != 'OFF');

      if (isIntruder && !_wasIntruder) {
        final now = DateTime.now();
        final formatted = _formatTimestamp(now);
        _lastIntruderTime = formatted;
        _recordIntruderLog(formatted, now.millisecondsSinceEpoch);
      }
      _wasIntruder = isIntruder;

      if (!mounted) return;
      setState(() {
        _accelX = accelX;
        _accelY = accelY;
        _accelZ = accelZ;
        _isIntruder = isIntruder;
        _isOn = isOn;
      });
    });
  }

  void _listenToLogs() {
    _logsSubscription = _logsRef.onValue.listen((event) {
      final raw = event.snapshot.value;
      final List<_IntruderLog> parsed = [];

      if (raw is Map) {
        raw.forEach((key, value) {
          if (value is Map) {
            parsed.add(
              _IntruderLog(
                id: key.toString(),
                event: (value['event'] ?? 'INTRUDER').toString(),
                time: (value['time'] ?? '').toString(),
                epochMs: (value['epochMs'] as num?)?.toInt() ?? 0,
              ),
            );
          }
        });
        parsed.sort((a, b) => b.epochMs.compareTo(a.epochMs));
      }

      if (!mounted) return;
      setState(() {
        _logs = parsed;
        if (parsed.isNotEmpty && parsed.first.time.isNotEmpty) {
          _lastIntruderTime = parsed.first.time;
        }
      });
    });
  }

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final y = local.year.toString().padLeft(4, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return '$d/$m/$y $hh:$mm:$ss';
  }

  Future<void> _recordIntruderLog(String formattedTime, int epochMs) async {
    try {
      await _logsRef.push().set({
        'event': 'INTRUDER',
        'time': formattedTime,
        'epochMs': epochMs,
      });
    } catch (e) {
      debugPrint('Failed to write intruder log: $e');
    }
  }

  Future<void> _toggleControl() async {
    await _controlRef.set(_isOn ? 'OFF' : 'ON');
  }

  String get _lastIntruderDisplay {
    if (_lastIntruderTime != null && _lastIntruderTime!.isNotEmpty) {
      return _lastIntruderTime!;
    }
    if (_logs.isNotEmpty && _logs.first.time.isNotEmpty) {
      return _logs.first.time;
    }
    return 'None';
  }

  @override
  void dispose() {
    _mpuSubscription?.cancel();
    _logsSubscription?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildAlertCard(),
              const SizedBox(height: 20),
              _buildAccelCard(),
              const SizedBox(height: 20),
              _buildControlCard(),
              const SizedBox(height: 20),
              _buildHistoryCard(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text('🔒', style: TextStyle(fontSize: 28)),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Locker Rakshak',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              'Smart Locker Monitor',
              style: GoogleFonts.inter(fontSize: 13, color: Colors.white38),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAlertCard() {
    final color =
        _isIntruder ? const Color(0xFFFF3B30) : const Color(0xFF34C759);

    return ScaleTransition(
      scale: _isIntruder ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(_isIntruder ? 0.2 : 0.05),
              blurRadius: 20,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              _isIntruder ? '🔴' : '🟢',
              style: const TextStyle(fontSize: 48),
            ),
            const SizedBox(height: 12),
            Text(
              _isIntruder ? 'INTRUDER DETECTED' : 'NORMAL',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: _isIntruder ? 26 : 32,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: _isIntruder ? 2 : 4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _isIntruder ? 'Drawer movement detected!' : 'Locker is secure',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: color.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: _isIntruder
                        ? const Color(0xFFFF3B30)
                        : Colors.white70,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Last Intruder: $_lastIntruderDisplay',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccelCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📡', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                'Accelerometer Data',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                'm/s²',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.white38),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildAccelRow('X', _accelX, const Color(0xFFFF3B30)),
          const SizedBox(height: 14),
          _buildAccelRow('Y', _accelY, const Color(0xFF34C759)),
          const SizedBox(height: 14),
          _buildAccelRow('Z', _accelZ, const Color(0xFF0A84FF)),
        ],
      ),
    );
  }

  Widget _buildAccelRow(String axis, double value, Color color) {
    final barPercent = (value.abs() / 10.0).clamp(0.0, 1.0);
    final isHigh = value.abs() > 6.88;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      axis,
                      style: GoogleFonts.inter(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${value.toStringAsFixed(2)} m/s²',
                  style: GoogleFonts.inter(
                    color: isHigh ? const Color(0xFFFF3B30) : Colors.white,
                    fontWeight: isHigh ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            if (isHigh)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '⚠️ HIGH',
                  style: GoogleFonts.inter(
                    color: const Color(0xFFFF3B30),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: barPercent,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(
              isHigh ? const Color(0xFFFF3B30) : color,
            ),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildControlCard() {
    final color = _isOn ? const Color(0xFF34C759) : Colors.grey;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _isOn ? Icons.power_settings_new : Icons.power_off_outlined,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Device Control',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Text(
                  _isOn
                      ? 'Device is ON — monitoring active'
                      : 'Device is OFF — monitoring paused',
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _toggleControl,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 64,
              height: 34,
              decoration: BoxDecoration(
                color:
                    _isOn ? const Color(0xFF34C759) : const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.circular(17),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 300),
                alignment:
                    _isOn ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                color: Color(0xFFFF3B30),
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Intruder History',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                '${_logs.length} ${_logs.length == 1 ? 'event' : 'events'}',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.white38),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No intruder events recorded yet.',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.white54),
              ),
            )
          else
            SizedBox(
              height: 220,
              child: ListView.separated(
                itemCount: _logs.length,
                separatorBuilder: (_, __) => const Divider(
                  color: Colors.white10,
                  height: 1,
                ),
                itemBuilder: (context, index) {
                  final log = _logs[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF3B30).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            log.event,
                            style: GoogleFonts.inter(
                              color: const Color(0xFFFF3B30),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            log.time,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (index == 0)
                          Text(
                            'Latest',
                            style: GoogleFonts.inter(
                              color: Colors.white38,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
