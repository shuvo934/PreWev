# PreWev: keep the SQLCipher classes so the encrypted database
# still works in release builds (code shrinking would otherwise remove them).
-keep class net.sqlcipher.** { *; }
