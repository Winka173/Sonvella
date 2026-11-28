# WorkManager (pulled in by Play Asset Delivery) creates its Room database by
# reflection; keep every generated RoomDatabase implementation and its constructor.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**
