/// Small input checks used by auth screens and request forms.
class Validators {
  Validators._();

  static bool isEmpty(String value) => value.isEmpty;

  static bool isBlank(String value) => value.trim().isEmpty;

  /// Returns [message] when [value] is null or only whitespace.
  static String? required(String? value, {String message = 'Required'}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }
}
