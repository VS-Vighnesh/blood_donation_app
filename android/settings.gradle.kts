// android/settings.gradle.kts
pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    // ✅ Upgraded AGP from 8.3.0 → 8.7.0 (fixes Flutter warning)
    id("com.android.application") version "8.7.0" apply false
    // ✅ Kotlin 2.1.0 (fixes Kotlin version warning)
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
    // ✅ Google Services plugin (fixes 'com.google.gms.google-services' not found)
    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app") 