# Release (R8) keep rules. Each block names the library that needs it.

# WorkManager (started by the ads and notification libraries) builds its Room
# database by reflection; stripping it crashes the app before the first frame.
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.sqlite.** { *; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**

# flutter_local_notifications serialises scheduled notifications with Gson.
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }

# Google Play Billing and AdMob / UMP ship their own consumer rules; these are
# the classes reached by reflection from the Flutter plugins.
-keep class com.android.vending.billing.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }
-dontwarn com.google.android.gms.**
