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
        // F02 mirror rotation: maven.aliyun.com became unreachable from this
        // network (TCP connect timeouts), so the Aliyun entries were replaced
        // by Tencent's aggregate Maven mirror (verified to serve both Google
        // Maven and Maven Central artifacts).
        // NOTE: keep only maven() + google()/mavenCentral()/gradlePluginPortal()
        // here: the flutter-plugin-loader sets FAIL_ON_PROJECT_REPOS, so any
        // repositories{} injected by init scripts fail the build.
        maven("https://mirrors.cloud.tencent.com/nexus/repository/maven-public/")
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
        // F02 mirror rotation: the F00/F00-HOTFIX Aliyun google/central/public
        // mirrors are unreachable from this network now (TCP connect
        // timeouts), replaced by Tencent's aggregate mirror (Google Maven +
        // Maven Central in one; verified serving tink-android and androidx
        // artifacts).
        // (dependencyResolutionManagement uses PREFER_SETTINGS, so the mirror
        // must live here to apply to :app dependencies).
        maven("https://mirrors.cloud.tencent.com/nexus/repository/maven-public/")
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
