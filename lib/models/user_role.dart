enum UserRole {
  admin,
  teacher,
  parent,
  manager;

  String get label => switch (this) {
        UserRole.admin => 'Institute',
        UserRole.teacher => 'Teacher',
        UserRole.parent => 'Parent',
        UserRole.manager => 'Manager',
      };

  static UserRole? fromString(String? value) => switch (value) {
        'admin' => UserRole.admin,
        'teacher' => UserRole.teacher,
        'parent' => UserRole.parent,
        'manager' => UserRole.manager,
        _ => null,
      };
}

enum InstitutionStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const InstitutionStatus(this.label);
  final String label;

  static InstitutionStatus fromString(String? value) => switch (value) {
        'Approved' || 'approved' => InstitutionStatus.approved,
        'Rejected' || 'rejected' => InstitutionStatus.rejected,
        _ => InstitutionStatus.pending,
      };
}

enum FeeStatus {
  pending('Pending'),
  partial('Partial'),
  paid('Paid'),
  overdue('Overdue'),
  voided('Voided');

  const FeeStatus(this.label);
  final String label;

  static FeeStatus fromString(String? value) => switch (value) {
        'Paid' || 'paid' => FeeStatus.paid,
        'Partial' || 'partial' => FeeStatus.partial,
        'Overdue' || 'overdue' => FeeStatus.overdue,
        'Voided' || 'voided' => FeeStatus.voided,
        _ => FeeStatus.pending,
      };
}
