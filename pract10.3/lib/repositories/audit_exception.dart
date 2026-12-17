class AuditException implements Exception {
  final String message;

  const AuditException(this.message);

  @override
  String toString() => message;
}