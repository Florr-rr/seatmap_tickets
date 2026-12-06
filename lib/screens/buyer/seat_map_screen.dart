import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/event.dart';
import '../../models/seat.dart';
import '../../services/seat_service.dart';
import '../../theme.dart';
import 'checkout_screen.dart';

class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({super.key, required this.event});

  final Event event;

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> {
  late final SeatService _seatService;
  late final String _uid;
  late final Stream<List<Seat>> _stream; // created once, never per rebuild
  late String _sectionId = widget.event.sections.first.id;
  Timer? _ticker;

  List<Seat> _mine = const [];
  bool _keepHolds = false; // true while going to checkout or after paying

  @override
  void initState() {
    super.initState();
    _seatService = context.read<SeatService>();
    _uid = context.read<AppUser>().uid;
    _stream = _seatService.watchSeats(widget.event.id);
    // Re-draws the countdown and frees expired holds on screen every second.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    // Leaving without paying gives the seats back for everyone else.
    if (!_keepHolds && _mine.isNotEmpty) {
      _seatService
          .releaseSeats(
            eventId: widget.event.id,
            seatIds: _mine.map((s) => s.id).toList(),
            uid: _uid,
          )
          .catchError((_) {});
    }
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _tap(Seat seat) async {
    final now = DateTime.now();
    switch (seat.stateFor(_uid, now)) {
      case SeatState.taken:
        _snack('Seat ${seat.shortLabel} is taken.');
      case SeatState.mine:
        await _seatService.releaseSeats(
          eventId: widget.event.id,
          seatIds: [seat.id],
          uid: _uid,
        );
      case SeatState.free:
        if (_mine.length >= SeatService.maxSeats) {
          _snack('You can hold at most ${SeatService.maxSeats} seats.');
          return;
        }
        try {
          await _seatService.holdSeats(
            eventId: widget.event.id,
            seatIds: [seat.id],
            uid: _uid,
          );
        } on SeatTakenException {
          _snack('Seat ${seat.shortLabel} was just taken by someone else.');
        } catch (e) {
          _snack('Could not hold that seat. Check your connection.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final money = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(title: const Text('Select your seats')),
      body: StreamBuilder<List<Seat>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Could not load seats.\n${snap.error}', textAlign: TextAlign.center));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final seats = snap.data!;
          final now = DateTime.now();
          _mine = seats.where((s) => s.stateFor(_uid, now) == SeatState.mine).toList();
          final total = _mine.fold<int>(0, (sum, s) => sum + s.price);

          DateTime? expiry;
          for (final s in _mine) {
            final e = s.holdExpiresAt;
            if (e != null && (expiry == null || e.isBefore(expiry))) expiry = e;
          }
          final secondsLeft = expiry == null ? 0 : expiry.difference(now).inSeconds.clamp(0, 9999);

          final section = event.sections.firstWhere((s) => s.id == _sectionId);

          return Column(
            children: [
              _LiveBanner(secondsLeft: _mine.isEmpty ? null : secondsLeft),
              const SizedBox(height: 8),
              const _StageBar(),
              _SectionTabs(
                sections: event.sections,
                selected: _sectionId,
                countFor: (id) => _mine.where((s) => s.sectionId == id).length,
                onPick: (id) => setState(() => _sectionId = id),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    children: [
                      _SeatGrid(
                        seats: seats.where((s) => s.sectionId == section.id).toList(),
                        section: section,
                        uid: _uid,
                        now: now,
                        onTap: _tap,
                      ),
                      const SizedBox(height: 16),
                      const _Legend(),
                    ],
                  ),
                ),
              ),
              _SummaryBar(
                seats: _mine,
                total: money.format(total),
                onContinue: _mine.isEmpty
                    ? null
                    : () async {
                        _keepHolds = true;
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CheckoutScreen(event: event, seats: _mine),
                          ),
                        );
                        // Back from checkout without paying: holds still exist,
                        // so release them again if this screen is closed later.
                        _keepHolds = false;
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveBanner extends StatelessWidget {
  const _LiveBanner({required this.secondsLeft});

  final int? secondsLeft;

  @override
  Widget build(BuildContext context) {
    String? clock;
    if (secondsLeft != null) {
      final m = (secondsLeft! ~/ 60).toString().padLeft(2, '0');
      final s = (secondsLeft! % 60).toString().padLeft(2, '0');
      clock = '$m:$s';
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F8F1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Live: a seat taken by anyone locks for everyone.',
                style: TextStyle(color: Color(0xFF0B6B4D), fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          if (clock != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFFFE9EA), borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer_outlined, size: 15, color: Color(0xFFA3202B)),
                  const SizedBox(width: 4),
                  Text(clock, style: const TextStyle(color: Color(0xFFA3202B), fontWeight: FontWeight.w800, fontSize: 13)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StageBar extends StatelessWidget {
  const _StageBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 6),
      child: Container(
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(40), bottom: Radius.circular(8)),
        ),
        child: const Text('STAGE',
            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 3)),
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    required this.sections,
    required this.selected,
    required this.countFor,
    required this.onPick,
  });

  final List<SeatSection> sections;
  final String selected;
  final int Function(String sectionId) countFor;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,###');
    return SizedBox(
      height: 72,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: sections.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final s = sections[i];
          final on = s.id == selected;
          final n = countFor(s.id);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onPick(s.id),
                child: Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: on ? AppColors.navy : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: on ? AppColors.navy : AppColors.line, width: 1.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 9, height: 9, decoration: BoxDecoration(color: Color(s.color), shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.name.split(' · ').first,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.navy),
                            ),
                          ),
                        ],
                      ),
                      Text(money.format(s.price),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? Colors.white70 : AppColors.muted)),
                    ],
                  ),
                ),
              ),
              if (n > 0)
                Positioned(
                  top: -2,
                  right: -4,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                    child: Text('$n', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SeatGrid extends StatelessWidget {
  const _SeatGrid({
    required this.seats,
    required this.section,
    required this.uid,
    required this.now,
    required this.onTap,
  });

  final List<Seat> seats;
  final SeatSection section;
  final String uid;
  final DateTime now;
  final ValueChanged<Seat> onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <String, List<Seat>>{};
    for (final s in seats) {
      rows.putIfAbsent(s.row, () => []).add(s);
    }
    final keys = rows.keys.toList()..sort();

    return LayoutBuilder(
      builder: (context, c) {
        const labelW = 24.0, gap = 4.0, aisle = 14.0;
        final n = section.seatsPerRow;
        final size = ((c.maxWidth - labelW - aisle - gap * (n - 1)) / n).clamp(20.0, 36.0);

        return Column(
          children: [
            for (final k in keys)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: labelW,
                      child: Text(k,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
                    ),
                    ...(() {
                      final row = rows[k]!..sort((a, b) => a.number.compareTo(b.number));
                      return [
                        for (var i = 0; i < row.length; i++) ...[
                          if (i == row.length ~/ 2) const SizedBox(width: aisle - gap),
                          _SeatTile(seat: row[i], size: size, uid: uid, now: now, onTap: onTap),
                          if (i != row.length - 1) const SizedBox(width: gap),
                        ],
                      ];
                    })(),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.seat,
    required this.size,
    required this.uid,
    required this.now,
    required this.onTap,
  });

  final Seat seat;
  final double size;
  final String uid;
  final DateTime now;
  final ValueChanged<Seat> onTap;

  @override
  Widget build(BuildContext context) {
    final state = seat.stateFor(uid, now);
    final Color bg;
    final Widget child;
    switch (state) {
      case SeatState.mine:
        bg = AppColors.mint;
        child = const Icon(Icons.check, size: 16, color: AppColors.navy);
      case SeatState.taken:
        bg = AppColors.seatTaken;
        child = const Icon(Icons.close, size: 12, color: Color(0xFF7C8499));
      case SeatState.free:
        bg = AppColors.seatFree;
        child = Text('${seat.number}',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.navy));
    }
    final label = '${seat.label}, ${switch (state) {
      SeatState.mine => 'selected',
      SeatState.taken => 'taken',
      SeatState.free => 'available',
    }}';

    return Semantics(
      button: state != SeatState.taken,
      label: label,
      child: GestureDetector(
        onTap: () => onTap(seat),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            boxShadow: state == SeatState.mine
                ? [BoxShadow(color: AppColors.mint.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 3))]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 16, height: 16, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(5))),
            const SizedBox(width: 6),
            Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        );
    return Wrap(
      spacing: 18,
      children: [
        item(AppColors.seatFree, 'Available'),
        item(AppColors.mint, 'Selected'),
        item(AppColors.seatTaken, 'Taken'),
      ],
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.seats, required this.total, required this.onContinue});

  final List<Seat> seats;
  final String total;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x1F0B1530), blurRadius: 30, offset: Offset(0, -10))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 34,
            child: Row(
              children: [
                Text(seats.length == 1 ? '1 seat' : '${seats.length} seats',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(width: 10),
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final s in seats)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFFE6F8F1), borderRadius: BorderRadius.circular(12)),
                          child: Text('${s.sectionId} · ${s.shortLabel}',
                              style: const TextStyle(color: Color(0xFF0B6B4D), fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  Text('$total RWF', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: onContinue,
                  child: Text(onContinue == null ? 'Pick a seat' : 'Continue'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
