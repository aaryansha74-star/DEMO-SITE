import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:skyore/models/app_models.dart';
import 'package:skyore/models/user_role.dart';
import 'package:skyore/router/app_router.dart';
import 'package:skyore/main.dart';
import 'package:skyore/screens/admin/admin_home_screen.dart';
import 'package:skyore/screens/manager/manager_home_screen.dart';
import 'package:skyore/screens/manager/manager_institution_detail_screen.dart';
import 'package:skyore/screens/manager/manager_login_screen.dart';
import 'package:skyore/screens/parent/parent_home_screen.dart';
import 'package:skyore/screens/teacher/teacher_home_screen.dart';
import 'package:skyore/state/app_state.dart';
import 'package:skyore/theme/skyore_theme.dart';
import 'package:skyore/utils/formatters.dart';
import 'package:skyore/utils/validators.dart';

void main() {
  group('Formatters and validators', () {
    test('fmtINR and phone/email validation match web rules', () {
      expect(fmtINR(2500), '₹2,500');
      expect(fmtINR(125000), '₹1,25,000');
      expect(SkyoreValidators.validateName('Aarav Sharma'), isNull);
      expect(SkyoreValidators.validateName('Aarav123'), isNotNull);
      expect(SkyoreValidators.validateEmail('admin@skyore.in'), isNull);
      expect(SkyoreValidators.validateEmail('not-an-email'), isNotNull);
      expect(SkyoreValidators.validatePhone('9876543210'), isNull);
      expect(SkyoreValidators.validatePhone('12345'), isNotNull);
    });
  });

  group('End-to-end AppState workflows', () {
    test('register -> manager approve -> admin setup -> fees & void -> parent/teacher', () async {
      final state = AppState();
      await state.init();

      // 1. Register institution
      final reg = await state.registerInstitution(
        institutionName: 'Apex Scholars',
        adminName: 'Meera Nair',
        email: 'meera@apex.edu',
        password: 'password123',
      );
      expect(reg.error, isNull);
      expect(reg.institution, isNotNull);
      final inst = reg.institution!;
      expect(inst.status, InstitutionStatus.pending);

      // Admin cannot log in before manager approval
      final blockedLogin = await state.login(
        role: UserRole.admin,
        identifier: 'meera@apex.edu',
        password: 'password123',
      );
      expect(blockedLogin.success, isFalse);

      // 2. Manager sign in & approve with Starter plan
      await state.signInAsManager('Google');
      expect(state.session.role, UserRole.manager);

      final starter = kSubscriptionPlans.firstWhere((p) => p.id == 'starter');
      await state.approveInstitutionWithPlan(
        inst: inst,
        preset: starter,
        bufferPct: 10,
        durationDays: 30,
      );
      expect(inst.status, InstitutionStatus.approved);
      expect(inst.accessCode, startsWith('SKY-INST-'));
      expect(inst.plan.tier, 'starter');

      // 3. Admin sign in
      await state.signOut();
      final adminLogin = await state.login(
        role: UserRole.admin,
        identifier: 'meera@apex.edu',
        password: 'password123',
      );
      expect(adminLogin.success, isTrue);
      expect(state.session.role, UserRole.admin);

      // Create batch
      final batch = await state.saveBatch(
        name: 'Class 10 Maths',
        subject: 'Mathematics',
        schedule: 'Mon, Wed, Fri • 5:00 PM',
        fee: 2400,
        dueDay: 5,
      );
      expect(state.batches.length, 1);

      // Add student Step 1 & 2
      await state.setDraftStudent(
        DraftStudent(
          name: 'Rohan Kulkarni',
          grade: 'Class 10',
          subjects: 'Mathematics',
          phone: '9876543210',
          batchId: batch.id,
        ),
      );
      final codes = await state.completeAddStudentWithParent(
        parentName: 'Sunita Kulkarni',
        parentPhone: '9876543211',
        parentEmail: 'sunita@example.com',
      );
      expect(codes.length, 1);
      expect(state.activeStudents.length, 1);
      expect(state.activeParents.length, 1);
      expect(state.fees.length, 1);
      expect(state.fees.first.amount, 2400);

      // Record manual payment & void receipt
      final fee = state.fees.first;
      final rcp = await state.recordManualPayment(
        fee: fee,
        amount: 2400,
        method: 'UPI',
        ref: 'UTR123456',
      );
      expect(fee.status, FeeStatus.paid);
      expect(state.receipts.length, 1);

      await state.voidReceipt(receipt: rcp, reason: 'Duplicate entry');
      expect(rcp.status, 'Voided');
      expect(fee.paid, 0);

      // Add teacher & activate accounts
      final teacher = await state.saveTeacher(
        name: 'Arjun Verma',
        phoneDigits: '9988776655',
        email: 'arjun@apex.edu',
        batchIds: [batch.id],
      );
      expect(state.teachers.length, 1);

      await state.signOut();
      final parentErr = await state.activateAccount(
        email: 'sunita@example.com',
        accessCode: codes.first.code,
        password: 'parentpass1',
      );
      expect(parentErr, isNull);
      expect(state.session.role, UserRole.parent);

      await state.signOut();
      final teacherErr = await state.activateAccount(
        email: 'arjun@apex.edu',
        accessCode: teacher.accessCode,
        password: 'teacherpass1',
      );
      expect(teacherErr, isNull);
      expect(state.session.role, UserRole.teacher);

      // Publish & reset legal doc
      final doc = await state.publishLegalDoc(
        kind: 'terms',
        effectiveDate: '28 December 2026',
        content: 'Updated Terms content.',
      );
      expect(doc.version, '1.1');
      await state.resetLegalDoc('terms');
      expect(state.legalDocs.terms.content, isEmpty);
    });
  });

  group('Widget rendering checks', () {
    testWidgets('LoginScreen displays brand, role chips, and auth actions',
        (tester) async {
      final state = AppState();
      await state.init();
      final router = buildAppRouter(state);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: SkyoreApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Log in'), findsWidgets);
      expect(find.text('Sign in to your account.'), findsOneWidget);
      expect(find.text('Institute'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Parent'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
    });

    testWidgets('ManagerLoginScreen renders Google and GitHub sign-in buttons',
        (tester) async {
      final state = AppState();
      await state.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: ManagerLoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Platform Manager'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with GitHub'), findsOneWidget);
      expect(find.text('Authenticated via Firebase Auth'), findsOneWidget);
    });

    testWidgets('All four role portals render without layout overflow',
        (tester) async {
      final state = AppState();
      await state.init();

      final reg = await state.registerInstitution(
        institutionName: 'Beacon Classes',
        adminName: 'Meera Nair',
        email: 'meera@beacon.edu',
        password: 'password123',
      );
      final inst = reg.institution!;
      await state.signInAsManager('Google');

      // Render ManagerHomeScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildSkyoreTheme(),
            home: const ManagerHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Platform Manager'), findsOneWidget);
      expect(find.text('Beacon Classes'), findsOneWidget);

      // Render ManagerInstitutionDetailScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildSkyoreTheme(),
            home: ManagerInstitutionDetailScreen(instId: inst.id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active Usage Quota'), findsOneWidget);
      expect(find.text('Assign / Update Plan'), findsOneWidget);

      // Approve institution & seed batch, student, teacher
      final starter = kSubscriptionPlans.firstWhere((p) => p.id == 'starter');
      await state.approveInstitutionWithPlan(
        inst: inst,
        preset: starter,
        bufferPct: 10,
        durationDays: 30,
      );
      await state.signOut();
      await state.login(
        role: UserRole.admin,
        identifier: 'meera@beacon.edu',
        password: 'password123',
      );
      final batch = await state.saveBatch(
        name: 'Class 10 Science',
        subject: 'Physics',
        schedule: 'Tue, Thu • 6:00 PM',
        fee: 2000,
        dueDay: 5,
      );
      await state.setDraftStudent(
        DraftStudent(
          name: 'Aarav Rao',
          grade: 'Class 10',
          subjects: 'Physics',
          phone: '9876543210',
          batchId: batch.id,
        ),
      );
      final codes = await state.completeAddStudentWithParent(
        parentName: 'Kavita Rao',
        parentPhone: '9876543211',
        parentEmail: 'kavita@example.com',
      );
      final teacher = await state.saveTeacher(
        name: 'Vikram Seth',
        phoneDigits: '9988776655',
        email: 'vikram@beacon.edu',
        batchIds: [batch.id],
      );

      // Render AdminHomeScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildSkyoreTheme(),
            home: const AdminHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Beacon Classes'), findsOneWidget);

      // Activate & render TeacherHomeScreen
      await state.signOut();
      await state.activateAccount(
        email: 'vikram@beacon.edu',
        accessCode: teacher.accessCode,
        password: 'teacherpass1',
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildSkyoreTheme(),
            home: const TeacherHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Vikram'), findsWidgets);

      // Activate & render ParentHomeScreen
      await state.signOut();
      await state.activateAccount(
        email: 'kavita@example.com',
        accessCode: codes.first.code,
        password: 'parentpass1',
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildSkyoreTheme(),
            home: const ParentHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Aarav'), findsWidgets);
    });
  });
}
