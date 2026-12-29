import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_models.dart';
import 'payment_apps.dart';

class PaymentLauncher {
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Uri buildUpiUri({
    required String upiId,
    required String payeeName,
    required num amount,
    String invoiceRef = '',
    String note = '',
    String scheme = 'upi://pay',
  }) {
    final query = <String, String>{
      'pa': upiId.trim(),
      'pn': payeeName.trim().isEmpty ? 'Tuition' : payeeName.trim(),
      if (amount > 0) 'am': amount.toStringAsFixed(2),
      'cu': 'INR',
      if (invoiceRef.trim().isNotEmpty) 'tr': invoiceRef.trim(),
      if (note.trim().isNotEmpty) 'tn': note.trim(),
    };
    final base = scheme.split('?').first;
    final parsed = Uri.parse(base);
    return parsed.replace(queryParameters: query);
  }

  static Future<void> launchPayment({
    required PaymentAppInfo? app,
    required PaymentQrConfig paymentDetails,
    required num amount,
    required String invoiceRef,
    required String note,
    required void Function(String reason) onFallback,
    required void Function(PaymentAppInfo app) onLaunched,
  }) async {
    if (app == null) {
      onFallback('Select a payment app or scan the institution QR below.');
      return;
    }

    if (app.launchMethod == 'upi_intent') {
      final upiId = paymentDetails.upiId.trim();
      if (upiId.isEmpty) {
        onFallback(
          'Institution UPI ID is not configured yet. Use QR or contact the institution.',
        );
        return;
      }
      if (!isAndroid) {
        onFallback(
          'Scan the QR code with ${app.displayName} or copy the UPI ID below.',
        );
        return;
      }

      final uri = buildUpiUri(
        upiId: upiId,
        payeeName: paymentDetails.payeeName,
        amount: amount,
        invoiceRef: invoiceRef,
        note: note,
        scheme: app.upiScheme ?? 'upi://pay',
      );

      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          onLaunched(app);
          return;
        }
        // Fallback to generic upi://pay if app-specific scheme failed
        final genericUri = buildUpiUri(
          upiId: upiId,
          payeeName: paymentDetails.payeeName,
          amount: amount,
          invoiceRef: invoiceRef,
          note: note,
          scheme: 'upi://pay',
        );
        final genericLaunched = await launchUrl(
          genericUri,
          mode: LaunchMode.externalApplication,
        );
        if (genericLaunched) {
          onLaunched(app);
          return;
        }
      } catch (_) {
        // Fall through to QR fallback
      }

      onFallback(
        'Could not open ${app.displayName} directly (or no UPI app installed). Save/scan the QR or copy the UPI ID below.',
      );
      return;
    }

    onFallback(
      isAndroid
          ? 'Save the QR (or copy the ID) and tap "Open ${app.displayName}" to scan from Gallery or paste the ID.'
          : 'Scan the QR with ${app.displayName} on your phone, or copy the ID and amount below.',
    );
  }

  static Future<bool> openExternalPaymentApp(PaymentAppInfo app) async {
    try {
      final storeUri = Uri.parse(app.playStoreUrl);
      return await launchUrl(storeUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openWhatsApp({
    required String phone,
    required String message,
  }) async {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits';
    final uri = Uri.parse(
      'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
