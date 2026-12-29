import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_models.dart';
import '../models/user_role.dart';
import '../services/local_storage_service.dart';
import '../utils/file_parsers.dart';
import '../utils/formatters.dart';

class LoginMatch {
  const LoginMatch({
    required this.institution,
    required this.userId,
    required this.name,
  });

  final Institution institution;
  final String userId;
  final String name;
}

class LoginOutcome {
  const LoginOutcome({
    this.success = false,
    this.error,
    this.fieldErrorTarget,
    this.multiMatches = const [],
  });

  final bool success;
  final String? error;
  final String? fieldErrorTarget; // 'identifier' | 'password' | 'alert'
  final List<LoginMatch> multiMatches;
}

class AppState extends ChangeNotifier {
  AppState({LocalStorageService? storage}) : _storage = storage;

  final LocalStorageService? _storage;

  bool _initialized = false;
  bool _isLoading = false;
  String? _errorMessage;
  String _pendingRouteNotice = '';

  SkyoreSession _session = const SkyoreSession();
  String _selectedInstitutionId = '';
  LegalDocsState _legalDocs = const LegalDocsState();
  List<Institution> _institutions = [];

  // UI transient filters (matching window._ / state._ in JS)
  String teacherRecentTypeFilter = 'All';
  String teacherRecentBatchFilter = 'All';
  String parentUpdateFilter = 'All';

  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _session.role != null;
  SkyoreSession get session => _session;
  String get selectedInstitutionId => _selectedInstitutionId;
  LegalDocsState get legalDocs => _legalDocs;
  List<Institution> get institutions => List.unmodifiable(_institutions);

  String takePendingRouteNotice() {
    final msg = _pendingRouteNotice;
    _pendingRouteNotice = '';
    return msg;
  }

  Institution? get activeInstitution {
    if (_session.instituteId.isEmpty) return null;
    for (final i in _institutions) {
      if (i.id == _session.instituteId) return i;
    }
    return null;
  }

  InstituteData get activeData =>
      activeInstitution?.data ?? InstituteData(selectedMonth: formatMonthYear());

  String get institutionName => activeInstitution?.name ?? 'My Institution';
  String get institutionLogo => activeData.institutionLogo;
  String get adminName => activeInstitution?.adminName ?? 'Administrator';
  String get adminEmail => activeInstitution?.adminEmail ?? '';
  String get selectedMonth =>
      activeData.selectedMonth.isNotEmpty
          ? activeData.selectedMonth
          : formatMonthYear();
  PaymentQrConfig get paymentQr => activeData.paymentQr;

  List<Batch> get batches => activeData.batches;
  List<Student> get students => activeData.students;
  List<Student> get activeStudents =>
      activeData.students.where((s) => !s.archived).toList();
  List<ParentAccount> get parents => activeData.parents;
  List<ParentAccount> get activeParents =>
      activeData.parents.where((p) => !p.archived).toList();
  List<TeacherAccount> get teachers => activeData.teachers;
  List<FeeRecord> get fees => activeData.fees;
  List<PaymentReceipt> get receipts => activeData.receipts;
  List<ClassroomUpdate> get classroomUpdates => activeData.classroomUpdates;
  List<AccessCodeEntry> get generatedCodes => activeData.generatedCodes;
  DraftStudent? get draftStudent => activeData.draftStudent;

  Future<void> init() async {
    if (_initialized) return;
    final raw = await _storage?.readRaw();
    if (raw != null) {
      final defaultMonth = formatMonthYear();
      _session = raw['session'] is Map<String, dynamic>
          ? SkyoreSession.fromJson(raw['session'] as Map<String, dynamic>)
          : const SkyoreSession();
      _selectedInstitutionId = (raw['selectedInstitutionId'] ?? '') as String;
      _legalDocs = LegalDocsState.fromJson(
        raw['legalDocs'] as Map<String, dynamic>?,
      );
      _institutions = (raw['institutions'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .where((i) => !const [
                    'inst_apex',
                    'inst_bright',
                    'inst_horizon',
                  ].contains(i['id']))
              .map((i) => Institution.fromJson(i, defaultMonth))
              .toList() ??
          [];

      for (final inst in _institutions) {
        _syncCalendarFeeDates(inst.data);
      }

      // Enforce route access check on restore (matching main.js enforceRouteAccess)
      if (_session.role != null && _session.role != UserRole.manager) {
        final inst = activeInstitution;
        if (inst == null) {
          _session = const SkyoreSession();
        } else if (inst.status != InstitutionStatus.approved) {
          _session = SkyoreSession(pendingInstId: inst.id);
        }
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final payload = <String, dynamic>{
      'legalDocs': _legalDocs.toJson(),
      'session': _session.toJson(),
      'selectedInstitutionId': _selectedInstitutionId,
      'institutions': _institutions.map((i) => i.toJson()).toList(),
    };
    await _storage?.writeRaw(payload);
    notifyListeners();
  }

  // ---- Pure Helpers & Queries (matching js/state.js & js/store.js) ----

  void _syncCalendarFeeDates(InstituteData d, [DateTime? now]) {
    final ref = now ?? DateTime.now();
    for (final f in d.fees) {
      if (f.status == FeeStatus.voided || f.status == FeeStatus.paid) continue;
      final batch = d.batches.cast<Batch?>().firstWhere(
            (b) => b?.id == f.batchId,
            orElse: () => null,
          );
      final dayFromDue =
          int.tryParse(RegExp(r'^\d+').stringMatch(f.dueDate) ?? '');
      final daySource = batch?.dueDay ?? dayFromDue ?? 5;
      final monthStr = f.month.isNotEmpty
          ? f.month
          : (d.selectedMonth.isNotEmpty ? d.selectedMonth : formatMonthYear(ref));
      f.dueDate = formatDueDateForMonth(daySource, monthStr);
      if (f.paid == 0 &&
          (f.status == FeeStatus.pending || f.status == FeeStatus.overdue)) {
        f.status = computePendingOrOverdue(daySource, monthStr, ref);
      }
    }
  }

  int getStudentFee(Student? student, [Batch? batch]) {
    if (student?.customFee != null) return student!.customFee!;
    final b = batch ??
        batches.cast<Batch?>().firstWhere(
              (x) => x?.id == student?.batchId,
              orElse: () => null,
            );
    return b?.fee ?? 2000;
  }

  int batchStudentCount(Batch batch) {
    return activeStudents.where((s) => s.batchId == batch.id).length;
  }

  List<ParentAccount> getStudentParents(Student? student) {
    if (student == null) return const [];
    final ids = student.effectiveParentIds;
    return ids
        .map((id) => parents.cast<ParentAccount?>().firstWhere(
              (p) => p?.id == id,
              orElse: () => null,
            ))
        .whereType<ParentAccount>()
        .toList();
  }

  List<Student> getParentActiveKids(String parentId) {
    return activeStudents
        .where((s) => s.effectiveParentIds.contains(parentId))
        .toList();
  }

  List<Batch> getTeacherBatches(TeacherAccount? teacher) {
    if (teacher == null) return const [];
    return teacher.batchIds
        .map((id) => batches.cast<Batch?>().firstWhere(
              (b) => b?.id == id,
              orElse: () => null,
            ))
        .whereType<Batch>()
        .toList();
  }

  List<TeacherAccount> getBatchTeachers(String batchId) {
    return teachers.where((t) => t.batchIds.contains(batchId)).toList();
  }

  int getStudentDueTotal(String studentId) {
    return fees
        .where((f) => f.studentId == studentId && f.status != FeeStatus.voided)
        .fold(0, (sum, f) => sum + max(0, f.amount - f.paid));
  }

  static InstituteUsage getInstituteUsage(Institution inst) {
    final plan = inst.plan;
    final d = inst.data;
    final studentsUsed = d.students.length;
    final staffUsed = d.teachers.length;
    final bytes = utf8.encode(jsonEncode(d.toJson())).length;
    final storageMbUsed = bytes > 0
        ? max(0.1, (bytes / (1024 * 1024) * 10).round() / 10)
        : 0.0;
    final studentMax = (plan.studentLimit * (1 + plan.bufferPct / 100)).floor();
    final staffMax = (plan.staffLimit * (1 + plan.bufferPct / 100)).floor();
    final studentPct =
        ((studentsUsed / max(1, plan.studentLimit)) * 100).round();
    final staffPct = ((staffUsed / max(1, plan.staffLimit)) * 100).round();
    final storagePct =
        ((storageMbUsed / max(1, plan.storageMb)) * 100).round();

    int? daysLeft;
    if (plan.expiresAt != null) {
      final diffMs = plan.expiresAt! - DateTime.now().millisecondsSinceEpoch;
      daysLeft = (diffMs / 86400000).ceil();
    }
    final isExpired = daysLeft != null && daysLeft <= 0;
    final isExpiringSoon =
        daysLeft != null && daysLeft > 0 && daysLeft <= 7;
    return InstituteUsage(
      plan: plan,
      studentsUsed: studentsUsed,
      staffUsed: staffUsed,
      storageMbUsed: storageMbUsed,
      studentMax: studentMax,
      staffMax: staffMax,
      studentPct: studentPct,
      staffPct: staffPct,
      storagePct: storagePct,
      daysLeft: daysLeft,
      isExpired: isExpired,
      isExpiringSoon: isExpiringSoon,
      isStudentLocked: isExpired || studentsUsed >= studentMax,
      isStaffLocked: isExpired || staffUsed >= staffMax,
    );
  }

  ({bool allowed, String reason}) checkActiveQuota({
    String kind = 'student',
    int extraCount = 1,
  }) {
    final inst = activeInstitution;
    if (inst == null) return (allowed: true, reason: '');
    final u = getInstituteUsage(inst);
    if (u.isExpired) {
      return (
        allowed: false,
        reason:
            'Subscription expired. Renew offline with Skyore Manager to add new members.',
      );
    }
    if (kind == 'staff') {
      if (u.staffUsed + extraCount > u.staffMax) {
        return (
          allowed: false,
          reason:
              'Staff quota reached (${u.staffUsed}/${u.staffMax} max with +${u.plan.bufferPct}% buffer). Contact Skyore Manager to upgrade.',
        );
      }
    } else if (u.studentsUsed + extraCount > u.studentMax) {
      return (
        allowed: false,
        reason:
            'Student quota reached (${u.studentsUsed}/${u.studentMax} max with +${u.plan.bufferPct}% buffer). Contact Skyore Manager to upgrade.',
      );
    }
    return (allowed: true, reason: '');
  }

  // ---- Auth & Onboarding (matching js/auth.js & js/manager.js) ----

  Future<LoginOutcome> login({
    required UserRole role,
    required String identifier,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final val = identifier.trim().toLowerCase();

      if (role == UserRole.admin) {
        final matchedInst = _institutions.cast<Institution?>().firstWhere(
              (i) => i!.adminEmail.toLowerCase() == val,
              orElse: () => null,
            );
        if (matchedInst == null) {
          return const LoginOutcome(
            error: 'No institute registered with this email',
            fieldErrorTarget: 'identifier',
          );
        }
        if (matchedInst.adminPassword != password) {
          return const LoginOutcome(
            error: 'Incorrect password',
            fieldErrorTarget: 'password',
          );
        }
        return await completeLogin(
          role: UserRole.admin,
          inst: matchedInst,
        );
      }

      final roleLabel = role == UserRole.teacher ? 'Teacher' : 'Parent';
      final rawMatches = <({Institution inst, String id, String name, String status, String password, bool archived})>[];

      for (final inst in _institutions) {
        if (role == UserRole.teacher) {
          for (final t in inst.data.teachers) {
            if (t.username.toLowerCase() == val ||
                (t.email.isNotEmpty && t.email.toLowerCase() == val)) {
              rawMatches.add((
                inst: inst,
                id: t.id,
                name: t.name,
                status: t.status,
                password: t.password,
                archived: t.archived,
              ));
            }
          }
        } else {
          for (final p in inst.data.parents) {
            if (p.username.toLowerCase() == val ||
                (p.email.isNotEmpty && p.email.toLowerCase() == val)) {
              rawMatches.add((
                inst: inst,
                id: p.id,
                name: p.name,
                status: p.status,
                password: p.password,
                archived: p.archived,
              ));
            }
          }
        }
      }

      if (rawMatches.isEmpty) {
        return LoginOutcome(
          error: '$roleLabel account not found',
          fieldErrorTarget: 'identifier',
        );
      }

      final nonArchived = rawMatches.where((m) => !m.archived).toList();
      if (nonArchived.isEmpty) {
        return LoginOutcome(
          error:
              "Your child's batch has ended and this account is archived. Please contact ${rawMatches.first.inst.name} for past receipts or re-enrollment.",
          fieldErrorTarget: 'alert',
        );
      }

      final activated = nonArchived
          .where((m) => m.status == 'Active' && m.password.isNotEmpty)
          .toList();
      if (activated.isEmpty) {
        return const LoginOutcome(
          error:
              'Account not activated yet. Tap "First time? Use your access code" below.',
          fieldErrorTarget: 'alert',
        );
      }

      final passMatches =
          activated.where((m) => m.password == password).toList();
      if (passMatches.isEmpty) {
        return const LoginOutcome(
          error: 'Incorrect password',
          fieldErrorTarget: 'password',
        );
      }

      if (passMatches.length == 1) {
        final m = passMatches.first;
        return await completeLogin(
          role: role,
          inst: m.inst,
          userId: m.id,
        );
      }

      return LoginOutcome(
        multiMatches: passMatches
            .map(
              (m) => LoginMatch(
                institution: m.inst,
                userId: m.id,
                name: m.name,
              ),
            )
            .toList(),
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<LoginOutcome> completeLogin({
    required UserRole role,
    required Institution inst,
    String userId = '',
  }) async {
    if (inst.status != InstitutionStatus.approved) {
      final msg = inst.status == InstitutionStatus.rejected
          ? 'Access for ${inst.name} has been revoked or declined.'
          : '${inst.name} is pending approval or currently paused by Skyore.';
      return LoginOutcome(error: msg, fieldErrorTarget: 'alert');
    }

    if (role == UserRole.admin) {
      _session = SkyoreSession(role: UserRole.admin, instituteId: inst.id);
    } else if (role == UserRole.teacher) {
      _session = SkyoreSession(
        role: UserRole.teacher,
        instituteId: inst.id,
        teacherId: userId,
      );
    } else {
      final child = inst.data.students.cast<Student?>().firstWhere(
            (s) => !s!.archived && s.effectiveParentIds.contains(userId),
            orElse: () => null,
          );
      _session = SkyoreSession(
        role: UserRole.parent,
        instituteId: inst.id,
        parentId: userId,
        childId: child?.id ?? '',
      );
    }
    _syncCalendarFeeDates(inst.data);
    await _save();
    return const LoginOutcome(success: true);
  }

  Future<String?> activateAccount({
    required String email,
    required String accessCode,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final u = email.trim().toLowerCase();
      final c = accessCode.trim().toUpperCase();

      for (final inst in _institutions) {
        final teacher = inst.data.teachers.cast<TeacherAccount?>().firstWhere(
              (t) =>
                  t!.email.toLowerCase() == u &&
                  t.accessCode.toUpperCase() == c,
              orElse: () => null,
            );
        if (teacher != null) {
          if (inst.status != InstitutionStatus.approved) {
            return inst.status == InstitutionStatus.rejected
                ? 'Access for ${inst.name} has been revoked.'
                : '${inst.name} is currently paused or pending approval.';
          }
          teacher.status = 'Active';
          teacher.password = password;
          _session = SkyoreSession(
            role: UserRole.teacher,
            instituteId: inst.id,
            teacherId: teacher.id,
          );
          await _save();
          return null;
        }

        final parent = inst.data.parents.cast<ParentAccount?>().firstWhere(
              (p) =>
                  p!.email.toLowerCase() == u &&
                  p.accessCode.toUpperCase() == c,
              orElse: () => null,
            );
        if (parent != null) {
          if (inst.status != InstitutionStatus.approved) {
            return inst.status == InstitutionStatus.rejected
                ? 'Access for ${inst.name} has been revoked.'
                : '${inst.name} is currently paused or pending approval.';
          }
          parent.status = 'Active';
          parent.password = password;
          final child = inst.data.students.cast<Student?>().firstWhere(
                (s) => !s!.archived && s.effectiveParentIds.contains(parent.id),
                orElse: () => null,
              );
          _session = SkyoreSession(
            role: UserRole.parent,
            instituteId: inst.id,
            parentId: parent.id,
            childId: child?.id ?? '',
          );
          await _save();
          return null;
        }
      }
      return 'No matching account for this email and access code';
    } finally {
      _setLoading(false);
    }
  }

  Future<({Institution? institution, String? error})> registerInstitution({
    required String institutionName,
    required String adminName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final dup = _institutions.any(
        (i) => i.adminEmail.toLowerCase() == email.trim().toLowerCase(),
      );
      if (dup) {
        return (
          institution: null,
          error: 'An institution with this email is already registered',
        );
      }
      final newId =
          'inst_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}_${Random().nextInt(999)}';
      final entry = Institution(
        id: newId,
        name: institutionName.trim(),
        adminName: adminName.trim(),
        adminEmail: email.trim(),
        adminPassword: password,
        status: InstitutionStatus.pending,
        registeredAt: formatCalendarDate(),
        data: InstituteData(selectedMonth: formatMonthYear()),
      );
      _institutions.insert(0, entry);
      _session = _session.copyWith(pendingInstId: newId);
      await _save();
      return (institution: entry, error: null);
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> initiatePasswordReset(String email) async {
    final targetEmail = email.trim().toLowerCase();
    ResetTarget? target;
    for (final inst in _institutions) {
      if (inst.adminEmail.toLowerCase() == targetEmail) {
        target = ResetTarget(
          instituteId: inst.id,
          type: 'admin',
          userId: inst.id,
        );
        break;
      }
      final t = inst.data.teachers.cast<TeacherAccount?>().firstWhere(
            (x) => x!.email.toLowerCase() == targetEmail,
            orElse: () => null,
          );
      if (t != null) {
        target = ResetTarget(
          instituteId: inst.id,
          type: 'teacher',
          userId: t.id,
        );
        break;
      }
      final p = inst.data.parents.cast<ParentAccount?>().firstWhere(
            (x) => x!.email.toLowerCase() == targetEmail,
            orElse: () => null,
          );
      if (p != null) {
        target = ResetTarget(
          instituteId: inst.id,
          type: 'parent',
          userId: p.id,
        );
        break;
      }
    }
    if (target == null) return false;
    _session = _session.copyWith(resetTarget: target);
    await _save();
    return true;
  }

  Future<void> completePasswordReset(String newPassword) async {
    final rt = _session.resetTarget;
    if (rt != null) {
      final inst = _institutions.cast<Institution?>().firstWhere(
            (i) => i?.id == rt.instituteId,
            orElse: () => null,
          );
      if (inst != null) {
        if (rt.type == 'admin') {
          inst.adminPassword = newPassword;
        } else if (rt.type == 'teacher') {
          for (final t in inst.data.teachers) {
            if (t.id == rt.userId) t.password = newPassword;
          }
        } else {
          for (final p in inst.data.parents) {
            if (p.id == rt.userId) p.password = newPassword;
          }
        }
      }
      _session = _session.copyWith(clearResetTarget: true);
      await _save();
    }
    _pendingRouteNotice = 'Password updated. Please log in.';
  }

  Future<void> signInAsManager(String providerLabel) async {
    _session = SkyoreSession(
      role: UserRole.manager,
      founderId: 'mgr_${providerLabel.toLowerCase()}',
      founderName: 'Manager',
    );
    await _save();
  }

  Future<void> signOut() async {
    _session = const SkyoreSession();
    _errorMessage = null;
    await _save();
  }

  // ---- Admin Institution Settings ----

  Future<void> updateInstitutionLogo(String dataUrl) async {
    final inst = activeInstitution;
    if (inst == null) return;
    inst.data.institutionLogo = dataUrl;
    await _save();
  }

  Future<void> updatePaymentQr(PaymentQrConfig config) async {
    final inst = activeInstitution;
    if (inst == null) return;
    inst.data.paymentQr = config;
    await _save();
  }

  Future<void> setSelectedMonth(String month) async {
    final inst = activeInstitution;
    if (inst == null) return;
    inst.data.selectedMonth = month;
    await _save();
  }

  // ---- Batches ----

  Future<Batch> saveBatch({
    String? batchId,
    required String name,
    required String subject,
    required String schedule,
    required int fee,
    required int dueDay,
  }) async {
    final d = activeData;
    final existing = batchId != null
        ? d.batches.cast<Batch?>().firstWhere(
              (b) => b?.id == batchId,
              orElse: () => null,
            )
        : null;
    if (existing != null) {
      existing.name = name;
      existing.subject = subject;
      existing.schedule = schedule;
      existing.fee = fee;
      existing.dueDay = dueDay.clamp(1, 28);
      _syncCalendarFeeDates(d);
      await _save();
      return existing;
    }
    final ts = DateTime.now().millisecondsSinceEpoch.toString();
    final id = 'b${d.batches.length + 1}_${ts.substring(ts.length - 3)}';
    final created = Batch(
      id: id,
      name: name,
      subject: subject,
      schedule: schedule,
      fee: fee,
      dueDay: dueDay.clamp(1, 28),
    );
    d.batches.add(created);
    d.selectedBatchId = id;
    await _save();
    return created;
  }

  Future<void> deleteBatch(String batchId) async {
    final d = activeData;
    d.batches.removeWhere((b) => b.id == batchId);
    for (final s in d.students) {
      if (s.batchId == batchId) s.batchId = '';
    }
    await _save();
  }

  BatchClosePreview computeBatchClosePreview(String batchId) {
    final batchStudents =
        activeStudents.where((s) => s.batchId == batchId).toList();
    final batchStudentIds = batchStudents.map((s) => s.id).toSet();
    final batchParentIds = <String>{};
    for (final s in batchStudents) {
      batchParentIds.addAll(s.effectiveParentIds);
    }

    final onlyThisBatchParents = <ParentAccount>[];
    final sharedParents = <ParentAccount>[];
    for (final p in activeParents) {
      if (!batchParentIds.contains(p.id)) continue;
      final otherActiveKids = activeStudents.where((s) =>
          !batchStudentIds.contains(s.id) &&
          s.effectiveParentIds.contains(p.id));
      if (otherActiveKids.isNotEmpty) {
        sharedParents.add(p);
      } else {
        onlyThisBatchParents.add(p);
      }
    }

    var unpaidTotal = 0;
    var unpaidCount = 0;
    for (final s in batchStudents) {
      final due = getStudentDueTotal(s.id);
      unpaidTotal += due;
      if (due > 0) unpaidCount++;
    }
    return BatchClosePreview(
      batchStudents: batchStudents,
      onlyThisBatchParents: onlyThisBatchParents,
      sharedParents: sharedParents,
      unpaidTotal: unpaidTotal,
      unpaidCount: unpaidCount,
    );
  }

  Future<String> closeBatch({
    required Batch batch,
    required String studentAction, // 'archive' | 'move' | 'keep' | 'delete'
    required String parentAction, // 'archive' | 'delete' | 'keep'
    String targetBatchId = '',
    bool removeBatch = true,
  }) async {
    final d = activeData;
    final preview = computeBatchClosePreview(batch.id);
    final stuCount = preview.batchStudents.length;
    final onlyCount = preview.onlyThisBatchParents.length;

    if (studentAction == 'archive') {
      for (final s in preview.batchStudents) {
        _archiveStudentRecord(s, reason: 'Closed batch: ${batch.name}');
      }
    } else if (studentAction == 'move' && targetBatchId.isNotEmpty) {
      for (final s in preview.batchStudents) {
        s.batchId = targetBatchId;
      }
    } else if (studentAction == 'keep') {
      for (final s in preview.batchStudents) {
        s.batchId = '';
      }
    } else if (studentAction == 'delete') {
      final toDel = d.students.where((s) => s.batchId == batch.id).toList();
      for (final s in toDel) {
        _removeStudentById(d, s.id);
      }
    }

    if (parentAction == 'archive') {
      for (final p in preview.onlyThisBatchParents) {
        _archiveParentRecord(p);
      }
    } else if (parentAction == 'delete') {
      final batchParentIds =
          preview.onlyThisBatchParents.map((p) => p.id).toSet();
      final toRemove = d.parents
          .where((p) =>
              batchParentIds.contains(p.id) ||
              (p.archived &&
                  !d.students.any(
                    (s) => s.effectiveParentIds.contains(p.id),
                  )))
          .map((p) => p.id)
          .toList();
      for (final pid in toRemove) {
        _removeParentById(d, pid);
      }
    }

    if (removeBatch) {
      d.batches.removeWhere((b) => b.id == batch.id);
      for (final s in d.students) {
        if (s.batchId == batch.id) s.batchId = '';
      }
    }

    await _save();

    final parts = <String>[];
    if (stuCount > 0) {
      if (studentAction == 'archive') parts.add('archived $stuCount students');
      if (studentAction == 'move') parts.add('moved $stuCount students');
      if (studentAction == 'delete') parts.add('deleted $stuCount students');
    }
    if (onlyCount > 0 && parentAction != 'keep') {
      parts.add(
        '${parentAction == 'archive' ? 'archived' : 'deleted'} $onlyCount parents',
      );
    }
    return parts.isNotEmpty
        ? 'Closed ${batch.name}: ${parts.join(', ')}'
        : 'Closed ${batch.name}';
  }

  // ---- Students ----

  Future<void> setDraftStudent(DraftStudent? draft, {String? selectedBatchId}) async {
    final d = activeData;
    d.draftStudent = draft;
    if (selectedBatchId != null) d.selectedBatchId = selectedBatchId;
    await _save();
  }

  Future<List<AccessCodeEntry>> completeAddStudentWithParent({
    required String parentName,
    required String parentPhone,
    required String parentEmail,
  }) async {
    final d = activeData;
    final defaultBatch = d.batches.cast<Batch?>().firstWhere(
          (b) => b?.id == d.selectedBatchId,
          orElse: () => d.batches.isNotEmpty ? d.batches.first : null,
        );
    final draft = d.draftStudent ??
        DraftStudent(
          name: 'Student',
          grade: 'Class 10',
          subjects: defaultBatch?.subject ?? 'General',
          phone: '',
          batchId: defaultBatch?.id ?? '',
        );
    final batch = d.batches.cast<Batch?>().firstWhere(
          (b) => b?.id == draft.batchId,
          orElse: () => defaultBatch,
        );
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final suffix = stamp.substring(max(0, stamp.length - 5));
    final pid = 'p_$suffix';
    final sid = 's_$suffix';
    final code = makeCode();
    final username = makeUsername(parentName, d.parents.map((p) => p.username));

    d.parents.insert(
      0,
      ParentAccount(
        id: pid,
        name: parentName,
        username: username,
        phone: formatIndianPhone(parentPhone),
        email: parentEmail,
        status: 'Code pending',
        accessCode: code,
      ),
    );
    final newStu = Student(
      id: sid,
      name: draft.name,
      grade: draft.grade,
      subjects: draft.subjects,
      phone: draft.phone.isNotEmpty ? formatIndianPhone(draft.phone) : '',
      batchId: batch?.id ?? '',
      parentId: pid,
      parentIds: [pid],
    );
    d.students.insert(0, newStu);

    final feeMonth = selectedMonth;
    final dueDay = batch?.dueDay ?? 5;
    d.fees.insert(
      0,
      FeeRecord(
        id: 'f_$suffix',
        studentId: sid,
        batchId: batch?.id ?? '',
        month: feeMonth,
        dueDate: formatDueDateForMonth(dueDay, feeMonth),
        amount: getStudentFee(newStu, batch),
        paid: 0,
        status: computePendingOrOverdue(dueDay, feeMonth),
      ),
    );
    d.generatedCodes = [
      AccessCodeEntry(parentName: parentName, username: username, code: code),
    ];
    d.draftStudent = null;
    d.selectedStudentId = sid;
    await _save();
    return d.generatedCodes;
  }

  Future<({int imported, int duplicates, int missingBatch, List<AccessCodeEntry> codes})>
      importStudents({
    required List<ImportedStudentRow> rows,
    required Batch defaultBatch,
    required bool autoCreateBatches,
  }) async {
    final d = activeData;
    final validRows = rows.where((r) => r.valid).toList();
    final newCodes = <AccessCodeEntry>[];
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    var skippedMissingBatch = 0;
    var skippedDuplicates = 0;

    String normPhone(String p) {
      final dig = p.replaceAll(RegExp(r'\D'), '');
      return dig.length > 10 ? dig.substring(dig.length - 10) : dig;
    }

    for (var idx = 0; idx < validRows.length; idx++) {
      final r = validRows[idx];
      final dup = d.students.any((s) =>
          !s.archived &&
          s.name.trim().toLowerCase() == r.name.trim().toLowerCase() &&
          normPhone(s.phone) == normPhone(r.phone));
      if (dup) {
        skippedDuplicates++;
        continue;
      }

      Batch? targetBatch = defaultBatch;
      if (r.batchName.isNotEmpty) {
        final matched = d.batches.cast<Batch?>().firstWhere(
              (b) => b!.name.toLowerCase() == r.batchName.toLowerCase(),
              orElse: () => null,
            );
        if (matched != null) {
          targetBatch = matched;
        } else if (autoCreateBatches) {
          targetBatch = Batch(
            id: 'b_imp_${stamp}_${d.batches.length + 1}',
            name: r.batchName,
            subject: r.batchName,
            schedule: 'Mon · Wed · Fri · 4:00 PM',
            fee: defaultBatch.fee,
            dueDay: defaultBatch.dueDay,
          );
          d.batches.add(targetBatch);
        } else {
          skippedMissingBatch++;
          continue;
        }
      }

      final pid = 'p_imp_${stamp}_$idx';
      final sid = 's_imp_${stamp}_$idx';
      final pName =
          r.parentName.isNotEmpty ? r.parentName : '${r.name.split(' ').first} Parent';
      final code = makeCode();
      final username = makeUsername(pName, d.parents.map((p) => p.username));
      final formattedPh = formatIndianPhone(r.phone);

      d.parents.insert(
        0,
        ParentAccount(
          id: pid,
          name: pName,
          username: username,
          phone: formattedPh,
          email: r.email,
          status: 'Code pending',
          accessCode: code,
        ),
      );
      d.students.insert(
        0,
        Student(
          id: sid,
          name: r.name,
          grade: r.grade,
          subjects: targetBatch.subject.isNotEmpty ? targetBatch.subject : 'General',
          phone: formattedPh,
          batchId: targetBatch.id,
          parentId: pid,
          parentIds: [pid],
        ),
      );
      final impMonth = selectedMonth;
      d.fees.insert(
        0,
        FeeRecord(
          id: 'f_imp_${stamp}_$idx',
          studentId: sid,
          batchId: targetBatch.id,
          month: impMonth,
          dueDate: formatDueDateForMonth(targetBatch.dueDay, impMonth),
          amount: targetBatch.fee,
          paid: 0,
          status: computePendingOrOverdue(targetBatch.dueDay, impMonth),
        ),
      );
      newCodes.add(
        AccessCodeEntry(parentName: pName, username: username, code: code),
      );
    }

    d.generatedCodes = newCodes;
    await _save();
    return (
      imported: newCodes.length,
      duplicates: skippedDuplicates,
      missingBatch: skippedMissingBatch,
      codes: newCodes,
    );
  }

  Future<void> updateStudentFeeAndSubjects({
    required Student student,
    required String subjects,
    required int newFee,
  }) async {
    final d = activeData;
    student.customFee = newFee;
    student.subjects = subjects;
    for (final f in d.fees) {
      if (f.studentId == student.id &&
          f.month == selectedMonth &&
          f.status != FeeStatus.voided) {
        f.amount = newFee;
        if (f.paid >= f.amount) {
          f.status = FeeStatus.paid;
        } else if (f.paid > 0) {
          f.status = FeeStatus.partial;
        } else if (f.status == FeeStatus.paid) {
          f.status = FeeStatus.pending;
        }
      }
    }
    await _save();
  }

  Future<void> transferStudentBatch(Student student, String batchId) async {
    student.batchId = batchId;
    await _save();
  }

  Future<void> moveStudentsToBatch(Set<String> studentIds, String batchId) async {
    for (final s in activeData.students) {
      if (studentIds.contains(s.id)) s.batchId = batchId;
    }
    await _save();
  }

  Future<void> archiveStudents(
    Set<String> studentIds, {
    bool alsoArchiveOrphanParents = false,
  }) async {
    final d = activeData;
    final linkedParentIds = <String>{};
    for (final s in d.students) {
      if (studentIds.contains(s.id)) {
        _archiveStudentRecord(s);
        linkedParentIds.addAll(s.effectiveParentIds);
      }
    }
    if (alsoArchiveOrphanParents) {
      for (final p in d.parents) {
        if (!p.archived && linkedParentIds.contains(p.id)) {
          final hasOther = activeStudents.any(
            (s) => !studentIds.contains(s.id) && s.effectiveParentIds.contains(p.id),
          );
          if (!hasOther) _archiveParentRecord(p);
        }
      }
    }
    await _save();
  }

  Future<void> restoreStudents(Set<String> studentIds) async {
    for (final s in activeData.students) {
      if (studentIds.contains(s.id)) _restoreStudentRecord(s);
    }
    await _save();
  }

  Future<void> deleteStudentsPermanently(
    Set<String> studentIds, {
    bool alsoDeleteOrphanParents = false,
  }) async {
    final d = activeData;
    final linkedParentIds = <String>{};
    for (final s in d.students) {
      if (studentIds.contains(s.id)) {
        linkedParentIds.addAll(s.effectiveParentIds);
      }
    }
    for (final id in studentIds) {
      _removeStudentById(d, id);
    }
    if (alsoDeleteOrphanParents) {
      final toRemove = d.parents
          .where((p) =>
              linkedParentIds.contains(p.id) &&
              !d.students.any((s) => s.effectiveParentIds.contains(p.id)))
          .map((p) => p.id)
          .toList();
      for (final pid in toRemove) {
        _removeParentById(d, pid);
      }
    }
    await _save();
  }

  void _archiveStudentRecord(Student s, {String reason = ''}) {
    s.archived = true;
    s.archivedAt = DateTime.now().toIso8601String().substring(0, 10);
    if (reason.isNotEmpty) s.archivedReason = reason;
  }

  void _restoreStudentRecord(Student s) {
    s.archived = false;
    s.archivedAt = '';
    s.archivedReason = '';
  }

  void _removeStudentById(InstituteData d, String studentId) {
    d.students.removeWhere((s) => s.id == studentId);
    d.fees.removeWhere((f) => f.studentId == studentId);
    d.classroomUpdates.removeWhere((u) => u.studentId == studentId);
    if (_session.childId == studentId) {
      final nextKid = d.students.where((s) => !s.archived).firstOrNull;
      _session = _session.copyWith(childId: nextKid?.id ?? '');
    }
  }

  // ---- Parents ----

  Future<ParentAccount> addParent({
    required String name,
    required String phone,
    required String email,
    required Student linkStudent,
  }) async {
    final d = activeData;
    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final pid = 'p_${stamp.substring(max(0, stamp.length - 5))}';
    final code = makeCode();
    final username = makeUsername(name, d.parents.map((p) => p.username));
    final parent = ParentAccount(
      id: pid,
      name: name,
      username: username,
      phone: formatIndianPhone(phone),
      email: email,
      status: 'Code pending',
      accessCode: code,
    );
    d.parents.insert(0, parent);
    _linkParentToStudent(linkStudent, pid);
    d.generatedCodes = [
      AccessCodeEntry(parentName: name, username: username, code: code),
    ];
    await _save();
    return parent;
  }

  Future<void> linkParentToStudent(Student student, String parentId) async {
    _linkParentToStudent(student, parentId);
    await _save();
  }

  Future<void> unlinkParentFromStudent(Student student, String parentId) async {
    _unlinkParentFromStudent(student, parentId);
    await _save();
  }

  void _linkParentToStudent(Student student, String parentId) {
    final ids = [...student.effectiveParentIds];
    if (!ids.contains(parentId)) ids.add(parentId);
    student.parentIds = ids;
    student.parentId = ids.isNotEmpty ? ids.first : '';
  }

  void _unlinkParentFromStudent(Student student, String parentId) {
    final ids = student.effectiveParentIds.where((id) => id != parentId).toList();
    student.parentIds = ids;
    student.parentId = ids.isNotEmpty ? ids.first : '';
  }

  Future<void> updateParentDetails({
    required ParentAccount parent,
    required String name,
    required String phoneDigits,
    required String email,
  }) async {
    parent.name = name;
    parent.phone = formatIndianPhone(phoneDigits);
    parent.email = email;
    await _save();
  }

  Future<String> resetParentAccessCode(ParentAccount parent) async {
    final code = makeCode();
    parent.accessCode = code;
    parent.status = 'Code pending';
    activeData.generatedCodes = [
      AccessCodeEntry(
        parentName: parent.name,
        username: parent.username,
        code: code,
      ),
    ];
    await _save();
    return code;
  }

  Future<void> archiveParents(Set<String> parentIds) async {
    for (final p in activeData.parents) {
      if (parentIds.contains(p.id)) _archiveParentRecord(p);
    }
    await _save();
  }

  Future<void> restoreParents(Set<String> parentIds) async {
    for (final p in activeData.parents) {
      if (parentIds.contains(p.id)) _restoreParentRecord(p);
    }
    await _save();
  }

  Future<void> deleteParentsPermanently(Set<String> parentIds) async {
    final d = activeData;
    for (final pid in parentIds) {
      _removeParentById(d, pid);
    }
    await _save();
  }

  Future<void> deleteCurrentParentAccount() async {
    final d = activeData;
    final pid = _session.parentId;
    if (pid.isNotEmpty) {
      _removeParentById(d, pid);
    }
    _session = const SkyoreSession();
    _pendingRouteNotice = 'Account deleted. Payment records retained.';
    await _save();
  }

  void _archiveParentRecord(ParentAccount p) {
    if (p.archived) return;
    p.prevStatus =
        p.status.isNotEmpty ? p.status : (p.password.isNotEmpty ? 'Active' : 'Code pending');
    p.archived = true;
    p.archivedAt = DateTime.now().toIso8601String().substring(0, 10);
    p.status = 'Archived';
  }

  void _restoreParentRecord(ParentAccount p) {
    final prev = p.prevStatus;
    p.archived = false;
    p.archivedAt = '';
    p.prevStatus = '';
    p.status = prev.isNotEmpty && prev != 'Archived'
        ? prev
        : (p.password.isNotEmpty ? 'Active' : 'Code pending');
  }

  void _removeParentById(InstituteData d, String parentId) {
    d.parents.removeWhere((p) => p.id == parentId);
    for (final s in d.students) {
      _unlinkParentFromStudent(s, parentId);
    }
    if (d.selectedParentId == parentId) {
      d.selectedParentId = d.parents.isNotEmpty ? d.parents.first.id : '';
    }
  }

  // ---- Teachers ----

  Future<TeacherAccount> saveTeacher({
    TeacherAccount? existing,
    required String name,
    required String phoneDigits,
    required String email,
    required List<String> batchIds,
  }) async {
    final d = activeData;
    final formattedPhone = formatIndianPhone(phoneDigits);
    if (existing != null) {
      existing.name = name;
      existing.phone = formattedPhone;
      existing.email = email;
      existing.batchIds = [...batchIds];
      await _save();
      return existing;
    }
    final code = makeCode();
    final cleanedUser = name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final t = TeacherAccount(
      id: 't${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      username: cleanedUser.isNotEmpty ? cleanedUser : 'teacher',
      phone: formattedPhone,
      email: email,
      status: 'Code pending',
      accessCode: code,
      batchIds: [...batchIds],
    );
    d.teachers.insert(0, t);
    await _save();
    return t;
  }

  Future<String> resetTeacherAccessCode(TeacherAccount teacher) async {
    final code = makeCode();
    teacher.accessCode = code;
    teacher.status = 'Code pending';
    await _save();
    return code;
  }

  Future<void> toggleArchiveTeacher(TeacherAccount teacher) async {
    if (teacher.archived) {
      teacher.archived = false;
      teacher.archivedAt = '';
    } else {
      teacher.archived = true;
      teacher.archivedAt = DateTime.now().toIso8601String().substring(0, 10);
    }
    await _save();
  }

  Future<void> removeTeacher(String teacherId) async {
    activeData.teachers.removeWhere((t) => t.id == teacherId);
    await _save();
  }

  Future<void> updateTeacherProfile({
    required TeacherAccount teacher,
    required String name,
    required String phoneDigits,
    required String email,
  }) async {
    teacher.name = name;
    teacher.phone = formatIndianPhone(phoneDigits);
    teacher.email = email;
    await _save();
  }

  Future<void> updateTeacherPassword(
    TeacherAccount teacher,
    String password,
  ) async {
    teacher.password = password;
    await _save();
  }

  // ---- Fees, Payments, Receipts, Approvals & PDF Scan ----

  Future<PaymentReceipt> recordManualPayment({
    required FeeRecord fee,
    required int amount,
    required String method,
    String ref = '',
    String note = '',
  }) async {
    final d = activeData;
    final remaining = max(0, fee.amount - fee.paid);
    final applied = min(remaining, amount);
    fee.paid = fee.paid + applied;
    fee.method = method;
    fee.status = fee.paid >= fee.amount ? FeeStatus.paid : FeeStatus.partial;
    final rcpId = makeReceiptId();
    fee.receiptId = rcpId;
    final rcp = PaymentReceipt(
      id: rcpId,
      feeId: fee.id,
      studentId: fee.studentId,
      batchId: fee.batchId,
      month: fee.month,
      date: formatCalendarDate(),
      amount: applied,
      method: method,
      remainingAfter: max(0, fee.amount - fee.paid),
      status: 'Active',
      ref: ref,
      note: note,
    );
    d.receipts.insert(0, rcp);
    d.selectedReceiptId = rcpId;
    await _save();
    return rcp;
  }

  Future<void> voidReceipt({
    required PaymentReceipt receipt,
    required String reason,
  }) async {
    if (receipt.status == 'Voided') return;
    final d = activeData;
    receipt.status = 'Voided';
    receipt.note = reason;
    final fee = d.fees.cast<FeeRecord?>().firstWhere(
          (f) => f?.id == receipt.feeId,
          orElse: () => null,
        );
    if (fee != null) {
      fee.paid = max(0, fee.paid - receipt.amount);
      fee.status = fee.paid > 0 ? FeeStatus.partial : FeeStatus.overdue;
      fee.note = reason;
    }
    await _save();
  }

  /// Approves or rejects a parent UPI proof and returns an undo callback.
  Future<({String message, Future<void> Function() undo})> mutateFeeApproval({
    required FeeRecord fee,
    required bool approve,
  }) async {
    final d = activeData;
    final req = fee.paymentRequest;
    final prevFee = fee.clone();
    final prevReceipts = d.receipts
        .map((r) => PaymentReceipt.fromJson(r.toJson()))
        .toList();
    final stu = d.students.cast<Student?>().firstWhere(
          (s) => s?.id == fee.studentId,
          orElse: () => null,
        );

    Future<void> undo() async {
      fee.paid = prevFee.paid;
      fee.status = prevFee.status;
      fee.method = prevFee.method;
      fee.receiptId = prevFee.receiptId;
      fee.note = prevFee.note;
      fee.paymentRequest = prevFee.paymentRequest;
      d.receipts
        ..clear()
        ..addAll(prevReceipts);
      await _save();
    }

    if (!approve) {
      if (req != null) {
        fee.paymentRequest = req.copyWith(status: 'Rejected');
      }
      await _save();
      return (message: 'Rejected ${stu?.name ?? 'proof'}', undo: undo);
    }

    final rem = max(0, fee.amount - fee.paid);
    fee.paid = fee.amount;
    fee.status = FeeStatus.paid;
    fee.method = 'UPI';
    if (req != null) {
      fee.paymentRequest = req.copyWith(status: 'Approved');
    }
    final rcpId = makeReceiptId();
    fee.receiptId = rcpId;
    d.receipts.insert(
      0,
      PaymentReceipt(
        id: rcpId,
        feeId: fee.id,
        studentId: fee.studentId,
        batchId: fee.batchId,
        month: fee.month,
        date: formatCalendarDate(),
        amount: rem > 0 ? rem : fee.amount,
        method: 'UPI',
        remainingAfter: 0,
        status: 'Active',
        ref: req?.refId ?? '',
        note: 'Verified parent UPI screenshot',
      ),
    );
    await _save();
    return (
      message: 'Approved ${stu?.name ?? 'payment'} · #$rcpId',
      undo: undo,
    );
  }

  Future<({List<String> approved, List<String> notApproved})> scanStatementPdf({
    required String fileName,
    required String rawText,
  }) async {
    final d = activeData;
    final normText = rawText.toLowerCase().replaceAll(',', '');
    final lines = normText.split(RegExp(r'\r?\n'));
    final usedRefs = d.receipts
        .where((r) => r.status != 'Voided' && r.ref.isNotEmpty)
        .map((r) => r.ref.trim().toLowerCase())
        .toSet();

    final m = selectedMonth;
    final candidates = d.fees
        .where((f) =>
            f.month == m &&
            f.status != FeeStatus.voided &&
            f.status != FeeStatus.paid)
        .toList();
    final approved = <String>[];
    final notApproved = <String>[];

    for (final f in candidates) {
      final st = d.students.cast<Student?>().firstWhere(
            (s) => s?.id == f.studentId,
            orElse: () => null,
          );
      final rem = max(0, f.amount - f.paid);
      final refRaw = f.paymentRequest?.refId.trim() ?? '';
      final ref = refRaw.toLowerCase();
      if (ref.isEmpty) continue;

      if (usedRefs.contains(ref)) {
        if (f.paymentRequest != null) {
          f.paymentRequest = f.paymentRequest!.copyWith(status: 'Rejected');
        }
        notApproved.add(
          '${st?.name ?? 'Student'} (Duplicate Ref $refRaw already used)',
        );
        continue;
      }

      final matchedLine = lines.cast<String?>().firstWhere(
            (l) => l!.contains(ref),
            orElse: () => null,
          );
      if (matchedLine == null) {
        if (f.paymentRequest != null) {
          f.paymentRequest = f.paymentRequest!.copyWith(status: 'Rejected');
        }
        notApproved.add('${st?.name ?? 'Student'} (Ref $refRaw not found)');
        continue;
      }

      final lineWithoutRef = matchedLine.replaceAll(ref, ' ');
      final nums = RegExp(r'\b\d+(?:\.\d{1,2})?\b')
          .allMatches(lineWithoutRef)
          .map((m) => double.tryParse(m.group(0)!) ?? 0)
          .where((n) => n > 0 && n <= 1000000)
          .map((n) => n.round())
          .toList();

      if (nums.isEmpty) {
        notApproved.add(
          '${st?.name ?? 'Student'} (Ref $refRaw found, amount unclear — review manually)',
        );
        continue;
      }

      final paidAmt = nums.contains(rem) ? rem : nums.first;
      final appliedAmt = min(rem, paidAmt);
      f.paid = f.paid + appliedAmt;
      f.status = f.paid >= f.amount ? FeeStatus.paid : FeeStatus.partial;
      f.method = 'UPI';
      if (f.paymentRequest != null) {
        f.paymentRequest = f.paymentRequest!.copyWith(status: 'Approved');
      }
      usedRefs.add(ref);

      final rcpId = makeReceiptId();
      f.receiptId = rcpId;
      d.receipts.insert(
        0,
        PaymentReceipt(
          id: rcpId,
          feeId: f.id,
          studentId: f.studentId,
          batchId: f.batchId,
          month: f.month,
          date: formatCalendarDate(),
          amount: appliedAmt,
          method: 'UPI',
          remainingAfter: max(0, f.amount - f.paid),
          status: 'Active',
          ref: refRaw.isNotEmpty ? refRaw : 'PDF-AUTO',
          note: 'Auto-approved from $fileName',
        ),
      );
      approved.add(
        f.status == FeeStatus.paid
            ? '${st?.name ?? 'Student'} (${fmtINR(appliedAmt)})'
            : '${st?.name ?? 'Student'} (Partial: ${fmtINR(appliedAmt)} of ${fmtINR(rem)})',
      );
    }

    await _save();
    return (approved: approved, notApproved: notApproved);
  }

  Future<void> submitParentPaymentProof({
    required FeeRecord fee,
    required String refId,
    required String screenshotDataUrl,
    required String fileName,
  }) async {
    final d = activeData;
    var target = d.fees.cast<FeeRecord?>().firstWhere(
          (f) => f?.id == fee.id,
          orElse: () => null,
        );
    if (target == null) {
      d.fees.insert(0, fee);
      target = fee;
    }
    target.paymentRequest = PaymentRequest(
      status: 'Pending',
      refId: refId,
      screenshotDataUrl: screenshotDataUrl,
      fileName: fileName.isNotEmpty ? fileName : 'payment-screenshot.png',
      submittedAt: formatCalendarDate(),
    );
    await _save();
  }

  Future<void> switchParentChild(String childId) async {
    _session = _session.copyWith(childId: childId);
    await _save();
  }

  // ---- Classroom Updates (Teacher & Parent) ----

  Future<void> saveClassroomUpdate({
    ClassroomUpdate? editPost,
    required String type,
    required String batchId,
    required String studentId,
    required String teacherId,
    required String title,
    required String body,
    required String dueOrLink,
  }) async {
    final d = activeData;
    final cleanExtra = dueOrLink.trim().isNotEmpty
        ? dueOrLink.trim()
        : (type == 'Feedback' ? 'Remark' : 'Posted');
    final cleanStu = type == 'Feedback' ? studentId : '';

    if (editPost != null) {
      editPost.type = type;
      editPost.batchId = batchId;
      editPost.studentId = cleanStu;
      editPost.title = title;
      editPost.body = body;
      editPost.dueOrLink = cleanExtra;
      await _save();
      return;
    }

    d.classroomUpdates.insert(
      0,
      ClassroomUpdate(
        id: 'cu${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        batchId: batchId,
        studentId: cleanStu,
        teacherId: teacherId,
        title: title,
        body: body,
        dueOrLink: cleanExtra,
        createdAt: formatCalendarDate(),
      ),
    );
    await _save();
  }

  Future<void> deleteClassroomUpdate(String id) async {
    activeData.classroomUpdates.removeWhere((u) => u.id == id);
    await _save();
  }

  // ---- Manager Portal ----

  Future<void> approveInstitutionWithPlan({
    required Institution inst,
    required SubscriptionPlanPreset preset,
    required int bufferPct,
    required int durationDays,
    int? customStudentLimit,
    int? customStaffLimit,
    int? customStorageMb,
  }) async {
    inst.status = InstitutionStatus.approved;
    inst.approvedBy = _session.founderName.isNotEmpty
        ? _session.founderName
        : 'Manager';
    if (inst.accessCode.isEmpty) {
      inst.accessCode = 'SKY-INST-${1000 + Random().nextInt(9000)}';
    }
    inst.plan = InstitutePlan(
      tier: preset.id,
      code: preset.code,
      name: preset.name,
      priceLabel: preset.priceLabel,
      studentLimit: customStudentLimit ?? preset.studentLimit,
      staffLimit: customStaffLimit ?? preset.staffLimit,
      storageMb: customStorageMb ?? preset.storageMb,
      bufferPct: bufferPct,
      durationDays: durationDays,
      expiresAt: durationDays > 0
          ? DateTime.now().millisecondsSinceEpoch + durationDays * 86400000
          : null,
    );
    await _save();
  }

  Future<void> updateInstitutionPlan({
    required Institution inst,
    required SubscriptionPlanPreset preset,
    required int studentLimit,
    required int staffLimit,
    required int storageMb,
    required int bufferPct,
    required int durationDays,
    required bool renew,
  }) async {
    final cur = inst.plan;
    inst.plan = InstitutePlan(
      tier: preset.id,
      code: preset.code,
      name: preset.name,
      priceLabel: preset.priceLabel,
      studentLimit: studentLimit,
      staffLimit: staffLimit,
      storageMb: storageMb,
      bufferPct: bufferPct,
      durationDays: renew ? durationDays : cur.durationDays,
      expiresAt: renew
          ? (durationDays > 0
              ? DateTime.now().millisecondsSinceEpoch + durationDays * 86400000
              : null)
          : cur.expiresAt,
    );
    await _save();
  }

  Future<void> renewInstitution30Days(Institution inst) async {
    final cur = inst.plan;
    final now = DateTime.now().millisecondsSinceEpoch;
    final baseTime =
        (cur.expiresAt != null && cur.expiresAt! > now) ? cur.expiresAt! : now;
    inst.plan = InstitutePlan(
      tier: cur.tier,
      code: cur.code,
      name: cur.name,
      priceLabel: cur.priceLabel,
      studentLimit: cur.studentLimit,
      staffLimit: cur.staffLimit,
      storageMb: cur.storageMb,
      bufferPct: cur.bufferPct,
      durationDays: 30,
      expiresAt: baseTime + 30 * 86400000,
    );
    await _save();
  }

  Future<void> setInstitutionStatus(
    Institution inst,
    InstitutionStatus status,
  ) async {
    inst.status = status;
    if (status == InstitutionStatus.approved && inst.accessCode.isEmpty) {
      inst.accessCode = 'SKY-INST-${1000 + Random().nextInt(9000)}';
    }
    await _save();
  }

  Future<void> deleteInstitution(Institution inst) async {
    _institutions.removeWhere((i) => i.id == inst.id);
    if (_session.instituteId == inst.id) {
      _session = const SkyoreSession();
    } else if (_session.pendingInstId == inst.id) {
      _session = _session.copyWith(pendingInstId: '');
    }
    if (_selectedInstitutionId == inst.id) _selectedInstitutionId = '';
    await _save();
  }

  Future<void> setSelectedInstitutionId(String id) async {
    _selectedInstitutionId = id;
    await _save();
  }

  Future<LegalDoc> publishLegalDoc({
    required String kind, // 'terms' | 'privacy'
    required String effectiveDate,
    required String content,
  }) async {
    final cur = kind == 'terms' ? _legalDocs.terms : _legalDocs.privacy;
    final verNum = double.tryParse(cur.version) ?? 1.0;
    final nextVer = (verNum + 0.1).toStringAsFixed(1);
    final updated = LegalDoc(
      version: nextVer,
      effectiveDate: effectiveDate,
      updatedAt: formatCalendarDate(),
      content: content,
    );
    _legalDocs = kind == 'terms'
        ? LegalDocsState(terms: updated, privacy: _legalDocs.privacy)
        : LegalDocsState(terms: _legalDocs.terms, privacy: updated);
    await _save();
    return updated;
  }

  Future<void> resetLegalDoc(String kind, [LegalDoc? restoreDoc]) async {
    final nextDoc = restoreDoc ?? const LegalDoc();
    _legalDocs = kind == 'terms'
        ? LegalDocsState(terms: nextDoc, privacy: _legalDocs.privacy)
        : LegalDocsState(terms: _legalDocs.terms, privacy: nextDoc);
    await _save();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
