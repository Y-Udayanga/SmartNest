/// Explicit sample markers are never included in operational dashboard records.
/// Unmarked documents remain visible; names and email addresses are not guessed.
class LiveRecordPolicy {
  LiveRecordPolicy._();

  static bool includes(Map<String, dynamic> data) =>
      data['isTestRecord'] != true &&
      data['isDemo'] != true &&
      data['isMock'] != true;
}
