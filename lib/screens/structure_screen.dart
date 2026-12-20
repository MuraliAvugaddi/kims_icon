// structure_screen.dart — the OWNER builds the hospital here.
//
//   Floor  ->  Block (also called Ward: "Block A", "Block B")  ->  Room  ->  Bed
//
// • Add a floor, add a block on that floor (a new block can come any time, "Block A" can exist on every floor).
// • Add rooms: Single / 2 Sharing / 3 Sharing / General Ward (any number of beds, e.g. 10).
// • Open a room: add a bed (A,B,C…), remove a free bed (the room type changes by itself), change the price.
// • The owner decides the price of every room (per bed per day). Empty price = the default price of that room type.
//
// Everything on this screen refreshes by itself every 30 seconds.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

// ---------- a small "type some text" dialog used for rename / add floor / add block ----------
Future<List<String>?> _ask(BuildContext context, String title, List<String> labels, {List<String>? initial, List<bool>? number, String ok = 'Save', String? hint}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _AskDialog(title: title, labels: labels, initial: initial, number: number, ok: ok, hint: hint),
  );
}

class _AskDialog extends StatefulWidget {
  final String title, ok;
  final String? hint;
  final List<String> labels;
  final List<String>? initial;
  final List<bool>? number;
  const _AskDialog({required this.title, required this.labels, this.initial, this.number, required this.ok, this.hint});
  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final List<TextEditingController> _c = [for (var i = 0; i < widget.labels.length; i++) TextEditingController(text: widget.initial != null && i < widget.initial!.length ? widget.initial![i] : '')];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (widget.hint != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(widget.hint!, style: const TextStyle(color: Brand.muted, fontSize: 13))),
            for (var i = 0; i < _c.length; i++) ...[
              tf(_c[i], widget.labels[i], type: widget.number != null && widget.number![i] ? TextInputType.number : null, caps: TextCapitalization.words),
              if (i < _c.length - 1) gap(10),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, [for (final c in _c) c.text.trim()]), child: Text(widget.ok)),
      ],
    );
  }
}

class StructureScreen extends StatelessWidget {
  const StructureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<StructureController>(
      init: StructureController(),
      builder: (c) => c.view((floors, reload) {
        var blocks = 0, rooms = 0, beds = 0, used = 0;
        for (final f in floors) {
          for (final w in asList(f['wards'])) {
            blocks++;
            for (final r in asList(w['rooms'])) {
              rooms++;
              for (final b in asList(r['beds'])) {
                beds++;
                if (str(b['status']) == 'OCCUPIED') used++;
              }
            }
          }
        }
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            Grid(minWidth: 150, children: [
              StatTile('${floors.length}', 'Floors', color: Brand.teal),
              StatTile('$blocks', 'Blocks / wards', color: Brand.blue),
              StatTile('$rooms', 'Rooms', color: Brand.amber),
              StatTile('$beds', 'Beds', sub: '$used in use', color: Brand.crimson),
            ]),
            gap(14),
            Row(children: [
              Expanded(child: Text('Floors, blocks and rooms', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: Brand.ink))),
              btn('Load KIMS 2nd floor', () async {
                if (!await confirmBox(context, 'Build the 2nd floor from the hospital boards?', 'This adds Floor 2 with rooms 201-220 and B, C, D, E, F, G wards (24 rooms, 96 beds). Anything already there is kept. It is safe to tap twice.', ok: 'Build') || !context.mounted) return;
                if (await guard(context, () => Api.post(Endpoints.layoutFloor2), ok: '2nd floor is ready')) await reload();
              }, icon: Icons.apartment_outlined, small: true, ghost: true),
              const SizedBox(width: 8),
              btn('Add floor', () async {
                final v = await _ask(context, 'Add a floor', ['Floor name, e.g. Floor 3', 'Floor number (for order), e.g. 3'], number: [false, true], ok: 'Add floor');
                if (v == null || !context.mounted) return;
                if (await guard(context, () => Api.post(Endpoints.floors, {'name': v[0], 'level': int.tryParse(v[1]) ?? 0}), ok: 'Floor added')) await reload();
              }, icon: Icons.add, small: true),
            ]),
            gap(12),
            if (floors.isEmpty) const Panel(child: EmptyBox('Nothing here yet. Tap "Add floor" to start building your hospital.')),
            for (final f in floors) _FloorPanel(floor: f, reload: reload),
            gap(8),
            const Text('Tip: tap a room to add or remove beds and to change its price.', style: TextStyle(color: Brand.muted, fontSize: 12)),
          ]),
        );
      }),
    );
  }
}

class _FloorPanel extends StatelessWidget {
  final Map<String, dynamic> floor;
  final Future<void> Function() reload;
  const _FloorPanel({required this.floor, required this.reload});

  @override
  Widget build(BuildContext context) {
    final wards = asList(floor['wards']);
    return Panel(
      title: str(floor['name']),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        btn('Add block', () async {
          final v = await _ask(context, 'Add a block on ${str(floor['name'])}', ['Block name, e.g. Block A'], ok: 'Add block', hint: 'Each floor can have its own Block A, Block B… A new block can be added any time.');
          if (v == null || !context.mounted) return;
          if (await guard(context, () => Api.post(Endpoints.wards, {'floorId': str(floor['id']), 'name': v[0]}), ok: 'Block added')) await reload();
        }, icon: Icons.add, small: true, ghost: true),
        PopupMenuButton<String>(
          onSelected: (a) async {
            if (a == 'rename') {
              final v = await _ask(context, 'Rename floor', ['Floor name'], initial: [str(floor['name'])]);
              if (v == null || !context.mounted) return;
              if (await guard(context, () => Api.patch(Endpoints.floor(str(floor['id'])), {'name': v[0]}), ok: 'Renamed')) await reload();
            } else if (a == 'delete') {
              if (!await confirmBox(context, 'Delete ${str(floor['name'])}?', 'Only an empty floor (no blocks) can be deleted.', ok: 'Delete', danger: true) || !context.mounted) return;
              if (await guard(context, () => Api.delete(Endpoints.floor(str(floor['id']))), ok: 'Floor deleted')) await reload();
            }
          },
          itemBuilder: (_) => const [PopupMenuItem(value: 'rename', child: Text('Rename floor')), PopupMenuItem(value: 'delete', child: Text('Delete floor'))],
        ),
      ]),
      child: wards.isEmpty
          ? const Text('No block on this floor yet. Tap "Add block".', style: TextStyle(color: Brand.muted))
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final w in wards) _BlockBox(floor: floor, ward: w, reload: reload)]),
    );
  }
}

class _BlockBox extends StatelessWidget {
  final Map<String, dynamic> floor, ward;
  final Future<void> Function() reload;
  const _BlockBox({required this.floor, required this.ward, required this.reload});

  @override
  Widget build(BuildContext context) {
    final rooms = asList(ward['rooms']);
    final beds = rooms.fold<int>(0, (s, r) => s + asList(r['beds']).length);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Brand.bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(child: Text(str(ward['name']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink))),
          const SizedBox(width: 8),
          Pill('${rooms.length} rooms · $beds beds'),
          const Spacer(),
          TextButton.icon(
            onPressed: () async {
              final moved = await showDialog<bool>(context: context, builder: (_) => _AssignNursesDialog(ward: ward));
              if (moved == true) await reload();
            },
            icon: const Icon(Icons.health_and_safety_outlined, size: 18),
            label: const Text('Nurses'),
          ),
          PopupMenuButton<String>(
            onSelected: (a) async {
              final wid = str(ward['id']);
              if (a == 'rename') {
                final v = await _ask(context, 'Rename block', ['Block name'], initial: [str(ward['name'])]);
                if (v == null || !context.mounted) return;
                if (await guard(context, () => Api.patch(Endpoints.ward(wid), {'name': v[0]}), ok: 'Renamed')) await reload();
              } else if (a == 'price') {
                final v = await _ask(context, 'Price for every room in ${str(ward['name'])}', ['Price per bed per day (₹), empty = default'], number: [true], ok: 'Set price', hint: 'This changes the price of ALL rooms in this block. You can still change one room later.');
                if (v == null || !context.mounted) return;
                final n = int.tryParse(v[0]);
                if (await guard(context, () => Api.post(Endpoints.roomsRate, {'wardId': wid, 'rate': n}), ok: n == null ? 'Back to default prices' : 'Price set for the block')) await reload();
              } else if (a == 'delete') {
                if (!await confirmBox(context, 'Delete ${str(ward['name'])}?', 'Only a block with no rooms can be deleted.', ok: 'Delete', danger: true) || !context.mounted) return;
                if (await guard(context, () => Api.delete(Endpoints.ward(wid)), ok: 'Block deleted')) await reload();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'price', child: Text('Set price for whole block')),
              PopupMenuItem(value: 'rename', child: Text('Rename block')),
              PopupMenuItem(value: 'delete', child: Text('Delete block')),
            ],
          ),
        ]),
        gap(6),
        // the nurses of this block (like the "Nurse name" box on the hospital board)
        if (asList(ward['nurses']).isEmpty)
          const Text('Nurse: not assigned. Tap "Nurses" to choose.', style: TextStyle(color: Brand.crimson, fontSize: 12.5, fontWeight: FontWeight.w600))
        else
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Nurse:', style: TextStyle(color: Brand.muted, fontSize: 12.5)),
            for (final n in asList(ward['nurses'])) Pill(str(n['name']), bg: Brand.greenSoft, fg: Brand.green),
          ]),
        gap(8),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final r in rooms) _RoomTile(room: r, floorName: str(floor['name']), wardName: str(ward['name'])),
          _AddRoomTile(ward: ward, reload: reload),
        ]),
      ]),
    );
  }
}

// ---------- one room as a small card ----------
class _RoomTile extends StatelessWidget {
  final Map<String, dynamic> room;
  final String floorName, wardName;
  const _RoomTile({required this.room, required this.floorName, required this.wardName});

  @override
  Widget build(BuildContext context) {
    final beds = asList(room['beds']);
    final used = beds.where((b) => str(b['status']) == 'OCCUPIED').length;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showBigSheet(context, (_) => _RoomSheet(roomId: str(room['id']), title: '$floorName · $wardName')),
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Room ${str(room['roomNo'])}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.ink)),
            const Spacer(),
            Text('$used/${beds.length}', style: const TextStyle(fontSize: 12, color: Brand.muted, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 2),
          Text(typeName(room['type']), style: const TextStyle(fontSize: 12, color: Brand.muted)),
          const SizedBox(height: 6),
          Wrap(spacing: 3, runSpacing: 3, children: [
            for (final b in beds)
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: statusColor(str(b['status'])), borderRadius: BorderRadius.circular(6)),
                child: Text(str(b['bedNo']), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
          ]),
          const SizedBox(height: 6),
          Text('${inr(intOf(room['rate']))} / bed / day${room['customRate'] == null ? '' : '  ✎'}', style: const TextStyle(fontSize: 11, color: Brand.teal, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ---------- "+ Add rooms" tile ----------
// choose which nurses look after a block. Every patient in the block then gets one of these nurses automatically.
class _AssignNursesDialog extends StatefulWidget {
  final Map<String, dynamic> ward;
  const _AssignNursesDialog({required this.ward});
  @override
  State<_AssignNursesDialog> createState() => _AssignNursesDialogState();
}

class _AssignNursesDialogState extends State<_AssignNursesDialog> {
  List<Map<String, dynamic>>? _nurses;
  late final Set<String> _sel = {for (final n in asList(widget.ward['nurses'])) str(n['id'])};
  String _err = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Api.getList(Endpoints.nurses).then((r) {
      if (mounted) setState(() => _nurses = r);
    }).catchError((e) {
      if (mounted) setState(() => _err = '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nurses of ${str(widget.ward['name'])}'),
      content: SizedBox(
        width: 400,
        child: _nurses == null
            ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Patients of this block are given to these nurses automatically. A nurse can look after more than one block.', style: TextStyle(color: Brand.muted, fontSize: 13)),
                  gap(8),
                  if (_nurses!.isEmpty) const Text('No nurse login yet. Create nurse accounts in Staff Accounts first.', style: TextStyle(color: Brand.crimson)),
                  for (final n in _nurses!)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _sel.contains(str(n['id'])),
                      onChanged: (v) => setState(() => v == true ? _sel.add(str(n['id'])) : _sel.remove(str(n['id']))),
                      title: Text(str(n['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(asList(n['blocks']).isEmpty ? 'No block yet' : asList(n['blocks']).map((b) => str(b['name'])).join(', ')),
                    ),
                  ErrLine(_err),
                ]),
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _busy || _nurses == null
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    final r = await Api.patch(Endpoints.ward(str(widget.ward['id'])), {'nurseIds': _sel.toList()});
                    if (!mounted) return;
                    final moved = intOf(asMap(r)['patientsMoved']);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(moved > 0 ? 'Saved. $moved patient(s) given to these nurses.' : 'Saved.')));
                    Navigator.pop(context, true);
                  } catch (e) {
                    if (mounted) setState(() { _busy = false; _err = '$e'; });
                  }
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AddRoomTile extends StatelessWidget {
  final Map<String, dynamic> ward;
  final Future<void> Function() reload;
  const _AddRoomTile({required this.ward, required this.reload});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final added = await showDialog<bool>(context: context, builder: (_) => _AddRoomsDialog(ward: ward));
        if (added == true) await reload();
      },
      child: Container(
        width: 170,
        height: 106,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.teal, width: 1.4), color: Brand.tealSoft),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.add_circle_outline, color: Brand.teal),
          SizedBox(height: 4),
          Text('Add rooms', style: TextStyle(color: Brand.teal, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}

class _AddRoomsDialog extends StatefulWidget {
  final Map<String, dynamic> ward;
  const _AddRoomsDialog({required this.ward});
  @override
  State<_AddRoomsDialog> createState() => _AddRoomsDialogState();
}

class _AddRoomsDialogState extends State<_AddRoomsDialog> {
  final _no = TextEditingController(), _count = TextEditingController(text: '1'), _beds = TextEditingController(text: '10'), _rate = TextEditingController();
  String _type = 'DOUBLE';
  String _err = '';
  bool _busy = false;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = '';
    });
    final body = <String, dynamic>{'wardId': str(widget.ward['id']), 'roomNo': _no.text.trim(), 'type': _type, 'count': int.tryParse(_count.text.trim()) ?? 1};
    if (_type == 'WARD') body['capacity'] = int.tryParse(_beds.text.trim()) ?? 0;
    final price = int.tryParse(_rate.text.trim());
    if (price != null) body['rate'] = price;
    final e = await tryRun(() => Api.post(Endpoints.rooms, body));
    if (!mounted) return;
    if (e == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _err = e;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add rooms to ${str(widget.ward['name'])}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('What kind of room?', style: TextStyle(fontWeight: FontWeight.w700, color: Brand.muted, fontSize: 13)),
            gap(6),
            ChoiceRow<String>(options: typeNames, value: _type, onChanged: (v) => setState(() => _type = v)),
            gap(12),
            Grid(minWidth: 150, children: [
              tf(_no, 'Room number, e.g. 101', type: TextInputType.text),
              tf(_count, 'How many rooms', type: TextInputType.number),
              if (_type == 'WARD') tf(_beds, 'Beds in the ward (2–40)', type: TextInputType.number),
              tf(_rate, 'Price ₹ per bed per day (empty = default)', type: TextInputType.number),
            ]),
            gap(6),
            Text(_type == 'WARD' ? 'A general ward can have any number of beds, e.g. 10.' : 'Beds are made for you: Single = A · 2 Sharing = A,B · 3 Sharing = A,B,C. You can add or remove beds later.', style: const TextStyle(color: Brand.muted, fontSize: 12)),
            ErrLine(_err),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Adding…' : 'Add rooms')),
      ],
    );
  }
}

// ---------- the room sheet: beds + price ----------
class _RoomSheet extends StatefulWidget {
  final String roomId, title;
  const _RoomSheet({required this.roomId, required this.title});
  @override
  State<_RoomSheet> createState() => _RoomSheetState();
}

class _RoomSheetState extends State<_RoomSheet> {
  final _rate = TextEditingController();
  final _no = TextEditingController();
  String? _loadedFor; // fill the text boxes once per room

  StructureController get _c => Get.find<StructureController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final room = _c.room(widget.roomId);
      if (room == null) {
        // deleted
        return SheetFrame(title: widget.title, heightFactor: .4, child: const EmptyBox('This room was removed.'));
      }
      if (_loadedFor != widget.roomId) {
        _loadedFor = widget.roomId;
        _rate.text = room['customRate'] == null ? '' : str(room['customRate']);
        _no.text = str(room['roomNo']);
      }
      final beds = asList(room['beds']);
      final isWard = room['general'] == true || (room['general'] == null && str(room['type']) == 'WARD');
      return SheetFrame(
        title: 'Room ${str(room['roomNo'])}',
        subtitle: '${widget.title} · ${typeName(room['type'])} · ${beds.length} bed${beds.length == 1 ? '' : 's'}',
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          Panel(
            title: 'Beds',
            trailing: Wrap(spacing: 6, children: [
              btn('Add bed', () => _addBeds(1), icon: Icons.add, small: true),
              if (isWard) btn('Add 5', () => _addBeds(5), icon: Icons.add, small: true, ghost: true),
            ]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [for (final b in beds) _bedChip(b)]),
              gap(10),
              Text(
                isWard ? 'General ward: add as many beds as you need. A free bed has a ✕ — tap it to remove the bed.' : 'Beds change the room type by themselves: 1 bed = Single, 2 = 2 Sharing, 3 = 3 Sharing, 4 or more = Ward. A free bed has a ✕ to remove it.',
                style: const TextStyle(color: Brand.muted, fontSize: 12),
              ),
            ]),
          ),
          Panel(
            title: 'Price',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Now: ${inr(intOf(room['rate']))} per bed per day${room['customRate'] == null ? ' (default for ${typeName(room['type'])})' : ' (your own price)'}', style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.ink)),
              gap(10),
              tf(_rate, 'Your price ₹ per bed per day (empty = default)', type: TextInputType.number),
              gap(10),
              btn('Save price', () async {
                final n = int.tryParse(_rate.text.trim());
                if (await guard(context, () => Api.patch(Endpoints.room(widget.roomId), {'rate': n}), ok: 'Price saved')) await _c.reload(silent: true);
              }, small: true),
              const SizedBox(height: 4),
              const Text('The accountant sees this price when choosing a room. Patients already admitted keep the price they were admitted with.', style: TextStyle(color: Brand.muted, fontSize: 12)),
            ]),
          ),
          Panel(
            title: 'Room number',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tf(_no, 'Room number'),
              gap(10),
              Wrap(spacing: 8, children: [
                btn('Change number', () async {
                  if (await guard(context, () => Api.patch(Endpoints.room(widget.roomId), {'roomNo': _no.text.trim()}), ok: 'Room number changed')) await _c.reload(silent: true);
                }, small: true, ghost: true),
                btn('Delete room', () async {
                  if (!await confirmBox(context, 'Delete room ${str(room['roomNo'])}?', 'All its beds are removed. A room with a patient cannot be deleted.', ok: 'Delete', danger: true) || !context.mounted) return;
                  if (await guard(context, () => Api.delete(Endpoints.room(widget.roomId)), ok: 'Room deleted')) {
                    await _c.reload(silent: true);
                    if (context.mounted) Navigator.pop(context);
                  }
                }, small: true, ghost: true, color: Brand.crimson),
              ]),
            ]),
          ),
        ]),
      );
    });
  }

  Future<void> _addBeds(int n) async {
    if (await guard(context, () => Api.post(Endpoints.roomBeds(widget.roomId), {'count': n}), ok: n == 1 ? 'Bed added' : '$n beds added')) await _c.reload(silent: true);
  }

  Widget _bedChip(Map<String, dynamic> b) {
    final st = str(b['status']);
    final patient = asMap(b['patient']);
    final free = st != 'OCCUPIED';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(color: statusColor(st).withOpacity(.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: statusColor(st))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bed ${str(b['bedNo'])}', style: TextStyle(fontWeight: FontWeight.w800, color: statusColor(st))),
          Text(patient.isNotEmpty ? str(patient['name']) : statusLabel(st), style: const TextStyle(fontSize: 11, color: Brand.muted)),
        ]),
        if (free)
          IconButton(
            tooltip: 'Remove this bed',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18, color: Brand.crimson),
            onPressed: () async {
              if (!await confirmBox(context, 'Remove bed ${str(b['bedNo'])}?', 'The room type will change if the number of beds changes.', ok: 'Remove', danger: true) || !mounted) return;
              if (await guard(context, () => Api.delete(Endpoints.bed(str(b['id']))), ok: 'Bed removed')) await _c.reload(silent: true);
            },
          )
        else
          const SizedBox(width: 8),
      ]),
    );
  }
}
