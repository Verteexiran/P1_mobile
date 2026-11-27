plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

import java.util.Properties
import java.io.FileInputStream
import java.net.URI
import java.net.URISyntaxException
import java.nio.charset.StandardCharsets
import java.util.Base64

val configuredApiBaseUrl = providers.gradleProperty("dart-defines")
    .orNull
    ?.split(",")
    ?.map { encodedDefine ->
        try {
            String(Base64.getDecoder().decode(encodedDefine), StandardCharsets.UTF_8)
        } catch (error: IllegalArgumentException) {
            throw GradleException("Could not decode Flutter dart-defines.", error)
        }
    }
    ?.firstOrNull { it.startsWith("API_BASE_URL=") }
    ?.substringAfter("=")

val validateReleaseApiBaseUrl = tasks.register("validateReleaseApiBaseUrl") {
    doLast {
        val value = configuredApiBaseUrl?.trim().orEmpty()
        if (value.isEmpty()) {
            throw GradleException(
                "Release Android builds require --dart-define=API_BASE_URL=https://your-api.example.com/api/v1."
            )
        }

        val uri = try {
            URI(value)
        } catch (error: URISyntaxException) {
            throw GradleException("Invalid API_BASE_URL: provide an absolute HTTPS URL.", error)
        }
        if (!uri.isAbsolute ||
            uri.scheme != "https" ||
            uri.host.isNullOrEmpty() ||
            uri.rawUserInfo != null ||
            uri.rawQuery != null ||
            uri.rawFragment != null
        ) {
            throw GradleException(
                "Invalid API_BASE_URL: release builds require an absolute HTTPS URL with no credentials, query, or fragment."
            )
        }
    }
}

tasks.configureEach {
    if (name != "validateReleaseApiBaseUrl" && name.contains("release", ignoreCase = true)) {
        dependsOn(validateReleaseApiBaseUrl)
    }
}

android {
    namespace = "com.testp1.test_p1"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.testp1.test_p1"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Production signing configuration. Credentials are read from
    // `android/key.properties` (gitignored - the keystore is never committed).
    signingConfigs {
        create("release") {
            val keystoreProperties = Properties()
            val keystorePropertiesFile = rootProject.file("key.properties")
            if (keystorePropertiesFile.exists()) {
                keystoreProperties.load(FileInputStream(keystorePropertiesFile))
            } else {
                throw GradleException(
                    "Could not find key.properties. Create android/key.properties with " +
                        "storePassword, keyAlias, keyPassword (and storeFile) - see the " +
                        "'Android release signing' section of mobile/README.md."
                )
            }
            storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
            storePassword = keystoreProperties.getProperty("storePassword")
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            // Production signing: the keystore credentials come from
            // android/key.properties (gitignored, never committed). The signing
            // config is created below, after defaultConfig.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
