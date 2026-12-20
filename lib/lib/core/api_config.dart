// api_config.dart — THE ONE PLACE for the server address and every API endpoint.
//
// 1) Live server (Render):         serverUrl = 'https://backend-gbzl.onrender.com'
// 2) Testing on your own PC:       serverUrl = 'http://localhost:3000'   (Chrome on the same PC)
//                                  or your ipconfig number for a phone, for example 'http://192.168.1.5:3000'
//
// The app adds "/api" by itself. You do not need to touch any other file.
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

class ApiConfig {
  // ====== CHANGE THIS LINE ======
  static const String serverUrl = 'https://backend-gbzl.onrender.com';
  // Own PC test:        'http://localhost:3000'
  // Android emulator:   'http://10.0.2.2:3000'
  // ==============================

  // Can also be given when running:  flutter run --dart-define=SERVER_URL=http://192.168.43.3:3000
  static const String _fromBuild = String.fromEnvironment('SERVER_URL');

  /// The address used when the user has not typed another one on the login screen.
  static String get baseUrl {
    // Flutter web build served by the backend itself (https://domain/app/) -> same website
    if (kIsWeb && kReleaseMode) return '${Uri.base.origin}/api';
    final s = _fromBuild.isNotEmpty ? _fromBuild : serverUrl;
    return '${s.replaceAll(RegExp(r'/+$'), '')}/api';
  }
}

/// Every endpoint of the backend, with its name. Screens and controllers never write paths by hand.
class Endpoints {
  // auth
  static const login = '/login';
  static const myPassword = '/me/password';
  static const notifications = '/notifications';
  static const notificationsRead = '/notifications/read';

  // dashboards
  static const overview = '/overview';
  static const board = '/board'; // supervisor: today board
  static const dischargesToday = '/discharges/today';
  static const audit = '/audit';

  // beds, rooms, setup
  static const floors = '/floors';
  static const wards = '/wards';
  static const rooms = '/rooms';
  static const roomsRate = '/rooms/rate'; // bulk price for a block / floor / room type
  static String floor(String id) => '/floors/$id';
  static String ward(String id) => '/wards/$id'; // a ward is also called a block
  static String room(String id) => '/rooms/$id';
  static String roomBeds(String id) => '/rooms/$id/beds'; // POST {count} adds beds
  static String bed(String id) => '/beds/$id'; // DELETE removes a free bed
  static const availability = '/availability';
  static const settings = '/settings';
  static const doctors = '/doctors';
  static String bedStatus(String bedId) => '/beds/$bedId/status';
  static String bedComment(String bedId) => '/beds/$bedId/comment';

  // patients / admissions
  static const admissions = '/admissions';
  static const patients = '/patients';
  static String admission(String id) => '/admissions/$id';
  static String admissionNote(String id) => '/admissions/$id/note';
  static String planDischarge(String id) => '/admissions/$id/plan-discharge';
  static String discharge(String id) => '/admissions/$id/discharge';
  static String transfer(String id) => '/admissions/$id/transfer';
  static String assignNurse(String id) => '/admissions/$id/assign-nurse';

  // people
  static const nurses = '/nurses';
  static const layoutFloor2 = '/layout/floor2';
  static const users = '/users';
  static String user(String id) => '/users/$id';

  // care rounds + issues
  static const careRooms = '/care/rooms';
  static const careRounds = '/care/rounds';
  static const tickets = '/tickets';
  static String ticket(String id) => '/tickets/$id';

  // meals
  static const mealsPreview = '/meals/preview';
  static const mealsFiles = '/meals/files';
  static const mealsLink = '/meals/link';
  static const mealsHistory = '/meals/history';

  // everybody in hospital now (the list behind the Patients number) + its Excel link
  static const patientsToday = '/patients/today';
  static const patientsTodayLink = '/patients/today/link';
}