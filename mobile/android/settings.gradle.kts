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
        // F00 machine-local workaround: dl.google.com returns 404 from this
        // network, so prefer mirrors. Safe to remove where Google Maven is
        // reachable; google() kept as fallback.
        // NOTE: keep only maven() + google()/mavenCentral()/gradlePluginPortal()
        // here: the flutter-plugin-loader sets FAIL_ON_PROJECT_REPOS, so any
        // repositories{} injected by init scripts fail the build.
        maven("https://maven.aliyun.com/repository/google/")
        maven("https://maven.aliyun.com/repository/gradle-plugin/")
        maven("https://storage.flutter-io.cn/download.flutter.io/")
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        // Same mirrors as above (covers :app dependencies + Flutter engine
        // artifacts io.flutter:* which are published to Google Maven only).
        maven("https://maven.aliyun.com/repository/google/")
        maven("https://maven.aliyun.com/repository/central/")
        // F00-HOTFIX backup: aggregated Google Maven + Maven Central mirror
        // (dependencyResolutionManagement uses PREFER_SETTINGS, so the mirror
        // must live here to apply to :app dependencies).
        maven("https://maven.aliyun.com/repository/public/")
        maven("https://storage.flutter-io.cn/download.flutter.io/")
        google()
        mavenCentral()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")
