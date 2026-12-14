# OpenCV Java classes are called from native code (JNI): keep them whole.
-keep class org.opencv.** { *; }
-dontwarn org.opencv.**
