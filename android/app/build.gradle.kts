import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing key, when present. android/key.properties is restored
// in CI from the ANDROID_KEYSTORE_* secrets and never committed; its
// storeFile is relative to android/app/ (upload-keystore.jks).
// NOTE: fully-qualified `java.util.Properties` / `java.io.FileInputStream`
// do NOT work here — in a Gradle build script `java` resolves to the
// `java` plugin extension, shadowing the `java` package (CI run #126:
// "Unresolved reference 'util'" / "'io'"). Use the imports above.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val hasReleaseKey =
    keystorePropertiesFile.exists() && keystoreProperties["keyAlias"] != null

android {
    namespace = "com.aiohub.psm.calendar"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (uses java.time APIs).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.aiohub.psm.calendar"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Release signing: the real release key lives in
            // android/key.properties (restored in CI from the
            // ANDROID_KEYSTORE_* secrets; never committed). When it is
            // present the release build is signed with that key, so
            // updates install over the previous version. Without it — a
            // dev machine with no keystore — fall back to the debug key
            // so `flutter run --release` still works.
            signingConfig = if (hasReleaseKey) {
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
