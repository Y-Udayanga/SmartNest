/// Session-local identifiers for demo AI requests and results.
class AIIds {
  static int _counter = 0;

  static String next(String prefix) {
    _counter += 1;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }

  static void reset() {
    _counter = 0;
  }
}
