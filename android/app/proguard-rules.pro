# WorkManager creates its Room database by reflection as the app starts. Room
# 2.6.1 only keeps the class, so R8 removes the constructor and release builds
# crash on launch. Keep the constructor too.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
