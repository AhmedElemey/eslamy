# Picked up automatically by the Flutter Gradle plugin for release builds.
#
# flutter_local_notifications stores every scheduled notification as JSON and
# reads it back with Gson when its alarm fires. Gson finds the target type from
# the generic signature of an anonymous TypeToken subclass; R8 strips that
# signature by default, and the read then throws "Missing type parameter". The
# result is that scheduled alerts (adhan, daily wird, hifz review) never show in
# release builds, while debug builds work.
-keepattributes Signature
-keepattributes *Annotation*
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
