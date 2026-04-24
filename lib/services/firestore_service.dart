import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/measurement.dart';
import '../models/user_profile.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ── Measurements ─────────────────────────────────────────
  static Future<void> saveMeasurement(Measurement m) async {
    if (_uid == null) return;
    await _db
        .collection('users')
        .doc(_uid)
        .collection('measurements')
        .doc(m.id)
        .set({
          'id': m.id,
          'timestamp': m.timestamp.toIso8601String(),
          'heartRate': m.heartRate,
          'afPrediction': m.afPrediction,
          'confidence': m.confidence,
          'rhythm': m.rhythm,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  static Future<List<Measurement>> getMeasurements() async {
    if (_uid == null) return [];
    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('measurements')
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Measurement(
        id: data['id'],
        timestamp: DateTime.parse(data['timestamp']),
        heartRate: (data['heartRate'] as num).toDouble(),
        afPrediction: data['afPrediction'],
        confidence: data['confidence'],
        rhythm: data['rhythm'],
      );
    }).toList();
  }

  static Stream<List<Measurement>> measurementsStream() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('users')
        .doc(_uid)
        .collection('measurements')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return Measurement(
              id: data['id'],
              timestamp: DateTime.parse(data['timestamp']),
              heartRate: (data['heartRate'] as num).toDouble(),
              afPrediction: data['afPrediction'],
              confidence: data['confidence'],
              rhythm: data['rhythm'],
            );
          }).toList(),
        );
  }

  static Future<void> deleteMeasurement(String id) async {
    if (_uid == null) return;
    await _db
        .collection('users')
        .doc(_uid)
        .collection('measurements')
        .doc(id)
        .delete();
  }

  // ── User Profile ─────────────────────────────────────────
  static Future<UserProfile?> getUserProfile() async {
    if (_uid == null) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    return UserProfile(
      name: data['name'],
      dateOfBirth: DateTime.parse(data['dateOfBirth']),
      gender: data['gender'],
      hasHypertension: data['hasHypertension'],
      hasDiabetes: data['hasDiabetes'],
      hasPriorStroke: data['hasPriorStroke'],
      hasHeartFailure: data['hasHeartFailure'],
      hasVascularDisease: data['hasVascularDisease'],
    );
  }

  // ── Analytics (for admin dashboard) ──────────────────────
  static Future<void> logSession({
    required String userId,
    required DateTime timestamp,
  }) async {
    await _db.collection('sessions').add({
      'userId': userId,
      'timestamp': timestamp.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<Map<String, dynamic>> getAnalytics() async {
    final usersSnap = await _db.collection('users').get();
    final sessionsSnap = await _db.collection('sessions').get();

    int totalAf = 0;
    int totalNormal = 0;

    for (final user in usersSnap.docs) {
      final measurements = await _db
          .collection('users')
          .doc(user.id)
          .collection('measurements')
          .get();
      for (final m in measurements.docs) {
        if (m.data()['afPrediction'] == 1) {
          totalAf++;
        } else {
          totalNormal++;
        }
      }
    }

    return {
      'totalUsers': usersSnap.docs.length,
      'totalSessions': sessionsSnap.docs.length,
      'totalAf': totalAf,
      'totalNormal': totalNormal,
    };
  }

  // Save emergency contact
  static Future<void> saveEmergencyContact({
    required String name,
    required String phone,
  }) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).update({
      'emergencyContactName': name,
      'emergencyContactPhone': phone,
    });
  }

  // Get emergency contact
  static Future<Map<String, String>?> getEmergencyContact() async {
    if (_uid == null) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    final name = data['emergencyContactName'] ?? '';
    final phone = data['emergencyContactPhone'] ?? '';
    if (name.isEmpty || phone.isEmpty) return null;
    return {'name': name, 'phone': phone};
  }

  // Check 7-day AF condition
  static Future<bool> checkSevenDayAFCondition() async {
    if (_uid == null) return false;
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('measurements')
        .orderBy('timestamp', descending: true)
        .get();

    final recentMeasurements = snapshot.docs.where((doc) {
      final timestamp = DateTime.parse(doc.data()['timestamp']);
      return timestamp.isAfter(sevenDaysAgo);
    }).toList();

    // Need at least 3 measurements in 7 days to trigger
    if (recentMeasurements.length < 3) return false;

    // Check if ALL recent measurements are AF
    return recentMeasurements.every((doc) => doc.data()['afPrediction'] == 1);
  }

  // Save last alert time
  static Future<void> saveLastAlertTime(DateTime time) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).update({
      'lastAlertTime': time.toIso8601String(),
    });
  }

  // Get last alert time
  static Future<DateTime?> getLastAlertTime() async {
    if (_uid == null) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    if (!doc.exists) return null;
    final data = doc.data()!;
    final lastAlert = data['lastAlertTime'];
    if (lastAlert == null) return null;
    return DateTime.parse(lastAlert);
  }
}
