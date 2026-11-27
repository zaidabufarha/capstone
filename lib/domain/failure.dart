/// An expected error, identified by the server's code (or `NETWORK`).
class Failure implements Exception {
  const Failure(this.code);

  final String code;

  @override
  String toString() => 'Failure($code)';
}
