import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'firestore_service.dart';

class AlertService {
  /// Checks if the 7-day AF condition is met and sends SMS alert if so.
  /// Call this after every measurement is saved.
  static Future<void> checkAndAlert({
    required String userName,
    required double heartRate,
    required int confidence,
    required DateTime timestamp,
  }) async {
    // 1. Check if 7-day AF condition is met
    final shouldAlert = await FirestoreService.checkSevenDayAFCondition();
    if (!shouldAlert) return;

    // 2. Get emergency contact
    final contact = await FirestoreService.getEmergencyContact();
    if (contact == null) return;

    // 3. Check cooldown — get last alert time from Firestore
    final lastAlertTime = await FirestoreService.getLastAlertTime();
    if (lastAlertTime != null) {
      final daysSinceLastAlert = DateTime.now()
          .difference(lastAlertTime)
          .inDays;
      if (daysSinceLastAlert < 7) return; // Still in cooldown
    }

    // 4. Save current alert time to Firestore
    await FirestoreService.saveLastAlertTime(DateTime.now());

    // 5. Build SMS message
    final time = DateFormat('d MMM yyyy, h:mm a').format(timestamp);
    final hr = heartRate.toStringAsFixed(0);
    final body =
        'CheckIn Alert: $userName has had irregular heart rhythm detected '
        'every day for the past 7 days.\n'
        'Latest reading: $hr BPM — Possible AF ($confidence% confidence).\n'
        'Time: $time.\n'
        'Please check on them or encourage them to see a health worker.';

    // 6. Open SMS app pre-filled
    final phone = contact['phone']!;
    final uri = Uri.parse('sms:$phone?body=${Uri.encodeComponent(body)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
