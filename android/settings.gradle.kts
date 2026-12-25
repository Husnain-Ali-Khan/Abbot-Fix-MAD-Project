pluginManagement {
    val flutterSdkPath =
        run {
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
    // Coherent set for the Flutter 3.50 template (also the set the
    // app was confirmed running with on the owner's phone, Dec 2026):
    // AGP 9.3.1 / Gradle 9.5.0 / Kotlin 2.4.20. Do NOT downgrade AGP
    // below 9.1: firebase_messaging dependencies need AGP 9.1+ and
    // compileSdk 37, and Flutter 3.50 needs Gradle 8.14+.
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
    // Firebase (live mode only): uncomment the line below AFTER
    // adding android/app/google-services.json (see README). The
    // plugin FAILS the build while that file is missing, so it must
    // stay commented out in demo mode.
    // id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")
