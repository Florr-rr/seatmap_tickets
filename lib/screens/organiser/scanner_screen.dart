import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/event.dart';
import '../../services/ticket_service.dart';
import '../../theme.dart';

/// Door scanner. Each scan runs a Firestore transaction, so two gates
/// scanning the same ticket at once cannot both be let in.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.event});

  final Event event;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  String _gate = 'Gate A';
  bool _busy = false;
  ScanResult? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || _result != null) return;
    final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null) return;

    _busy = true;
    final staff = context.read<AppUser>();
    final svc = context.read<TicketService>();
    ScanResult result;
    try {
      result = await svc.scan(raw: raw, eventId: widget.event.id, staffId: staff.uid, gate: _gate);
    } catch (e) {
      result = ScanResult(
        outcome: ScanOutcome.invalid,
        title: 'SCAN FAILED',
        detail: 'Could not reach the server. Try again.',
      );
    }
    if (!mounted) return;
    setState(() {
      _result = result;
      _busy = false;
    });
  }

  void _dismiss() => setState(() => _result = null);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.event.name),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _gate,
              items: const ['Gate A', 'Gate B', 'Gate C']
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _gate = v ?? _gate),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
          if (_result != null) _ResultOverlay(result: _result!, onNext: _dismiss),
        ],
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({required this.result, required this.onNext});

  final ScanResult result;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final (bg, icon) = switch (result.outcome) {
      ScanOutcome.valid => (const Color(0xFF12A072), Icons.check_circle),
      ScanOutcome.alreadyUsed => (const Color(0xFFC62F3B), Icons.block),
      ScanOutcome.invalid => (const Color(0xFFD98A00), Icons.warning_amber_rounded),
    };
    return Container(
      color: bg,
      padding: const EdgeInsets.all(28),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 96),
            const SizedBox(height: 16),
            Text(result.title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
            if (result.detail != null) ...[
              const SizedBox(height: 10),
              Text(result.detail!,
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.35)),
            ],
            if (result.seatLabel != null) ...[
              const SizedBox(height: 22),
              Text(result.seatLabel!, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            ],
            if (result.holderName != null)
              Text(result.holderName!, style: const TextStyle(color: Colors.white70, fontSize: 17)),
            const SizedBox(height: 36),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.navy),
              onPressed: onNext,
              child: const Text('Scan next'),
            ),
          ],
        ),
      ),
    );
  }
}
