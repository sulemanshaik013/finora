import 'dart:math';

class UuidGenerator {
  static final Random _random = Random.secure();

  static String generate() {
    return '${_generateHex(8)}-${_generateHex(4)}-4${_generateHex(3)}-${_generateHex(4)}-${_generateHex(12)}';
  }

  static String _generateHex(int length) {
    const hexChars = '0123456789abcdef';
    return List.generate(length, (index) => hexChars[_random.nextInt(16)]).join();
  }
}
