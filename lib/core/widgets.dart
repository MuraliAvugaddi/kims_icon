// widgets.dart — small building blocks used on every screen (cards, pills, loaders, buttons, dialogs)
import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';

bool isWide(BuildContext c) => MediaQuery.of(c).size.width >= 900;

const EdgeInsets kPagePad = EdgeInsets.fromLTRB(16, 16, 16, 40);

// ---------- card with an optional title ----------
class Panel extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  const Panel({super.key, this.title, this.trailing, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding,
      decoration: BoxDecoration(color: color ?? Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor ?? Brand.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Expanded(child: Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.ink))),
              if (trailing != null) trailing!,
            ]),
          ),
        child,
      ]),
    );
  }
}

// ---------- small coloured label ----------
class Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const Pill(this.text, {super.key, this.bg = Brand.tealSoft, this.fg = Brand.teal});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
      );
}

// ---------- number tile with a coloured left edge ----------
class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final String? sub;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap; // when set, the tile is a button (shows a small arrow)
  const StatTile(this.value, this.label, {super.key, this.sub, this.color = Brand.teal, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Brand.line)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (icon != null)
              Container(
                width: 44,
                height: 44,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: color, size: 23),
              ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: TextStyle(fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, color: onTap != null ? color : Brand.ink)),
                const SizedBox(height: 3),
                Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: .5)),
                if (sub != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(sub!, style: const TextStyle(fontSize: 12, color: Brand.muted))),
                if (onTap != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Tap to see list  →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------- lays children in 1, 2, 3 or 4 equal columns depending on screen width ----------
class Grid extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  final double gap;
  const Grid({super.key, required this.children, this.minWidth = 220, this.gap = 12});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      var cols = ((w + gap) / (minWidth + gap)).floor();
      if (cols < 1) cols = 1;
      final cw = (w - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: cw, child: ch)]);
    });
  }
}

// ---------- loading / error / empty ----------
class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
}

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorBox(this.message, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 40, color: Brand.grey),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
            const SizedBox(height: 12),
            btn('Try again', onRetry, icon: Icons.refresh),
          ]),
        ),
      );
}

class EmptyBox extends StatelessWidget {
  final String text;
  const EmptyBox(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Center(child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted))),
      );
}

// (Loading data is done by the GetX controllers: see lib/controllers/data_controller.dart)

// ---------- buttons ----------
Widget btn(String label, VoidCallback? onTap, {IconData? icon, Color? color, bool ghost = false, bool small = false}) {
  final c = color ?? Brand.teal;
  final pad = EdgeInsets.symmetric(horizontal: small ? 12 : 18, vertical: small ? 8 : 13);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final child = Row(mainAxisSize: MainAxisSize.min, children: [
    if (icon != null) ...[Icon(icon, size: small ? 16 : 18), const SizedBox(width: 6)],
    Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: small ? 13 : 14, fontWeight: FontWeight.w700))),
  ]);
  if (ghost) {
    return OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c), padding: pad, shape: shape), child: child);
  }
  return FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, padding: pad, shape: shape), child: child);
}

// ---------- text fields ----------
InputDecoration dec(String label, {String? hint, Widget? suffix, IconData? icon}) {
  OutlineInputBorder b(Color c, [double w = 1.2]) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF9AAAB4)),
    labelStyle: const TextStyle(color: Brand.muted, fontWeight: FontWeight.w500),
    floatingLabelStyle: const TextStyle(color: Brand.teal, fontWeight: FontWeight.w700),
    prefixIcon: icon == null ? null : Icon(icon, size: 20, color: Brand.muted),
    suffixIcon: suffix,
    filled: true,
    fillColor: const Color(0xFFF8FBFC),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: b(Brand.line),
    enabledBorder: b(const Color(0xFFCFDDE4)),
    disabledBorder: b(Brand.line),
    focusedBorder: b(Brand.teal, 2),
    errorBorder: b(Brand.crimson),
    focusedErrorBorder: b(Brand.crimson, 2),
  );
}

Widget tf(TextEditingController c, String label,
    {TextInputType? type, int lines = 1, bool obscure = false, String? hint, ValueChanged<String>? onChanged, Widget? suffix, TextCapitalization caps = TextCapitalization.none, bool enabled = true, ValueChanged<String>? onSubmitted, IconData? icon}) {
  return TextField(
    controller: c,
    keyboardType: type,
    maxLines: obscure ? 1 : lines,
    obscureText: obscure,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    enabled: enabled,
    textCapitalization: caps,
    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Brand.ink),
    cursorColor: Brand.teal,
    decoration: dec(label, hint: hint, suffix: suffix, icon: icon),
  );
}

// ---------- pick one option (chips) ----------
class ChoiceRow<T> extends StatelessWidget {
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T> onChanged;
  const ChoiceRow({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final e in options.entries)
        ChoiceChip(
          label: Text(e.value),
          selected: value == e.key,
          showCheckmark: false,
          onSelected: (_) => onChanged(e.key),
          selectedColor: Brand.tealSoft,
          backgroundColor: Colors.white,
          side: BorderSide(color: value == e.key ? Brand.teal : Brand.line),
          labelStyle: TextStyle(fontWeight: FontWeight.w600, color: value == e.key ? Brand.teal : Brand.ink),
        ),
    ]);
  }
}

// ---------- Yes / Problem buttons ----------
class YesNo extends StatelessWidget {
  final bool? value;
  final ValueChanged<bool> onChanged;
  final String yes;
  final String no;
  const YesNo({super.key, required this.value, required this.onChanged, this.yes = 'Yes', this.no = 'Problem'});

  Widget _b(String text, bool v, Color color) {
    final sel = value == v;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(v),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: sel ? color : Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: sel ? color : Brand.line)),
        child: Text(text, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: sel ? Colors.white : Brand.muted)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [_b(yes, true, Brand.green), const SizedBox(width: 6), _b(no, false, Brand.crimson)]);
}

// ---------- one coloured bar split into parts ----------
class StackedBar extends StatelessWidget {
  final List<MapEntry<int, Color>> parts;
  final double height;
  const StackedBar(this.parts, {super.key, this.height = 14});

  @override
  Widget build(BuildContext context) {
    final total = parts.fold<int>(0, (s, e) => s + e.key);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: height,
        child: total == 0
            ? Container(color: Brand.greySoft)
            : Row(children: [for (final p in parts) if (p.key > 0) Expanded(flex: p.key, child: Container(color: p.value))]),
      ),
    );
  }
}

// ---------- messages and dialogs ----------
void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 3)));
}

Future<bool> confirmBox(BuildContext c, String title, String msg, {String ok = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: danger ? Brand.crimson : Brand.teal),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}

// Runs a server action and shows the error (or a success message) as a toast. Returns true when it worked.
Future<bool> guard(BuildContext c, Future<void> Function() fn, {String? ok}) async {
  try {
    await fn();
    if (ok != null && c.mounted) toast(c, ok);
    return true;
  } on ApiException catch (e) {
    if (c.mounted) toast(c, e.message);
  } catch (_) {
    if (c.mounted) toast(c, 'Something went wrong. Please try again.');
  }
  return false;
}

Future<T?> showBigSheet<T>(BuildContext c, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: c,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Brand.bg,
    constraints: const BoxConstraints(maxWidth: 760),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: builder,
  );
}

// a tall sheet with a title bar and a close button.
// It has its own ScaffoldMessenger so toasts show INSIDE the sheet (not hidden behind it).
class SheetFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double heightFactor;
  const SheetFrame({super.key, required this.title, this.subtitle, required this.child, this.heightFactor = .92});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * heightFactor;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: h,
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Brand.bg,
            body: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Brand.ink)),
                      if (subtitle != null) Text(subtitle!, style: const TextStyle(color: Brand.muted, fontSize: 13)),
                    ]),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ]),
              ),
              Expanded(child: child),
            ]),
          ),
        ),
      ),
    );
  }
}

// used inside dialogs: run an action, get the error text back (or null when it worked)
Future<String?> tryRun(Future<void> Function() fn) async {
  try {
    await fn();
    return null;
  } on ApiException catch (e) {
    return e.message;
  } catch (_) {
    return 'Something went wrong. Please try again.';
  }
}

class ErrLine extends StatelessWidget {
  final String text;
  const ErrLine(this.text, {super.key});
  @override
  Widget build(BuildContext context) => text.isEmpty
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 10), child: Text(text, style: const TextStyle(color: Brand.crimson, fontWeight: FontWeight.w600)));
}

Widget gap([double h = 12]) => SizedBox(height: h);

// label : value row used in "details" lists
Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: Text(k.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: .3))),
        Expanded(child: Text(v.isEmpty ? '—' : v, style: const TextStyle(fontSize: 14, color: Brand.ink))),
      ]),
    );
