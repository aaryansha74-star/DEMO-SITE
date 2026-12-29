import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../screens/admin/add_student_step1_screen.dart';
import '../screens/admin/add_student_step2_screen.dart';
import '../screens/admin/admin_batches_screen.dart';
import '../screens/admin/admin_fees_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_parents_screen.dart';
import '../screens/admin/admin_students_screen.dart';
import '../screens/admin/admin_teachers_screen.dart';
import '../screens/admin/batch_detail_screen.dart';
import '../screens/admin/create_batch_screen.dart';
import '../screens/admin/import_students_screen.dart';
import '../screens/admin/parent_detail_screen.dart';
import '../screens/admin/receipt_screen.dart';
import '../screens/admin/record_payment_screen.dart';
import '../screens/admin/student_detail_screen.dart';
import '../screens/admin/teacher_detail_screen.dart';
import '../screens/admin/void_payment_screen.dart';
import '../screens/auth/access_codes_ready_screen.dart';
import '../screens/auth/activate_account_screen.dart';
import '../screens/auth/check_your_email_screen.dart';
import '../screens/auth/delete_account_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/parent_reset_help_screen.dart';
import '../screens/auth/pending_approval_screen.dart';
import '../screens/auth/register_institution_screen.dart';
import '../screens/auth/set_new_password_screen.dart';
import '../screens/manager/manager_home_screen.dart';
import '../screens/manager/manager_institution_detail_screen.dart';
import '../screens/manager/manager_login_screen.dart';
import '../screens/parent/parent_account_screen.dart';
import '../screens/parent/parent_feedback_screen.dart';
import '../screens/parent/parent_fees_screen.dart';
import '../screens/parent/parent_home_screen.dart';
import '../screens/teacher/teacher_account_screen.dart';
import '../screens/teacher/teacher_home_screen.dart';
import '../screens/teacher/teacher_notices_screen.dart';
import '../state/app_state.dart';

class SkyoreRoutes {
  static const String login = '/login';
  static const String activate = '/activate';
  static const String register = '/register';
  static const String pendingApproval = '/pending-approval';
  static const String forgotPassword = '/forgot-password';
  static const String checkYourEmail = '/check-your-email';
  static const String setNewPassword = '/set-new-password';
  static const String parentResetHelp = '/parent-reset-help';
  static const String deleteAccount = '/delete-account';
  static const String accessCodesReady = '/access-codes-ready';

  static const String adminHome = '/admin/home';
  static const String adminFees = '/admin/fees';
  static const String adminBatches = '/admin/batches';
  static const String batchCreate = '/admin/batch-create';
  static const String batchDetail = '/admin/batch-detail';
  static const String adminTeachers = '/admin/teachers';
  static const String teacherDetail = '/admin/teacher-detail';
  static const String adminStudents = '/admin/students';
  static const String studentDetail = '/admin/student-detail';
  static const String studentAddStep1 = '/admin/student-add-step1';
  static const String studentAddStep2 = '/admin/student-add-step2';
  static const String studentImport = '/admin/student-import';
  static const String adminParents = '/admin/parents';
  static const String parentDetail = '/admin/parent-detail';
  static const String recordPayment = '/admin/record-payment';
  static const String receipt = '/admin/receipt';
  static const String voidPayment = '/admin/void-payment';

  static const String teacherHome = '/teacher/home';
  static const String teacherNotices = '/teacher/notices';
  static const String teacherAccount = '/teacher/account';

  static const String parentHome = '/parent/home';
  static const String parentFees = '/parent/fees';
  static const String parentFeedback = '/parent/feedback';
  static const String parentAccount = '/parent/account';

  static const String managerLogin = '/manager/login';
  static const String managerHome = '/manager/home';
  static const String managerInstitutionDetail = '/manager/institution-detail';
}

String homeRouteForRole(UserRole? role) {
  switch (role) {
    case UserRole.admin:
      return SkyoreRoutes.adminHome;
    case UserRole.teacher:
      return SkyoreRoutes.teacherHome;
    case UserRole.parent:
      return SkyoreRoutes.parentHome;
    case UserRole.manager:
      return SkyoreRoutes.managerHome;
    case null:
      return SkyoreRoutes.login;
  }
}

GoRouter buildAppRouter(AppState appState) {
  const publicRoutes = <String>{
    SkyoreRoutes.login,
    SkyoreRoutes.activate,
    SkyoreRoutes.register,
    SkyoreRoutes.pendingApproval,
    SkyoreRoutes.forgotPassword,
    SkyoreRoutes.checkYourEmail,
    SkyoreRoutes.setNewPassword,
    SkyoreRoutes.parentResetHelp,
    SkyoreRoutes.managerLogin,
  };

  return GoRouter(
    initialLocation: SkyoreRoutes.login,
    refreshListenable: appState,
    redirect: (BuildContext context, GoRouterState state) {
      final path = state.uri.path;
      final role = appState.session.role;
      final loggedIn = role != null;

      if (!loggedIn) {
        if (!publicRoutes.contains(path)) {
          return SkyoreRoutes.login;
        }
        return null;
      }

      if (publicRoutes.contains(path)) {
        return homeRouteForRole(role);
      }

      if (path == SkyoreRoutes.deleteAccount) {
        return null;
      }

      final allowed = switch (role) {
        UserRole.admin => path.startsWith('/admin/') ||
            path == SkyoreRoutes.accessCodesReady,
        UserRole.teacher => path.startsWith('/teacher/'),
        UserRole.parent => path.startsWith('/parent/'),
        UserRole.manager => path.startsWith('/manager/'),
      };
      if (!allowed) {
        return homeRouteForRole(role);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: SkyoreRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.activate,
        builder: (_, __) => const ActivateAccountScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.register,
        builder: (_, __) => const RegisterInstitutionScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.pendingApproval,
        builder: (_, state) => PendingApprovalScreen(
          instId: state.uri.queryParameters['instId'],
          blocked: state.uri.queryParameters['blocked'] == '1',
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.checkYourEmail,
        builder: (_, state) => CheckYourEmailScreen(
          email: state.uri.queryParameters['email'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.setNewPassword,
        builder: (_, state) => SetNewPasswordScreen(
          sent: state.uri.queryParameters['sent'] == '1',
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.parentResetHelp,
        builder: (_, __) => const ParentResetHelpScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.deleteAccount,
        builder: (_, __) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.accessCodesReady,
        builder: (_, __) => const AccessCodesReadyScreen(),
      ),
      // Admin portal
      GoRoute(
        path: SkyoreRoutes.adminHome,
        builder: (_, __) => const AdminHomeScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.adminFees,
        builder: (_, state) => AdminFeesScreen(
          initialStatus: state.uri.queryParameters['status'],
          verifyFeeId: state.uri.queryParameters['verifyFeeId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.adminBatches,
        builder: (_, __) => const AdminBatchesScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.batchCreate,
        builder: (_, state) => CreateBatchScreen(
          batchId: state.uri.queryParameters['batchId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.batchDetail,
        builder: (_, state) => BatchDetailScreen(
          batchId: state.uri.queryParameters['batchId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.adminTeachers,
        builder: (_, __) => const AdminTeachersScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.teacherDetail,
        builder: (_, state) => TeacherDetailScreen(
          teacherId: state.uri.queryParameters['teacherId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.adminStudents,
        builder: (_, __) => const AdminStudentsScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.studentDetail,
        builder: (_, state) => StudentDetailScreen(
          studentId: state.uri.queryParameters['studentId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.studentAddStep1,
        builder: (_, state) => AddStudentStep1Screen(
          batchId: state.uri.queryParameters['batchId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.studentAddStep2,
        builder: (_, __) => const AddStudentStep2Screen(),
      ),
      GoRoute(
        path: SkyoreRoutes.studentImport,
        builder: (_, state) => ImportStudentsScreen(
          batchId: state.uri.queryParameters['batchId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.adminParents,
        builder: (_, __) => const AdminParentsScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.parentDetail,
        builder: (_, state) => ParentDetailScreen(
          parentId: state.uri.queryParameters['parentId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.recordPayment,
        builder: (_, state) => RecordPaymentScreen(
          feeId: state.uri.queryParameters['feeId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.receipt,
        builder: (_, state) => ReceiptScreen(
          receiptId: state.uri.queryParameters['receiptId'],
        ),
      ),
      GoRoute(
        path: SkyoreRoutes.voidPayment,
        builder: (_, state) => VoidPaymentScreen(
          receiptId: state.uri.queryParameters['receiptId'],
        ),
      ),
      // Teacher portal
      GoRoute(
        path: SkyoreRoutes.teacherHome,
        builder: (_, __) => const TeacherHomeScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.teacherNotices,
        builder: (_, __) => const TeacherNoticesScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.teacherAccount,
        builder: (_, __) => const TeacherAccountScreen(),
      ),
      // Parent portal
      GoRoute(
        path: SkyoreRoutes.parentHome,
        builder: (_, __) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.parentFees,
        builder: (_, __) => const ParentFeesScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.parentFeedback,
        builder: (_, __) => const ParentFeedbackScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.parentAccount,
        builder: (_, __) => const ParentAccountScreen(),
      ),
      // Manager portal
      GoRoute(
        path: SkyoreRoutes.managerLogin,
        builder: (_, __) => const ManagerLoginScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.managerHome,
        builder: (_, __) => const ManagerHomeScreen(),
      ),
      GoRoute(
        path: SkyoreRoutes.managerInstitutionDetail,
        builder: (_, state) => ManagerInstitutionDetailScreen(
          instId: state.uri.queryParameters['instId'] ?? '',
        ),
      ),
    ],
  );
}
