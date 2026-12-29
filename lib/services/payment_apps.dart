import 'package:flutter/material.dart';

class PaymentAppInfo {
  const PaymentAppInfo({
    required this.appId,
    required this.displayName,
    required this.country,
    required this.countryLabel,
    required this.currency,
    required this.launchMethod,
    this.upiScheme,
    required this.androidPackage,
    required this.playStoreUrl,
    required this.isPopular,
    required this.isActive,
    required this.displayOrder,
    required this.shortLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.subtitle,
  });

  final String appId;
  final String displayName;
  final String country;
  final String countryLabel;
  final String currency;
  final String launchMethod; // 'upi_intent' | 'qr_and_app_launch'
  final String? upiScheme;
  final String androidPackage;
  final String playStoreUrl;
  final bool isPopular;
  final bool isActive;
  final int displayOrder;
  final String shortLabel;
  final Color badgeBg;
  final Color badgeFg;
  final String subtitle;
}

const List<PaymentAppInfo> kPaymentApps = [
  // India (IN)
  PaymentAppInfo(
    appId: 'google_pay',
    displayName: 'Google Pay',
    country: 'IN',
    countryLabel: 'India',
    currency: 'INR',
    launchMethod: 'upi_intent',
    upiScheme: 'tez://upi/pay',
    androidPackage: 'com.google.android.apps.nbu.paisa.user',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=com.google.android.apps.nbu.paisa.user',
    isPopular: true,
    isActive: true,
    displayOrder: 1,
    shortLabel: 'GPay',
    badgeBg: Color(0xFFE8F0FE),
    badgeFg: Color(0xFF1A73E8),
    subtitle: 'UPI Intent',
  ),
  PaymentAppInfo(
    appId: 'phonepe',
    displayName: 'PhonePe',
    country: 'IN',
    countryLabel: 'India',
    currency: 'INR',
    launchMethod: 'upi_intent',
    upiScheme: 'phonepe://pay',
    androidPackage: 'com.phonepe.app',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=com.phonepe.app',
    isPopular: true,
    isActive: true,
    displayOrder: 2,
    shortLabel: 'Pe',
    badgeBg: Color(0xFFF3E8FF),
    badgeFg: Color(0xFF5F259F),
    subtitle: 'UPI Intent',
  ),
  PaymentAppInfo(
    appId: 'paytm',
    displayName: 'Paytm',
    country: 'IN',
    countryLabel: 'India',
    currency: 'INR',
    launchMethod: 'upi_intent',
    upiScheme: 'paytmmp://pay',
    androidPackage: 'net.one97.paytm',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=net.one97.paytm',
    isPopular: true,
    isActive: true,
    displayOrder: 3,
    shortLabel: 'Paytm',
    badgeBg: Color(0xFFE0F4FF),
    badgeFg: Color(0xFF002970),
    subtitle: 'UPI Intent',
  ),
  PaymentAppInfo(
    appId: 'bhim',
    displayName: 'BHIM',
    country: 'IN',
    countryLabel: 'India',
    currency: 'INR',
    launchMethod: 'upi_intent',
    upiScheme: 'upi://pay',
    androidPackage: 'in.org.npci.upiapp',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=in.org.npci.upiapp',
    isPopular: false,
    isActive: true,
    displayOrder: 4,
    shortLabel: 'BHIM',
    badgeBg: Color(0xFFFFF3E0),
    badgeFg: Color(0xFFE65100),
    subtitle: 'UPI Intent',
  ),

  // Nepal (NP)
  PaymentAppInfo(
    appId: 'esewa',
    displayName: 'eSewa',
    country: 'NP',
    countryLabel: 'Nepal',
    currency: 'NPR',
    launchMethod: 'qr_and_app_launch',
    androidPackage: 'com.f1soft.esewa',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=com.f1soft.esewa',
    isPopular: true,
    isActive: true,
    displayOrder: 5,
    shortLabel: 'eSewa',
    badgeBg: Color(0xFFE8F8EE),
    badgeFg: Color(0xFF41A124),
    subtitle: 'QR & App Launch',
  ),
  PaymentAppInfo(
    appId: 'khalti',
    displayName: 'Khalti',
    country: 'NP',
    countryLabel: 'Nepal',
    currency: 'NPR',
    launchMethod: 'qr_and_app_launch',
    androidPackage: 'com.khalti',
    playStoreUrl: 'https://play.google.com/store/apps/details?id=com.khalti',
    isPopular: true,
    isActive: true,
    displayOrder: 6,
    shortLabel: 'Khalti',
    badgeBg: Color(0xFFF2E7FA),
    badgeFg: Color(0xFF5C2D91),
    subtitle: 'QR & App Launch',
  ),
  PaymentAppInfo(
    appId: 'fonepay',
    displayName: 'Fonepay',
    country: 'NP',
    countryLabel: 'Nepal',
    currency: 'NPR',
    launchMethod: 'qr_and_app_launch',
    androidPackage: 'com.f1soft.fonepay',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=com.f1soft.fonepay',
    isPopular: false,
    isActive: true,
    displayOrder: 7,
    shortLabel: 'Fone',
    badgeBg: Color(0xFFFDECEC),
    badgeFg: Color(0xFFC62828),
    subtitle: 'QR & App Launch',
  ),
  PaymentAppInfo(
    appId: 'connectips',
    displayName: 'connectIPS',
    country: 'NP',
    countryLabel: 'Nepal',
    currency: 'NPR',
    launchMethod: 'qr_and_app_launch',
    androidPackage: 'com.nchl.connectips',
    playStoreUrl:
        'https://play.google.com/store/apps/details?id=com.nchl.connectips',
    isPopular: false,
    isActive: true,
    displayOrder: 8,
    shortLabel: 'cIPS',
    badgeBg: Color(0xFFE6F0FA),
    badgeFg: Color(0xFF1D4ED8),
    subtitle: 'QR & App Launch',
  ),
];

List<PaymentAppInfo> getActivePaymentApps({String country = 'ALL'}) {
  final list = kPaymentApps
      .where((a) => a.isActive && (country == 'ALL' || a.country == country))
      .toList();
  list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  return list;
}
