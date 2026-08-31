// ─────────────────────────────────────────────────────
// Just One+ — Dinlenme Ekleme Drawer'ı
// Stepper bazlı saniye girişi, premium beyaz tasarım.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Dinlenme girişi sonucu (saniye cinsinden).
class RestEntryResult {
  final int seconds;
  const RestEntryResult({required this.seconds});
}

/// Alt çekmece açar — saniye seçimi + EKLE/GÜNCELLE.
/// [initialSeconds] verilirse düzenleme modunda açılır.
Future<RestEntryResult?> showRestEntryDrawer(BuildContext context, {int? initialSeconds}) {
  return showModalBottomSheet<RestEntryResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RestEntryDrawerBody(initialSeconds: initialSeconds),
  );
}

class _RestEntryDrawerBody extends StatefulWidget {
  final int? initialSeconds;
  const _RestEntryDrawerBody({this.initialSeconds});

  @override
  State<_RestEntryDrawerBody> createState() => _RestEntryDrawerBodyState();
}

class _RestEntryDrawerBodyState extends State<_RestEntryDrawerBody> {
  late int _seconds;

  @override
  void initState() {
    super.initState();
    _seconds = widget.initialSeconds ?? 30;
  }

  static const int _min = 5;
  static const int _max = 300;
  static const int _step = 5;

  void _increment() {
    setState(() => _seconds = (_seconds + _step).clamp(_min, _max));
  }

  void _decrement() {
    setState(() => _seconds = (_seconds - _step).clamp(_min, _max));
  }

  String get _formattedTime {
    if (_seconds >= 60) {
      final min = _seconds ~/ 60;
      final sec = _seconds % 60;
      return '${min}dk ${sec > 0 ? '${sec}sn' : ''}';
    }
    return '${_seconds}sn';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Drag handle ──
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // ── Başlık ──
              Text(
                'Dinlenme',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 24),

              // ── Alt Başlık ──
              Text(
                'SÜRE (SN)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade400,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),

              // ── Stepper ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Azalt
                  GestureDetector(
                    onTap: _decrement,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Icon(
                        Icons.remove_rounded,
                        size: 28,
                        color: _seconds > _min
                            ? Colors.black
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                  const SizedBox(width: 32),

                  // Değer
                  SizedBox(
                    width: 100,
                    child: Column(
                      children: [
                        Text(
                          '$_seconds',
                          style: GoogleFonts.outfit(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          _formattedTime,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 32),

                  // Artır
                  GestureDetector(
                    onTap: _increment,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 28,
                        color: _seconds < _max
                            ? Colors.black
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ── EKLE butonu ──
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      RestEntryResult(seconds: _seconds),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    widget.initialSeconds != null ? 'GÜNCELLE' : 'EKLE',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
