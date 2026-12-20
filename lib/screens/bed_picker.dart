// bed_picker.dart — "Which room do you need?" + "Which bed?"
// Used when admitting a patient and when moving a patient to another bed.
//
// A man and a woman never share a room:
//   • a room with a woman inside is a WOMEN'S room, a room with a man inside is a MEN'S room,
//   • an empty room can take anybody (the first patient decides who the room is for).
// The Accountant can look at men's rooms, women's rooms and empty rooms. A room that does not fit
// the patient is greyed out (and the server refuses it anyway).
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class BedPick {
  final String bedId;
  final String label; // "Room 201 · Bed B · Floor 2"
  final String type;
  final num rate;
  const BedPick(this.bedId, this.label, this.type, this.rate);
}

class BedPicker extends StatefulWidget {
  final void Function(BedPick? pick) onChanged;
  final String? gender; // 'Male' / 'Female' of the patient (null = not chosen yet)
  const BedPicker({super.key, required this.onChanged, this.gender});
  @override
  State<BedPicker> createState() => _BedPickerState();
}

class _BedPickerState extends State<BedPicker> {
  late Future<List<Map<String, dynamic>>> _f = _load();
  String? _type;
  String? _bedId;
  String _show = 'fit'; // fit = rooms this patient can use · men · women · empty

  Future<List<Map<String, dynamic>>> _load() => Api.getList(Endpoints.availability, query: {if (widget.gender != null && widget.gender!.isNotEmpty) 'gender': widget.gender!});

  void _reload() => setState(() {
        _f = _load();
        _type = null;
        _bedId = null;
      });

  bool _showRoom(Map<String, dynamic> r) {
    final g = r['gender']; // 'Male' | 'Female' | null
    switch (_show) {
      case 'men':
        return g == 'Male';
      case 'women':
        return g == 'Female';
      case 'empty':
        return g == null;
      default:
        return r['allowed'] != false;
    }
  }

  int _freeFor(Map<String, dynamic> t) {
    var n = 0;
    for (final r in asList(t['rooms'])) {
      if (r['allowed'] != false) n += asList(r['freeBeds']).length;
    }
    return n;
  }

  Widget _typeCard(Map<String, dynamic> t) {
    final type = str(t['type']);
    final free = _freeFor(t);
    final soon = intOf(t['willFreeToday']);
    final sel = _type == type;
    final ok = free > 0;
    return Opacity(
      opacity: ok ? 1 : .5,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: ok
            ? () {
                setState(() {
                  _type = type;
                  _bedId = null;
                });
                widget.onChanged(null);
              }
            : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: sel ? Brand.tealSoft : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: sel ? Brand.teal : Brand.line, width: sel ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(typeName(type), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Brand.ink)),
            const SizedBox(height: 4),
            Text('$free free', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ok ? Brand.green : Brand.crimson)),
            Text(widget.gender == null ? 'beds' : 'for a ${widget.gender == 'Female' ? 'woman' : 'man'}', style: const TextStyle(color: Brand.muted, fontSize: 12)),
            Text('${inr(intOf(t['rate']))} / day', style: const TextStyle(color: Brand.muted, fontSize: 13)),
            if (soon > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text('+$soon after today\'s discharges', style: const TextStyle(color: Brand.green, fontSize: 12, fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
    );
  }

  Widget _genderPill(dynamic g) {
    if (g == 'Female') return const Pill('Women\'s room', bg: Color(0xFFFCE4F1), fg: Color(0xFFB0206A));
    if (g == 'Male') return const Pill('Men\'s room', bg: Brand.blueSoft, fg: Brand.blue);
    return const Pill('Empty room · anyone', bg: Brand.greenSoft, fg: Brand.green);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _f,
      builder: (context, snap) {
        if (snap.hasError) return ErrorBox('Could not load free rooms', _reload);
        if (!snap.hasData) return const Loading();
        final types = snap.data!;
        final cur = _type == null ? null : types.firstWhere((t) => str(t['type']) == _type, orElse: () => <String, dynamic>{});
        final rooms = cur == null ? <Map<String, dynamic>>[] : asList(cur['rooms']);
        final shownRooms = rooms.where(_showRoom).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (widget.gender == null)
            const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('Choose Male or Female above first. Then only the rooms that fit are shown.', style: TextStyle(color: Brand.amber, fontWeight: FontWeight.w700))),
          Grid(minWidth: 150, gap: 10, children: [for (final t in types) _typeCard(t)]),
          if (cur != null && cur.isNotEmpty) ...[
            gap(14),
            ChoiceRow<String>(
              options: {'fit': widget.gender == null ? 'All rooms' : 'Rooms for this patient', 'men': 'Men\'s rooms', 'women': 'Women\'s rooms', 'empty': 'Empty rooms'},
              value: _show,
              onChanged: (v) => setState(() => _show = v),
            ),
            gap(12),
            const Text('Choose a bed', style: TextStyle(fontWeight: FontWeight.w700, color: Brand.ink)),
            gap(8),
            if (shownRooms.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No room in this list. Try another filter above.', style: TextStyle(color: Brand.muted))),
            for (final r in shownRooms)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: r['allowed'] == false ? Brand.greySoft : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text('Room ${str(r['roomNo'])}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
                    Text('${str(r['floor'])} · ${str(r['ward'])}', style: const TextStyle(color: Brand.muted, fontSize: 12)),
                    if (intOf(r['capacity']) > 1) _genderPill(r['gender']),
                    Pill('${inr(intOf(r['rate']))} / day', bg: Brand.amberSoft, fg: Brand.amber),
                  ]),
                  if (r['allowed'] == false)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('${r['gender'] == 'Female' ? 'A woman is' : 'A man is'} in this room. ${widget.gender == 'Female' ? 'A woman' : 'A man'} cannot be placed here.', style: const TextStyle(color: Brand.crimson, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final b in asList(r['freeBeds']))
                      ChoiceChip(
                        label: Text('Bed ${str(b['bedNo'])}'),
                        selected: _bedId == str(b['id']),
                        showCheckmark: false,
                        selectedColor: Brand.green,
                        backgroundColor: Brand.greenSoft,
                        side: BorderSide.none,
                        labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _bedId == str(b['id']) ? Colors.white : Brand.green),
                        onSelected: r['allowed'] == false
                            ? null
                            : (_) {
                                setState(() => _bedId = str(b['id']));
                                widget.onChanged(BedPick(str(b['id']), 'Room ${str(r['roomNo'])} · Bed ${str(b['bedNo'])} · ${str(r['floor'])}', str(cur['type']), intOf(r['rate'])));
                              },
                      ),
                  ]),
                ]),
              ),
          ],
        ]);
      },
    );
  }
}
