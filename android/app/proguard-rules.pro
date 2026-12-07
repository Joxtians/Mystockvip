# Menjaga kelas dan konstruktor ML Kit agar tidak dihapus R8 (AGP 8+/9+ full mode)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.photos.** { *; }
-keep class com.google.android.gms.dynamite.descriptors.com.google.mlkit.** { *; }

# Wajib menjaga konstruktor <init>() dan getComponents() pada semua ComponentRegistrar
# (CommonComponentRegistrar, BarcodeRegistrar, VisionCommonRegistrar) yang dimuat via refleksi.
-keep interface com.google.firebase.components.ComponentRegistrar { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }

# Menjaga provider default CameraX Camera2 dan plugin mobile_scanner
-keep public class androidx.camera.camera2.Camera2Config$DefaultProvider { *; }
-keep class dev.steenbakker.mobile_scanner.** { *; }
