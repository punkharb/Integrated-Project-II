enum UserRole {
  customer,
  mechanic;

  String get id => name;

  static UserRole fromId(String? value) {
    if (value == null) return UserRole.customer;
    return UserRole.values.firstWhere(
      (r) => r.id == value,
      orElse: () => UserRole.customer,
    );
  }
}
