# Flutter release builds run R8 (minification + resource shrinking) by default.
# These rules protect the classes mobile_scanner reaches through reflection, JNI
# and AndroidManifest metadata (CameraX, ML Kit, the bundled barhopper model and
# the plugin itself).
#
# Note: a single "*" in a ProGuard class pattern does NOT match sub-packages.
# Use "**" so nested package trees are kept as well.

# mobile_scanner Android implementation.
-keep class dev.steenbakker.mobile_scanner.** { *; }

# CameraX (preview + image analysis).
-keep class androidx.camera.** { *; }
-keep public class androidx.camera.camera2.Camera2Config$DefaultProvider { *; }

# ML Kit barcode scanning (bundled model).
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode_bundled.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.photos.** { *; }

# ML Kit discovers its component registrars by class name from manifest metadata.
-keep class com.google.firebase.components.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }

# Enums are read by name from the platform channel payloads.
-keepclassmembers class * extends java.lang.Enum {
    <fields>;
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Optional ML Kit / CameraX dependencies that may not be present in every build.
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.libraries.barhopper.**
-dontwarn androidx.camera.**
