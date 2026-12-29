import 'user_role.dart';

class ResetTarget {
  const ResetTarget({
    required this.instituteId,
    required this.type,
    required this.userId,
  });

  final String instituteId;
  final String type; // 'admin' | 'teacher' | 'parent'
  final String userId;

  Map<String, dynamic> toJson() => {
        'instituteId': instituteId,
        'type': type,
        'userId': userId,
      };

  factory ResetTarget.fromJson(Map<String, dynamic> json) => ResetTarget(
        instituteId: (json['instituteId'] ?? '') as String,
        type: (json['type'] ?? '') as String,
        userId: (json['userId'] ?? '') as String,
      );
}

class SkyoreSession {
  const SkyoreSession({
    this.role,
    this.instituteId = '',
    this.pendingInstId = '',
    this.parentId = '',
    this.childId = '',
    this.teacherId = '',
    this.founderId = '',
    this.founderName = '',
    this.resetTarget,
  });

  final UserRole? role;
  final String instituteId;
  final String pendingInstId;
  final String parentId;
  final String childId;
  final String teacherId;
  final String founderId;
  final String founderName;
  final ResetTarget? resetTarget;

  SkyoreSession copyWith({
    UserRole? role,
    bool clearRole = false,
    String? instituteId,
    String? pendingInstId,
    String? parentId,
    String? childId,
    String? teacherId,
    String? founderId,
    String? founderName,
    ResetTarget? resetTarget,
    bool clearResetTarget = false,
  }) =>
      SkyoreSession(
        role: clearRole ? null : (role ?? this.role),
        instituteId: instituteId ?? this.instituteId,
        pendingInstId: pendingInstId ?? this.pendingInstId,
        parentId: parentId ?? this.parentId,
        childId: childId ?? this.childId,
        teacherId: teacherId ?? this.teacherId,
        founderId: founderId ?? this.founderId,
        founderName: founderName ?? this.founderName,
        resetTarget:
            clearResetTarget ? null : (resetTarget ?? this.resetTarget),
      );

  Map<String, dynamic> toJson() => {
        'role': role?.name,
        'instituteId': instituteId,
        'pendingInstId': pendingInstId,
        'parentId': parentId,
        'childId': childId,
        'teacherId': teacherId,
        'founderId': founderId,
        'founderName': founderName,
        'resetTarget': resetTarget?.toJson(),
      };

  factory SkyoreSession.fromJson(Map<String, dynamic> json) => SkyoreSession(
        role: UserRole.fromString(json['role'] as String?),
        instituteId: (json['instituteId'] ?? '') as String,
        pendingInstId: (json['pendingInstId'] ?? '') as String,
        parentId: (json['parentId'] ?? '') as String,
        childId: (json['childId'] ?? '') as String,
        teacherId: (json['teacherId'] ?? '') as String,
        founderId: (json['founderId'] ?? '') as String,
        founderName: (json['founderName'] ?? '') as String,
        resetTarget: json['resetTarget'] is Map<String, dynamic>
            ? ResetTarget.fromJson(json['resetTarget'] as Map<String, dynamic>)
            : null,
      );
}

class SubscriptionPlanPreset {
  const SubscriptionPlanPreset({
    required this.id,
    required this.code,
    required this.name,
    required this.priceLabel,
    required this.studentLimit,
    required this.staffLimit,
    required this.storageMb,
    required this.defaultDays,
  });

  final String id;
  final String code;
  final String name;
  final String priceLabel;
  final int studentLimit;
  final int staffLimit;
  final int storageMb;
  final int defaultDays;
}

const List<SubscriptionPlanPreset> kSubscriptionPlans = [
  SubscriptionPlanPreset(
    id: 'free',
    code: '01',
    name: 'Free',
    priceLabel: '₹0',
    studentLimit: 50,
    staffLimit: 3,
    storageMb: 500,
    defaultDays: 0,
  ),
  SubscriptionPlanPreset(
    id: 'starter',
    code: '02',
    name: 'Starter',
    priceLabel: '₹499/mo',
    studentLimit: 300,
    staffLimit: 15,
    storageMb: 5120,
    defaultDays: 30,
  ),
  SubscriptionPlanPreset(
    id: 'growth',
    code: '03',
    name: 'Growth',
    priceLabel: '₹999/mo',
    studentLimit: 700,
    staffLimit: 30,
    storageMb: 15360,
    defaultDays: 30,
  ),
  SubscriptionPlanPreset(
    id: 'scale',
    code: '04',
    name: 'Scale',
    priceLabel: '₹1,999/mo',
    studentLimit: 1500,
    staffLimit: 60,
    storageMb: 30720,
    defaultDays: 30,
  ),
  SubscriptionPlanPreset(
    id: 'extreme',
    code: '05',
    name: 'Extreme',
    priceLabel: 'Custom',
    studentLimit: 2500,
    staffLimit: 100,
    storageMb: 51200,
    defaultDays: 30,
  ),
];

class InstitutePlan {
  const InstitutePlan({
    this.tier = 'free',
    this.code = '01',
    this.name = 'Free',
    this.priceLabel = '₹0',
    this.studentLimit = 50,
    this.staffLimit = 3,
    this.storageMb = 500,
    this.bufferPct = 0,
    this.durationDays = 0,
    this.expiresAt,
  });

  final String tier;
  final String code;
  final String name;
  final String priceLabel;
  final int studentLimit;
  final int staffLimit;
  final int storageMb;
  final int bufferPct;
  final int durationDays;
  final int? expiresAt; // epoch ms

  Map<String, dynamic> toJson() => {
        'tier': tier,
        'studentLimit': studentLimit,
        'staffLimit': staffLimit,
        'storageMb': storageMb,
        'bufferPct': bufferPct,
        'durationDays': durationDays,
        'expiresAt': expiresAt,
      };

  factory InstitutePlan.fromJson(Map<String, dynamic>? json) {
    final base = kSubscriptionPlans.first;
    final tier = (json?['tier'] ?? base.id) as String;
    final preset = kSubscriptionPlans.firstWhere(
      (p) => p.id == tier,
      orElse: () => base,
    );
    final stu = ((json?['studentLimit'] as num?)?.toInt() ?? preset.studentLimit)
        .clamp(1, 999999);
    final stf = ((json?['staffLimit'] as num?)?.toInt() ?? preset.staffLimit)
        .clamp(1, 999999);
    final mb = ((json?['storageMb'] as num?)?.toInt() ?? preset.storageMb)
        .clamp(100, 9999999);
    final buf = ((json?['bufferPct'] as num?)?.toInt() ?? 0).clamp(0, 100);
    final days =
        ((json?['durationDays'] as num?)?.toInt() ?? preset.defaultDays)
            .clamp(0, 36500);
    final exp = (json?['expiresAt'] as num?)?.toInt();
    return InstitutePlan(
      tier: preset.id,
      code: preset.code,
      name: preset.name,
      priceLabel: (json?['priceLabel'] as String?) ?? preset.priceLabel,
      studentLimit: stu,
      staffLimit: stf,
      storageMb: mb,
      bufferPct: buf,
      durationDays: days,
      expiresAt: exp,
    );
  }
}

class InstituteUsage {
  const InstituteUsage({
    required this.plan,
    required this.studentsUsed,
    required this.staffUsed,
    required this.storageMbUsed,
    required this.studentMax,
    required this.staffMax,
    required this.studentPct,
    required this.staffPct,
    required this.storagePct,
    required this.daysLeft,
    required this.isExpired,
    required this.isExpiringSoon,
    required this.isStudentLocked,
    required this.isStaffLocked,
  });

  final InstitutePlan plan;
  final int studentsUsed;
  final int staffUsed;
  final double storageMbUsed;
  final int studentMax;
  final int staffMax;
  final int studentPct;
  final int staffPct;
  final int storagePct;
  final int? daysLeft;
  final bool isExpired;
  final bool isExpiringSoon;
  final bool isStudentLocked;
  final bool isStaffLocked;
}

class PaymentQrConfig {
  const PaymentQrConfig({
    this.payeeName = 'Skyore',
    this.upiId = '',
    this.walletId = '',
    this.imageDataUrl = '',
  });

  final String payeeName;
  final String upiId;
  final String walletId;
  final String imageDataUrl;

  Map<String, dynamic> toJson() => {
        'payeeName': payeeName,
        'upiId': upiId,
        'walletId': walletId,
        'imageDataUrl': imageDataUrl,
      };

  factory PaymentQrConfig.fromJson(Map<String, dynamic>? json) =>
      PaymentQrConfig(
        payeeName: ((json?['payeeName'] as String?) ?? '').isNotEmpty
            ? json!['payeeName'] as String
            : 'Skyore',
        upiId: (json?['upiId'] ?? '') as String,
        walletId: (json?['walletId'] ?? '') as String,
        imageDataUrl: (json?['imageDataUrl'] ?? '') as String,
      );
}

class DraftStudent {
  const DraftStudent({
    required this.name,
    required this.grade,
    required this.subjects,
    required this.phone,
    required this.batchId,
  });

  final String name;
  final String grade;
  final String subjects;
  final String phone;
  final String batchId;

  Map<String, dynamic> toJson() => {
        'name': name,
        'grade': grade,
        'subjects': subjects,
        'phone': phone,
        'batchId': batchId,
      };

  factory DraftStudent.fromJson(Map<String, dynamic> json) => DraftStudent(
        name: (json['name'] ?? '') as String,
        grade: (json['grade'] ?? '') as String,
        subjects: (json['subjects'] ?? '') as String,
        phone: (json['phone'] ?? '') as String,
        batchId: (json['batchId'] ?? '') as String,
      );
}

class AccessCodeEntry {
  const AccessCodeEntry({
    required this.parentName,
    required this.username,
    required this.code,
  });

  final String parentName;
  final String username;
  final String code;

  Map<String, dynamic> toJson() => {
        'parentName': parentName,
        'username': username,
        'code': code,
      };

  factory AccessCodeEntry.fromJson(Map<String, dynamic> json) =>
      AccessCodeEntry(
        parentName: (json['parentName'] ?? '') as String,
        username: (json['username'] ?? '') as String,
        code: (json['code'] ?? '') as String,
      );
}

class Batch {
  Batch({
    required this.id,
    required this.name,
    this.subject = '',
    this.schedule = '',
    required this.fee,
    required this.dueDay,
  });

  final String id;
  String name;
  String subject;
  String schedule;
  int fee;
  int dueDay;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subject': subject,
        'schedule': schedule,
        'fee': fee,
        'dueDay': dueDay,
      };

  factory Batch.fromJson(Map<String, dynamic> json) => Batch(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        subject: (json['subject'] ?? '') as String,
        schedule: (json['schedule'] ?? '') as String,
        fee: (json['fee'] as num?)?.toInt() ?? 2000,
        dueDay: ((json['dueDay'] as num?)?.toInt() ?? 5).clamp(1, 28),
      );
}

class Student {
  Student({
    required this.id,
    required this.name,
    this.grade = '',
    this.subjects = '',
    this.phone = '',
    this.batchId = '',
    this.parentId = '',
    List<String>? parentIds,
    this.customFee,
    this.archived = false,
    this.archivedAt = '',
    this.archivedReason = '',
  }) : parentIds = parentIds ?? (parentId.isNotEmpty ? [parentId] : []);

  final String id;
  String name;
  String grade;
  String subjects;
  String phone;
  String batchId;
  String parentId;
  List<String> parentIds;
  int? customFee;
  bool archived;
  String archivedAt;
  String archivedReason;

  List<String> get effectiveParentIds {
    final clean = parentIds.where((e) => e.isNotEmpty).toList();
    if (clean.isEmpty && parentId.isNotEmpty) return [parentId];
    return clean;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'grade': grade,
        'subjects': subjects,
        'phone': phone,
        'batchId': batchId,
        'parentId': parentId,
        'parentIds': parentIds,
        if (customFee != null) 'customFee': customFee,
        if (archived) 'archived': archived,
        if (archivedAt.isNotEmpty) 'archivedAt': archivedAt,
        if (archivedReason.isNotEmpty) 'archivedReason': archivedReason,
      };

  factory Student.fromJson(Map<String, dynamic> json) {
    final pid = (json['parentId'] ?? '') as String;
    final pids = (json['parentIds'] as List?)?.map((e) => '$e').toList();
    return Student(
      id: (json['id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      grade: (json['grade'] ?? '') as String,
      subjects: (json['subjects'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      batchId: (json['batchId'] ?? '') as String,
      parentId: pid,
      parentIds: pids ?? (pid.isNotEmpty ? [pid] : []),
      customFee: (json['customFee'] as num?)?.toInt(),
      archived: json['archived'] == true,
      archivedAt: (json['archivedAt'] ?? '') as String,
      archivedReason: (json['archivedReason'] ?? '') as String,
    );
  }
}

class ParentAccount {
  ParentAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.phone,
    this.email = '',
    this.status = 'Code pending',
    this.accessCode = '',
    this.password = '',
    this.archived = false,
    this.archivedAt = '',
    this.prevStatus = '',
  });

  final String id;
  String name;
  String username;
  String phone;
  String email;
  String status; // 'Active' | 'Code pending' | 'Not activated' | 'Archived'
  String accessCode;
  String password;
  bool archived;
  String archivedAt;
  String prevStatus;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'phone': phone,
        'email': email,
        'status': status,
        'accessCode': accessCode,
        if (password.isNotEmpty) 'password': password,
        if (archived) 'archived': archived,
        if (archivedAt.isNotEmpty) 'archivedAt': archivedAt,
        if (prevStatus.isNotEmpty) 'prevStatus': prevStatus,
      };

  factory ParentAccount.fromJson(Map<String, dynamic> json) => ParentAccount(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        username: (json['username'] ?? '') as String,
        phone: (json['phone'] ?? '') as String,
        email: (json['email'] ?? '') as String,
        status: (json['status'] ?? 'Code pending') as String,
        accessCode: (json['accessCode'] ?? '') as String,
        password: (json['password'] ?? '') as String,
        archived: json['archived'] == true,
        archivedAt: (json['archivedAt'] ?? '') as String,
        prevStatus: (json['prevStatus'] ?? '') as String,
      );
}

class TeacherAccount {
  TeacherAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.phone,
    required this.email,
    this.status = 'Code pending',
    this.accessCode = '',
    this.password = '',
    List<String>? batchIds,
    this.archived = false,
    this.archivedAt = '',
  }) : batchIds = batchIds ?? [];

  final String id;
  String name;
  String username;
  String phone;
  String email;
  String status;
  String accessCode;
  String password;
  List<String> batchIds;
  bool archived;
  String archivedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'phone': phone,
        'email': email,
        'status': status,
        'accessCode': accessCode,
        if (password.isNotEmpty) 'password': password,
        'batchIds': batchIds,
        if (archived) 'archived': archived,
        if (archivedAt.isNotEmpty) 'archivedAt': archivedAt,
      };

  factory TeacherAccount.fromJson(Map<String, dynamic> json) => TeacherAccount(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        username: (json['username'] ?? '') as String,
        phone: (json['phone'] ?? '') as String,
        email: (json['email'] ?? '') as String,
        status: (json['status'] ?? 'Code pending') as String,
        accessCode: (json['accessCode'] ?? '') as String,
        password: (json['password'] ?? '') as String,
        batchIds:
            (json['batchIds'] as List?)?.map((e) => '$e').toList() ?? [],
        archived: json['archived'] == true,
        archivedAt: (json['archivedAt'] ?? '') as String,
      );
}

class PaymentRequest {
  const PaymentRequest({
    required this.status,
    required this.refId,
    required this.screenshotDataUrl,
    required this.fileName,
    required this.submittedAt,
  });

  final String status; // 'Pending' | 'Approved' | 'Rejected'
  final String refId;
  final String screenshotDataUrl;
  final String fileName;
  final String submittedAt;

  PaymentRequest copyWith({
    String? status,
    String? refId,
    String? screenshotDataUrl,
    String? fileName,
    String? submittedAt,
  }) =>
      PaymentRequest(
        status: status ?? this.status,
        refId: refId ?? this.refId,
        screenshotDataUrl: screenshotDataUrl ?? this.screenshotDataUrl,
        fileName: fileName ?? this.fileName,
        submittedAt: submittedAt ?? this.submittedAt,
      );

  Map<String, dynamic> toJson() => {
        'status': status,
        'refId': refId,
        'screenshotDataUrl': screenshotDataUrl,
        'fileName': fileName,
        'submittedAt': submittedAt,
      };

  factory PaymentRequest.fromJson(Map<String, dynamic> json) => PaymentRequest(
        status: (json['status'] ?? 'Pending') as String,
        refId: (json['refId'] ?? '') as String,
        screenshotDataUrl: (json['screenshotDataUrl'] ?? '') as String,
        fileName: (json['fileName'] ?? '') as String,
        submittedAt: (json['submittedAt'] ?? '') as String,
      );
}

class FeeRecord {
  FeeRecord({
    required this.id,
    required this.studentId,
    required this.batchId,
    required this.month,
    required this.dueDate,
    required this.amount,
    this.paid = 0,
    required this.status,
    this.method,
    this.receiptId,
    this.note = '',
    this.paymentRequest,
  });

  final String id;
  final String studentId;
  String batchId;
  final String month;
  String dueDate;
  int amount;
  int paid;
  FeeStatus status;
  String? method;
  String? receiptId;
  String note;
  PaymentRequest? paymentRequest;

  FeeRecord clone() => FeeRecord(
        id: id,
        studentId: studentId,
        batchId: batchId,
        month: month,
        dueDate: dueDate,
        amount: amount,
        paid: paid,
        status: status,
        method: method,
        receiptId: receiptId,
        note: note,
        paymentRequest: paymentRequest,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'batchId': batchId,
        'month': month,
        'dueDate': dueDate,
        'amount': amount,
        'paid': paid,
        'status': status.label,
        'method': method,
        'receiptId': receiptId,
        'note': note,
        'paymentRequest': paymentRequest?.toJson(),
      };

  factory FeeRecord.fromJson(Map<String, dynamic> json) => FeeRecord(
        id: (json['id'] ?? '') as String,
        studentId: (json['studentId'] ?? '') as String,
        batchId: (json['batchId'] ?? '') as String,
        month: (json['month'] ?? '') as String,
        dueDate: (json['dueDate'] ?? '') as String,
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        paid: (json['paid'] as num?)?.toInt() ?? 0,
        status: FeeStatus.fromString(json['status'] as String?),
        method: json['method'] as String?,
        receiptId: json['receiptId'] as String?,
        note: (json['note'] ?? '') as String,
        paymentRequest: json['paymentRequest'] is Map<String, dynamic>
            ? PaymentRequest.fromJson(
                json['paymentRequest'] as Map<String, dynamic>)
            : null,
      );
}

class PaymentReceipt {
  PaymentReceipt({
    required this.id,
    required this.feeId,
    required this.studentId,
    required this.batchId,
    required this.month,
    required this.date,
    required this.amount,
    required this.method,
    required this.remainingAfter,
    this.status = 'Active',
    this.ref = '',
    this.note = '',
  });

  final String id;
  final String feeId;
  final String studentId;
  final String batchId;
  final String month;
  final String date;
  final int amount;
  final String method;
  final int remainingAfter;
  String status; // 'Active' | 'Voided'
  final String ref;
  String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'feeId': feeId,
        'studentId': studentId,
        'batchId': batchId,
        'month': month,
        'date': date,
        'amount': amount,
        'method': method,
        'remainingAfter': remainingAfter,
        'status': status,
        'ref': ref,
        'note': note,
      };

  factory PaymentReceipt.fromJson(Map<String, dynamic> json) => PaymentReceipt(
        id: (json['id'] ?? '') as String,
        feeId: (json['feeId'] ?? '') as String,
        studentId: (json['studentId'] ?? '') as String,
        batchId: (json['batchId'] ?? '') as String,
        month: (json['month'] ?? '') as String,
        date: (json['date'] ?? '') as String,
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        method: (json['method'] ?? 'UPI') as String,
        remainingAfter: (json['remainingAfter'] as num?)?.toInt() ?? 0,
        status: (json['status'] ?? 'Active') as String,
        ref: (json['ref'] ?? '') as String,
        note: (json['note'] ?? '') as String,
      );
}

class ClassroomUpdate {
  ClassroomUpdate({
    required this.id,
    required this.type,
    required this.batchId,
    this.studentId = '',
    required this.teacherId,
    required this.title,
    required this.body,
    required this.dueOrLink,
    required this.createdAt,
  });

  final String id;
  String type; // 'Homework' | 'Notice' | 'Material' | 'Feedback'
  String batchId;
  String studentId;
  final String teacherId;
  String title;
  String body;
  String dueOrLink;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'batchId': batchId,
        'studentId': studentId,
        'teacherId': teacherId,
        'title': title,
        'body': body,
        'dueOrLink': dueOrLink,
        'createdAt': createdAt,
      };

  factory ClassroomUpdate.fromJson(Map<String, dynamic> json) =>
      ClassroomUpdate(
        id: (json['id'] ?? '') as String,
        type: (json['type'] ?? 'Homework') as String,
        batchId: (json['batchId'] ?? '') as String,
        studentId: (json['studentId'] ?? '') as String,
        teacherId: (json['teacherId'] ?? '') as String,
        title: (json['title'] ?? '') as String,
        body: (json['body'] ?? '') as String,
        dueOrLink: (json['dueOrLink'] ?? '') as String,
        createdAt: (json['createdAt'] ?? '') as String,
      );
}

class InstituteData {
  InstituteData({
    this.institutionLogo = '',
    required this.selectedMonth,
    PaymentQrConfig? paymentQr,
    this.draftStudent,
    this.selectedBatchId = '',
    this.selectedStudentId = '',
    this.selectedParentId = '',
    this.selectedTeacherId = '',
    this.selectedFeeId = '',
    this.selectedReceiptId = '',
    List<AccessCodeEntry>? generatedCodes,
    List<Batch>? batches,
    List<Student>? students,
    List<ParentAccount>? parents,
    List<TeacherAccount>? teachers,
    List<ClassroomUpdate>? classroomUpdates,
    List<FeeRecord>? fees,
    List<PaymentReceipt>? receipts,
  })  : paymentQr = paymentQr ?? const PaymentQrConfig(),
        generatedCodes = generatedCodes ?? [],
        batches = batches ?? [],
        students = students ?? [],
        parents = parents ?? [],
        teachers = teachers ?? [],
        classroomUpdates = classroomUpdates ?? [],
        fees = fees ?? [],
        receipts = receipts ?? [];

  String institutionLogo;
  String selectedMonth;
  PaymentQrConfig paymentQr;
  DraftStudent? draftStudent;
  String selectedBatchId;
  String selectedStudentId;
  String selectedParentId;
  String selectedTeacherId;
  String selectedFeeId;
  String selectedReceiptId;
  List<AccessCodeEntry> generatedCodes;
  List<Batch> batches;
  List<Student> students;
  List<ParentAccount> parents;
  List<TeacherAccount> teachers;
  List<ClassroomUpdate> classroomUpdates;
  List<FeeRecord> fees;
  List<PaymentReceipt> receipts;

  Map<String, dynamic> toJson() => {
        'institutionLogo': institutionLogo,
        'selectedMonth': selectedMonth,
        'paymentQr': paymentQr.toJson(),
        'draftStudent': draftStudent?.toJson(),
        'selectedBatchId': selectedBatchId,
        'selectedStudentId': selectedStudentId,
        'selectedParentId': selectedParentId,
        'selectedTeacherId': selectedTeacherId,
        'selectedFeeId': selectedFeeId,
        'selectedReceiptId': selectedReceiptId,
        'generatedCodes': generatedCodes.map((e) => e.toJson()).toList(),
        'batches': batches.map((e) => e.toJson()).toList(),
        'students': students.map((e) => e.toJson()).toList(),
        'parents': parents.map((e) => e.toJson()).toList(),
        'teachers': teachers.map((e) => e.toJson()).toList(),
        'classroomUpdates': classroomUpdates.map((e) => e.toJson()).toList(),
        'fees': fees.map((e) => e.toJson()).toList(),
        'receipts': receipts.map((e) => e.toJson()).toList(),
      };

  factory InstituteData.fromJson(
    Map<String, dynamic>? json,
    String defaultMonth,
  ) {
    final map = json ?? const <String, dynamic>{};
    return InstituteData(
      institutionLogo: (map['institutionLogo'] ?? '') as String,
      selectedMonth: ((map['selectedMonth'] as String?) ?? '').isNotEmpty
          ? map['selectedMonth'] as String
          : defaultMonth,
      paymentQr: PaymentQrConfig.fromJson(
          map['paymentQr'] as Map<String, dynamic>?),
      draftStudent: map['draftStudent'] is Map<String, dynamic>
          ? DraftStudent.fromJson(map['draftStudent'] as Map<String, dynamic>)
          : null,
      selectedBatchId: (map['selectedBatchId'] ?? '') as String,
      selectedStudentId: (map['selectedStudentId'] ?? '') as String,
      selectedParentId: (map['selectedParentId'] ?? '') as String,
      selectedTeacherId: (map['selectedTeacherId'] ?? '') as String,
      selectedFeeId: (map['selectedFeeId'] ?? '') as String,
      selectedReceiptId: (map['selectedReceiptId'] ?? '') as String,
      generatedCodes: (map['generatedCodes'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(AccessCodeEntry.fromJson)
              .toList() ??
          [],
      batches: (map['batches'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(Batch.fromJson)
              .toList() ??
          [],
      students: (map['students'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(Student.fromJson)
              .toList() ??
          [],
      parents: (map['parents'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(ParentAccount.fromJson)
              .toList() ??
          [],
      teachers: (map['teachers'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(TeacherAccount.fromJson)
              .toList() ??
          [],
      classroomUpdates: (map['classroomUpdates'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(ClassroomUpdate.fromJson)
              .toList() ??
          [],
      fees: (map['fees'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(FeeRecord.fromJson)
              .toList() ??
          [],
      receipts: (map['receipts'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(PaymentReceipt.fromJson)
              .toList() ??
          [],
    );
  }
}

class Institution {
  Institution({
    required this.id,
    required this.name,
    required this.adminName,
    required this.adminEmail,
    this.adminPassword = '',
    this.status = InstitutionStatus.pending,
    this.accessCode = '',
    this.registeredAt = '',
    this.approvedBy = '',
    InstitutePlan? plan,
    InstituteData? data,
  })  : plan = plan ?? const InstitutePlan(),
        data = data ?? InstituteData(selectedMonth: '');

  final String id;
  String name;
  String adminName;
  String adminEmail;
  String adminPassword;
  InstitutionStatus status;
  String accessCode;
  String registeredAt;
  String approvedBy;
  InstitutePlan plan;
  InstituteData data;

  int get parentsCount => data.parents.length;
  int get teachersCount => data.teachers.length;
  int get studentsCount => data.students.length;
  int get batchesCount => data.batches.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'adminName': adminName,
        'adminEmail': adminEmail,
        'adminPassword': adminPassword,
        'status': status.label,
        'accessCode': accessCode,
        'registeredAt': registeredAt,
        'approvedBy': approvedBy,
        'parentsCount': parentsCount,
        'teachersCount': teachersCount,
        'studentsCount': studentsCount,
        'batchesCount': batchesCount,
        'plan': plan.toJson(),
        'data': data.toJson(),
      };

  factory Institution.fromJson(
    Map<String, dynamic> json,
    String defaultMonth,
  ) =>
      Institution(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        adminName: (json['adminName'] ?? '') as String,
        adminEmail: (json['adminEmail'] ?? '') as String,
        adminPassword: (json['adminPassword'] ?? '') as String,
        status: InstitutionStatus.fromString(json['status'] as String?),
        accessCode: (json['accessCode'] ?? '') as String,
        registeredAt: (json['registeredAt'] ?? '') as String,
        approvedBy: (json['approvedBy'] ?? '') as String,
        plan: InstitutePlan.fromJson(json['plan'] as Map<String, dynamic>?),
        data: InstituteData.fromJson(
          json['data'] as Map<String, dynamic>?,
          defaultMonth,
        ),
      );
}

class LegalDoc {
  const LegalDoc({
    this.version = '1.0',
    this.effectiveDate = '26 December 2026',
    this.updatedAt = '26 Dec 2026',
    this.content = '',
  });

  final String version;
  final String effectiveDate;
  final String updatedAt;
  final String content;

  Map<String, dynamic> toJson() => {
        'version': version,
        'effectiveDate': effectiveDate,
        'updatedAt': updatedAt,
        'content': content,
      };

  factory LegalDoc.fromJson(Map<String, dynamic>? json) => LegalDoc(
        version: (json?['version'] ?? '1.0') as String,
        effectiveDate: (json?['effectiveDate'] ?? '26 December 2026') as String,
        updatedAt: (json?['updatedAt'] ?? '26 Dec 2026') as String,
        content: (json?['content'] ?? '') as String,
      );
}

class LegalDocsState {
  const LegalDocsState({
    this.terms = const LegalDoc(),
    this.privacy = const LegalDoc(),
  });

  final LegalDoc terms;
  final LegalDoc privacy;

  Map<String, dynamic> toJson() => {
        'terms': terms.toJson(),
        'privacy': privacy.toJson(),
      };

  factory LegalDocsState.fromJson(Map<String, dynamic>? json) =>
      LegalDocsState(
        terms: LegalDoc.fromJson(json?['terms'] as Map<String, dynamic>?),
        privacy: LegalDoc.fromJson(json?['privacy'] as Map<String, dynamic>?),
      );
}

class BatchClosePreview {
  const BatchClosePreview({
    required this.batchStudents,
    required this.onlyThisBatchParents,
    required this.sharedParents,
    required this.unpaidTotal,
    required this.unpaidCount,
  });

  final List<Student> batchStudents;
  final List<ParentAccount> onlyThisBatchParents;
  final List<ParentAccount> sharedParents;
  final int unpaidTotal;
  final int unpaidCount;
}
