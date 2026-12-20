// setup_screen.dart — Health Director: default room prices, nurse limit and doctors.
// (Floors, blocks, rooms and beds are on the "Hospital Structure" screen.)
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/feature_controllers.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<SetupController>(
      init: SetupController(),
      builder: (c) => c.view((d, reload) {
        final doctors = asList(d['doctors']);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: kPagePad, children: [
            _RatesPanel(settings: asMap(d['s']), onSaved: reload),
            _Doctors(doctors: doctors, onDone: reload),
          ]),
        );
      }),
    );
  }
}

// ---------- rates and nurse limit ----------
class _RatesPanel extends StatefulWidget {
  final Map<String, dynamic> settings;
  final Future<void> Function() onSaved;
  const _RatesPanel({required this.settings, required this.onSaved});
  @override
  State<_RatesPanel> createState() => _RatesPanelState();
}

class _RatesPanelState extends State<_RatesPanel> {
  late final Map<String, TextEditingController> _rate = {for (final k in typeOrder) k: TextEditingController(text: str(asMap(widget.settings['rates'])[k]))};
  late final TextEditingController _cap = TextEditingController(text: str(widget.settings['nurseCap'], '9'));

  @override
  Widget build(BuildContext context) {
    return Panel(
      title: 'Default prices and nurse limit',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Default price per bed per day (₹) for each room type. A room with its own price (set on Hospital Structure) ignores these.', style: TextStyle(color: Brand.muted, fontSize: 13)),
        gap(12),
        Grid(minWidth: 180, children: [
          for (final k in typeOrder) tf(_rate[k]!, '${typeName(k)} ₹/day', type: TextInputType.number),
          tf(_cap, 'Max patients per nurse', type: TextInputType.number),
        ]),
        gap(12),
        btn('Save', () async {
          final ok = await guard(
            context,
            () => Api.put(Endpoints.settings, {
              'rates': {for (final k in typeOrder) k: int.tryParse(_rate[k]!.text.trim()) ?? 0},
              'nurseCap': int.tryParse(_cap.text.trim()) ?? 9,
            }),
            ok: 'Saved',
          );
          if (ok) await widget.onSaved();
        }),
      ]),
    );
  }
}

// ---------- doctors ----------
class _Doctors extends StatefulWidget {
  final List<Map<String, dynamic>> doctors;
  final Future<void> Function() onDone;
  const _Doctors({required this.doctors, required this.onDone});
  @override
  State<_Doctors> createState() => _DoctorsState();
}

class _DoctorsState extends State<_Doctors> {
  final _name = TextEditingController(), _spec = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Panel(
      title: 'Doctors',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.doctors.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: [for (final d in widget.doctors) Pill('${str(d['name'])}${str(d['speciality']).isEmpty ? '' : ' · ${str(d['speciality'])}'}')]),
        gap(12),
        tf(_name, 'Doctor name, e.g. Dr. Rao', caps: TextCapitalization.words),
        gap(10),
        tf(_spec, 'Speciality (optional)'),
        gap(12),
        btn('Add doctor', () async {
          if (await guard(context, () => Api.post(Endpoints.doctors, {'name': _name.text.trim(), 'speciality': _spec.text.trim()}), ok: 'Doctor added')) {
            _name.clear();
            _spec.clear();
            await widget.onDone();
          }
        }, small: true),
      ]),
    );
  }
}
