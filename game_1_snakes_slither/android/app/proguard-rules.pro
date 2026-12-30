# Release builds are shrunk by R8. Room (used by WorkManager, which Firebase
# and Google Play libraries start at launch) creates each generated
# database class by reflection; R8 full mode stripped WorkDatabase_Impl's
# constructor and the Play build crashed on open. Keep every Room database
# implementation and its constructors.
-keep class * extends androidx.room.RoomDatabase { <init>(...); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
