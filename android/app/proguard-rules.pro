# Room-generated databases are created by reflection (WorkManager is pulled in
# by the Google Mobile Ads SDK and initialised at startup). R8 must keep them,
# or the app crashes with "Failed to create an instance of WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.** { *; }
-dontwarn com.google.android.play.core.**
