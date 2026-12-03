import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// WI-053: the upload key for release builds, if the owner has set one up.
val keystoreProperties: Properties? =
    rootProject.file("key.properties").takeIf { it.exists() }?.let { file ->
        Properties().apply { file.inputStream().use { load(it) } }
    }

android {
    namespace = "com.invospec.offbeatmusic"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Chosen by the owner, 2026-12-03 (FEAT-002 Q3, WI-053).
        applicationId = "com.invospec.offbeatmusic"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // WI-053: release signing is left to the owner (README "Release
    // signing"). With android/key.properties (never committed) the release
    // build is signed with that upload key; without it, with the debug key,
    // so `flutter build appbundle --release` and `flutter run --release` work.
    signingConfigs {
        if (keystoreProperties != null) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (keystoreProperties != null) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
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

dependencies {
    // WI-062 (ADR-013): the Google Cast framework for the app's own
    // CastOptionsProvider (player/CastOptionsProvider.kt). flutter_chrome_cast
    // 2.0.0 uses this version but keeps it to itself (implementation scope).
    implementation("com.google.android.gms:play-services-cast-framework:21.5.0")
    // WI-057: JVM unit tests of the Kotlin tag readers (src/test), run with
    // `./gradlew :app:testDebugUnitTest` from android/.
    testImplementation("junit:junit:4.13.2")
}
