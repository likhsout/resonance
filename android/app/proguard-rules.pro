# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn com.google.android.play.core.**


# Media & Audio Services
-keep class com.resonance.player.resonance.** { *; }
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.audio_session.** { *; }
-keep class com.ryanheise.just_audio.** { *; }
-keep class com.lucasjosino.on_audio_query.** { *; }
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.tekartik.sqflite.** { *; }

# Flutter Plugins (Permissions, Dynamic Color, Path Provider)
-keep class com.baseflow.permissionhandler.** { *; }
-keep class io.material.plugins.dynamic_color.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }

# AndroidX Media
-keep class androidx.media.** { *; }
-keep class androidx.media3.** { *; }

# Prevent obfuscation of serializable model getters/setters if any
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    !static !transient <fields>;
    !private <fields>;
    !private <methods>;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}
