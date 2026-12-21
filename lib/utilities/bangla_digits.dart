/// Converts English digits (0-9) in a text into Bangla digits (০-৯).
/// Everything else in the text stays the same.
///
/// Example: toBanglaDigits('1.0.0')   -> '১.০.০'
///          toBanglaDigits('500mg')   -> '৫০০mg'
///
/// Do NOT use this on medicine or vaccine names (approved rule D-007).
String toBanglaDigits(String input) {
  const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const bangla = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  final buffer = StringBuffer();
  for (final char in input.split('')) {
    final index = english.indexOf(char);
    buffer.write(index == -1 ? char : bangla[index]);
  }
  return buffer.toString();
}
