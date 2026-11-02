/// Arabic-Indic (٠-٩) and Eastern Arabic-Indic (۰-۹) digits -> 0-9.
String westernDigits(String input) =>
    input.replaceAllMapped(RegExp('[\u0660-\u0669\u06F0-\u06F9]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      final zero = c >= 0x06F0 ? 0x06F0 : 0x0660;
      return String.fromCharCode(48 + (c - zero));
    });
