plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from the environment (CI secrets), as it always has: the key the app has
// been signed with since its first release, without which a build cannot update the app on a
// phone. Without it, a release build is signed with the debug key and is only for trying out.
val keystore: String? = System.getenv("ANDROID_KEYSTORE_FILE")

android {
    namespace = "app.fichoard"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The id the app has always had: the Flutter app updates the earlier one in place.
        applicationId = "app.fichoard"
        // Android 8 and later, as the app has always asked (and never less than Flutter needs).
        minSdk = maxOf(26, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // The version is the repository's, given to the build as
        // `--build-name=1.2.3 --build-number=10203` (major * 10000 + minor * 100 + patch, the
        // rule the app's version code has always followed: it must never go down, or a phone
        // refuses the update).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystore != null) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keystore != null) "release" else "debug")
            // As the app has always been built: nothing of it is renamed or removed.
            isMinifyEnabled = false
            isShrinkResources = false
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
    // For the tests of the app's own Android code (src/test).
    testImplementation("junit:junit:4.13.2")
}
