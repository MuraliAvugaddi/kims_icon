// util.dart — small helpers: safe JSON reading, dates, names, money
// The server sends JSON. We keep it as plain Maps and read it with these helpers, so a missing field never crashes the app.

List<Map<String, dynamic>> asList(dynamic x) =>
    x is List ? x.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];

Map<String, dynamic> asMap(dynamic x) => x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};

String str(dynamic x, [String d = '']) => x == null ? d : x.toString();

int intOf(dynamic x, [int d = 0]) => x is num ? x.toInt() : (int.tryParse(str(x)) ?? d);

// ---------- dates (the server sends UTC text; we show phone-local time) ----------
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime? parseDt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'pm' : 'am'}';
}

String fmtDT(dynamic v) {
  final d = parseDt(v);
  if (d == null) return '—';
  return '${d.day} ${_months[d.month - 1]}, ${fmtTime(d)}';
}

String fmtDay(dynamic v) {
  final d = parseDt(v);
  if (d == null) return '—';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String weekdayShort(String ymd) {
  final d = DateTime.tryParse(ymd);
  return d == null ? '' : _days[d.weekday - 1];
}

String ago(dynamic v) {
  final d = parseDt(v);
  if (d == null) return 'not yet';
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'just now';
  if (m < 60) return '$m min ago';
  if (m < 1440) return '${m ~/ 60} h ago';
  return '${m ~/ 1440} d ago';
}

// today / tomorrow as yyyy-mm-dd (used for "plan discharge")
String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ---------- names ----------
const typeNames = {'SINGLE': 'Single', 'DOUBLE': '2 Sharing', 'TRIPLE': '3 Sharing', 'WARD': 'General Ward'};
const typeOrder = ['SINGLE', 'DOUBLE', 'TRIPLE', 'WARD'];
String typeName(dynamic t) => typeNames[str(t)] ?? str(t);


const roleNames = {'DIRECTOR': 'Health Director', 'ACCOUNTS': 'Accounts', 'SUPERVISOR': 'Supervisor', 'NURSE': 'Nurse', 'CARE': 'Patient Care'};
String roleName(dynamic r) => roleNames[str(r)] ?? str(r);

const slotNames = {'MORNING': 'Morning', 'AFTERNOON': 'Afternoon', 'EVENING': 'Evening', 'NIGHT': 'Night'};
const slotHints = {'MORNING': 'before 12 PM', 'AFTERNOON': '12 – 4 PM', 'EVENING': '4 – 8 PM', 'NIGHT': 'after 8 PM'};

// 32400 -> ₹32,400  (Indian grouping: 1,25,000)
String inr(num n) {
  final s = n.round().toString();
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '₹${parts.join(',')},$last3';
}

// "Room 201-B" style text for a patient's location map
String locText(Map<String, dynamic> l) => 'Room ${str(l['room'])}-${str(l['bed'])}';
