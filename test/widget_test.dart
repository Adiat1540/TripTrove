import 'package:flutter_test/flutter_test.dart';

import 'package:trip_trove/shared/validators.dart';

void main() {
  test('gmail validator accepts only gmail.com', () {
    expect(isValidGmail('user@gmail.com'), true);
    expect(isValidGmail('user@googlemail.com'), false);
    expect(isValidGmail('user@yahoo.com'), false);
  });

  test('password validator enforces minimum strength', () {
    expect(validatePassword(''), isNotNull);
    expect(validatePassword('short1'), isNotNull);
    expect(validatePassword('longpassword'), isNotNull);
    expect(validatePassword('12345678'), isNotNull);
    expect(validatePassword('Password1'), isNull);
  });
}
