# PreWev: keep the SQLCipher classes so the encrypted database
# still works in release builds (code shrinking would otherwise remove them).
-keep class net.sqlcipher.** { *; }

# ML Kit: we use only the Latin (English) text recognizer; the other
# scripts are not included in the app on purpose.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
