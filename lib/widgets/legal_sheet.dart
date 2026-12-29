import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../theme/skyore_theme.dart';
import 'skyore_widgets.dart';

class _LegalSection {
  const _LegalSection({
    this.heading,
    this.subheading,
    this.paragraphs = const [],
    this.bullets = const [],
    this.boxLines = const [],
  });

  final String? heading;
  final String? subheading;
  final List<String> paragraphs;
  final List<String> bullets;
  final List<String> boxLines;
}

List<_LegalSection> _termsSections() => const [
      _LegalSection(
        heading: 'Terms and Conditions – Skyore',
        subheading: 'Last Updated: [Insert Date]',
        paragraphs: [
          'Welcome to Skyore. These Terms and Conditions ("Terms") govern your access to and use of the Skyore website, web application, mobile application, and related services (collectively, the "Platform").',
          'By registering for, accessing, or using Skyore, you confirm that you are at least 18 years old (or of legal age of majority in your jurisdiction) and agree to be bound by these Terms. If you are accepting on behalf of a tuition centre or educational institution, you represent that you have the authority to bind that institution. If you do not agree, please do not use the Platform.',
        ],
      ),
      _LegalSection(
        heading: '1. About Skyore',
        paragraphs: [
          'Skyore is a digital tuition-management platform designed to help tuition centres, educational institutions, teachers, parents, and students manage tuition-related activities.',
          'Depending on the services enabled for an account, the Platform may provide:',
        ],
        bullets: [
          'Student profile and batch management.',
          'Teacher management and batch assignments.',
          'Tuition fee tracking, payment proof submission, and digital receipt records.',
          'Payment statement import and verification tools.',
          'Homework, notices, study materials, and student feedback/remarks.',
          'Attendance tracking (where enabled).',
          'Communication shortcuts and administrative reporting/export tools (such as CSV/Excel).',
        ],
      ),
      _LegalSection(
        heading: '2. Account Registration and Access Codes',
        paragraphs: [
          'Users may need an account or an institution-issued access code to use certain features.',
          'When registering or activating an account, you agree to:',
        ],
        bullets: [
          'Provide accurate, complete, and up-to-date information.',
          'Keep your login credentials and access codes confidential.',
          'Avoid sharing your account with unauthorised individuals.',
          'Notify your institution administrator or Skyore support immediately if you suspect unauthorised access.',
          'Use the Platform only for lawful educational and administrative purposes.',
        ],
      ),
      _LegalSection(
        heading: '3. User Roles and Responsibilities',
        paragraphs: [
          'Tuition Centre Administrators: Administrators are responsible for managing their institution\'s profile, teacher and parent access, student records, fee structures, payment verifications, and compliance with applicable laws (including obtaining required parental/guardian consents for student data).',
          'Teachers and Tutors: Teachers must use the Platform responsibly when posting homework, notices, study materials, and student feedback/remarks, and must ensure they have the right to share any uploaded content.',
          'Parents and Guardians: Parents and guardians are responsible for maintaining account confidentiality, verifying fee and payment details with their institution, and submitting genuine payment proofs.',
          'Students (Where Enabled): Where student access is enabled, students must use their accounts responsibly and must not access or modify information belonging to other users without permission.',
        ],
      ),
      _LegalSection(
        heading: '4. Student Information and Minors\' Data',
        paragraphs: [
          'Skyore allows authorised institutions and teachers to maintain educational and administrative records, which may include student names, class/grade, subjects, contact numbers, fee records, and academic remarks.',
        ],
        bullets: [
          'Institutions and parents/guardians represent that they have all necessary rights and verifiable parental/guardian consent before entering or uploading information relating to minors.',
          'Access to student information must be restricted to authorised individuals only.',
          'Skyore processes this data solely to provide the Platform services and is not responsible for inaccurate data entered by institutions or users.',
        ],
      ),
      _LegalSection(
        heading: '5. Tuition Fees, Payment Proofs, and Verification',
        paragraphs: [
          'Skyore provides software tools to record, track, and verify tuition fee statuses.',
        ],
        bullets: [
          'Skyore is not a bank, payment gateway, or payment aggregator and does not directly hold, process, or settle tuition funds unless explicitly stated through an integrated payment partner.',
          'Fee amounts, preferred payment dates, late fees, and refund policies are determined solely by the respective tuition centre or institution.',
          'When parents submit UPI reference IDs or payment screenshots, or when administrators use PDF statement scanning or manual entry, verification remains the responsibility of the institution.',
          'Skyore does not guarantee the authenticity of uploaded screenshots or the accuracy of automated PDF statement parsing; institutions must independently confirm receipt of funds in their bank/UPI accounts.',
          'Receipts generated on Skyore are administrative payment records issued on behalf of the institution and do not constitute official tax or GST invoices unless separately issued by the institution.',
        ],
      ),
      _LegalSection(
        heading: '6. Platform Access and Availability',
        paragraphs: [
          'Skyore aims to provide reliable access across supported web browsers and mobile devices, but uninterrupted or error-free service is not guaranteed.',
          'Access may occasionally be affected by scheduled maintenance, software updates, internet connectivity issues, server failures, or events beyond our reasonable control. We may update, modify, or discontinue features as necessary.',
        ],
      ),
      _LegalSection(
        heading: '7. Acceptable Use and User Content',
        paragraphs: ['Users must not:'],
        bullets: [
          'Use Skyore for unlawful, fraudulent, or misleading activities.',
          'Upload forged, tampered, or duplicate payment screenshots or reference IDs.',
          'Attempt to access another user\'s or institution\'s account without authorisation.',
          'Manipulate fee, receipt, attendance, or academic records.',
          'Upload copyrighted study materials without permission, or post defamatory, abusive, or harmful content.',
          'Upload malicious files, viruses, or harmful scripts.',
          'Copy, reverse-engineer, scrape, or redistribute the Platform without prior written permission.',
          'Share or misuse exported student, parent, or teacher data (including CSV/Excel exports or external messages) in violation of privacy laws.',
        ],
      ),
      _LegalSection(
        heading: '8. Data Privacy, Security, and Exports',
        paragraphs: [
          'We implement reasonable technical and organisational measures to protect data stored on Skyore.',
          'Our collection, use, storage, and handling of personal information are governed by our Privacy Policy. By using Skyore, you agree to review and comply with our Privacy Policy.',
          'Once data is exported by an institution (e.g., as spreadsheets or receipts) or shared through third-party messaging apps (such as WhatsApp), Skyore is not responsible for the security or handling of that data outside the Platform.',
        ],
      ),
      _LegalSection(
        heading: '9. Intellectual Property',
        paragraphs: [
          'The Skyore name, logo, software, interface, designs, features, and original content are owned by or licensed to [Legal Business Name].',
          'Users may not copy, reproduce, distribute, modify, or commercially exploit the Platform without prior written permission.',
          'Institutions and teachers retain ownership of the content and records they upload, while granting Skyore a limited, non-exclusive licence to host, process, and display that content solely to operate the Platform.',
        ],
      ),
      _LegalSection(
        heading: '10. Third-Party Services',
        paragraphs: [
          'Skyore may rely on third-party providers for hosting, authentication, notifications, messaging links, or payment integrations. Use of third-party services is subject to their respective terms and privacy policies, and Skyore is not responsible for their availability or actions.',
        ],
      ),
      _LegalSection(
        heading: '11. Suspension, Account Deletion, and Data Retention',
        paragraphs: ['We may suspend or restrict access if:'],
        bullets: [
          'A user violates these Terms.',
          'Fraudulent payment proofs or unauthorised activity are suspected.',
          'A security risk is identified.',
          'An institution\'s subscription or payment obligations remain unpaid (where applicable).',
        ],
      ),
      _LegalSection(
        heading: '12. Disclaimer, Limitation of Liability, and Indemnification',
        paragraphs: [
          'Skyore is provided on an "as-is" and "as-available" basis as an administrative support tool. We do not warrant that user-entered data, automated scans, or uninterrupted access will be error-free.',
          'You agree to indemnify and hold harmless [Legal Business Name] and Skyore from any claims, damages, or legal costs arising from your breach of these Terms, unauthorised upload of student/minor data, copyright infringement in uploaded materials, or fee/refund disputes with parents or students.',
        ],
      ),
      _LegalSection(
        heading: '13. Changes to These Terms',
        paragraphs: [
          'We may revise these Terms from time to time. Updated versions will be posted with a revised "Last Updated" date, and where required by law, users will be notified of material changes. Continued use of Skyore after changes take effect constitutes acceptance of the revised Terms.',
        ],
      ),
      _LegalSection(
        heading: '14. Governing Law and Dispute Resolution',
        paragraphs: [
          'These Terms shall be governed by the laws of [Insert Applicable Country, e.g., India]. Any disputes arising out of or relating to these Terms or the Platform shall be subject to the exclusive jurisdiction of the competent courts in [Insert Applicable City/State].',
        ],
      ),
      _LegalSection(
        heading: '15. Contact Information',
        paragraphs: [
          'For questions, concerns, or support regarding these Terms and Conditions, contact:',
        ],
        boxLines: [
          'Skyore ([Legal Business Name])',
          'Email: [Official Support Email]',
          'Website: [Official Website URL]',
          'Business Address: [Registered Business Address]',
        ],
      ),
    ];

List<_LegalSection> _privacySections(String institutionName) => [
      _LegalSection(
        heading: 'Privacy Policy – Skyore',
        paragraphs: [
          'Skyore helps tuition centres (including $institutionName), teachers, parents, and guardians manage student batches, tuition fees, payment proofs, receipts, homework, notices, and academic feedback.',
        ],
      ),
      const _LegalSection(
        heading: '1. Information We Collect',
        bullets: [
          'Account details: names, usernames, email addresses, phone numbers, and institution-issued access codes.',
          'Student and batch records: student name, class/grade, enrolled subjects, batch schedules, and teacher feedback/remarks.',
          'Fee and payment records: monthly fee amounts, payment dates, payment methods, UPI reference IDs, uploaded payment screenshots, and generated receipts.',
        ],
      ),
      const _LegalSection(
        heading: '2. How Information Is Used',
        bullets: [
          'Authenticate administrators, teachers, and linked parents or guardians.',
          'Display fee balances, verify submitted payment proofs, and issue digital payment receipts.',
          'Share classroom homework, notices, study materials, and student feedback from authorised teachers.',
        ],
      ),
      const _LegalSection(
        heading: '3. Access Controls & Minors\' Data',
        paragraphs: [
          'Student information is restricted to authorised institution administrators, assigned teachers, and linked parents or guardians. Institutions are responsible for obtaining required parental or guardian consents before entering student information.',
        ],
      ),
      const _LegalSection(
        heading: '4. Exports, Third-Party Links & Retention',
        paragraphs: [
          'When an institution exports CSV/Excel reports or opens third-party messaging apps (such as WhatsApp), handling of exported files is governed by the institution and those external services. If a parent or user deletes their account, login access is removed while the institution\'s historical financial ledgers and issued receipts may be retained for accounting, audit, and legal compliance.',
        ],
      ),
    ];

String defaultLegalPlainText(String kind, {String institutionName = 'your tuition centre'}) {
  final sections = kind == 'terms'
      ? _termsSections()
      : _privacySections(institutionName);
  final blocks = <String>[];
  for (final s in sections) {
    if (s.heading != null) blocks.add(s.heading!);
    if (s.subheading != null) blocks.add(s.subheading!);
    blocks.addAll(s.paragraphs);
    if (s.bullets.isNotEmpty) {
      blocks.add(s.bullets.map((b) => '- $b').join('\n'));
    }
    if (s.boxLines.isNotEmpty) {
      blocks.add(s.boxLines.join('\n'));
    }
  }
  return blocks.join('\n\n');
}

Future<void> showLegalSheet(
  BuildContext context, {
  required bool isPrivacy,
  LegalDocsState? legalDocs,
  LegalDoc? overrideDoc,
  String institutionName = 'your tuition centre',
}) {
  var activeTab = isPrivacy ? 'privacy' : 'terms';
  final scrollController = ScrollController();

  return openSkyoreSheet<void>(
    context,
    title: activeTab == 'terms' ? 'Terms and Conditions' : 'Privacy Policy',
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final docToUse = (overrideDoc != null &&
                  overrideDoc.content.trim().isNotEmpty &&
                  activeTab == (isPrivacy ? 'privacy' : 'terms'))
              ? overrideDoc
              : (activeTab == 'terms' ? legalDocs?.terms : legalDocs?.privacy);

          final hasCustom = docToUse != null && docToUse.content.trim().isNotEmpty;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SkyoreColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(SkyoreRadii.button),
                  border: Border.all(
                    color: SkyoreColors.slate.withOpacity(0.20),
                  ),
                ),
                child: Row(
                  children: [
                    for (final tab in const [
                      ('privacy', 'Privacy Policy'),
                      ('terms', 'Terms of Service'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setSheetState(() => activeTab = tab.$1);
                            if (scrollController.hasClients) {
                              scrollController.jumpTo(0);
                            }
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: activeTab == tab.$1
                                  ? SkyoreColors.primary
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(SkyoreRadii.md),
                            ),
                            child: Text(
                              tab.$2,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: activeTab == tab.$1
                                        ? Colors.white
                                        : SkyoreColors.onSurfaceMuted,
                                  ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: SkyoreSpacing.md),
              if (hasCustom)
                _buildCustomLegalView(ctx, docToUse)
              else
                _buildStructuredLegalView(
                  ctx,
                  activeTab == 'terms'
                      ? _termsSections()
                      : _privacySections(institutionName),
                ),
              const SizedBox(height: SkyoreSpacing.md),
              ElevatedButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    },
  ).whenComplete(scrollController.dispose);
}

Widget _buildCustomLegalView(BuildContext context, LegalDoc doc) {
  final textTheme = Theme.of(context).textTheme;
  final blocks = doc.content
      .trim()
      .split(RegExp(r'\n{2,}'))
      .map((b) => b.trim())
      .where((b) => b.isNotEmpty)
      .toList();

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SkyoreSpacing.md,
          vertical: SkyoreSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: SkyoreColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(SkyoreRadii.button),
          border: Border.all(color: SkyoreColors.slate.withOpacity(0.15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Version ${doc.version}',
              style: textTheme.bodyMedium?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
            ),
            Text(
              'Effective ${doc.effectiveDate}',
              style: textTheme.bodyMedium?.copyWith(
                color: SkyoreColors.onSurfaceMuted,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: SkyoreSpacing.sm),
      for (final block in blocks) ...[
        Text(
          block,
          style: textTheme.bodyMedium?.copyWith(
            color: SkyoreColors.onSurfaceMuted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: SkyoreSpacing.sm),
      ],
    ],
  );
}

Widget _buildStructuredLegalView(
  BuildContext context,
  List<_LegalSection> sections,
) {
  final textTheme = Theme.of(context).textTheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final s in sections) ...[
        if (s.heading != null) ...[
          Text(
            s.heading!,
            style: s.heading!.startsWith(RegExp(r'\d+\.'))
                ? textTheme.labelLarge
                : textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
        ],
        if (s.subheading != null) ...[
          Text(
            s.subheading!,
            style: textTheme.labelSmall?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: 4),
        ],
        for (final p in s.paragraphs) ...[
          Text(
            p,
            style: textTheme.bodyMedium?.copyWith(
              color: SkyoreColors.onSurfaceMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
        ],
        for (final b in s.bullets)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•  ',
                  style: textTheme.bodyMedium?.copyWith(
                    color: SkyoreColors.onSurfaceMuted,
                  ),
                ),
                Expanded(
                  child: Text(
                    b,
                    style: textTheme.bodyMedium?.copyWith(
                      color: SkyoreColors.onSurfaceMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (s.boxLines.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(SkyoreSpacing.md),
            decoration: BoxDecoration(
              color: SkyoreColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SkyoreRadii.button),
              border: Border.all(color: SkyoreColors.slate.withOpacity(0.20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: s.boxLines
                  .map((l) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          l,
                          style: textTheme.bodyMedium?.copyWith(
                            color: SkyoreColors.onSurfaceMuted,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
        const SizedBox(height: SkyoreSpacing.sm),
      ],
    ],
  );
}
