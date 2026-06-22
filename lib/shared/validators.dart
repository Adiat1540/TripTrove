bool isValidGmail(String value) {
  final v = value.trim();
  return RegExp(r'^[A-Za-z0-9._%+-]+@gmail\.com$').hasMatch(v);
}

String? validateRequired(String? value, {String message = 'Required'}) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return message;
  return null;
}

String? validateGmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Email is required';
  if (!isValidGmail(v)) return 'Use a valid Gmail address';
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Password is required';
  if (v.length < 8) return 'Password must be at least 8 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(v)) return 'Password must include a letter';
  if (!RegExp(r'[0-9]').hasMatch(v)) return 'Password must include a number';
  return null;
}
