import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.sliate.sliate_sms"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.sliate.sliate_sms"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val keystorePropertiesFile = file("../key.properties")
            if (keystorePropertiesFile.exists()) {
                val keystoreProperties = keystorePropertiesFile.readLines()
                    .map { it.trim() }
                    .filter { it.isNotBlank() && !it.startsWith("#") }
                    .map {
                        val parts = it.split("=", limit = 2)
                        val key = parts[0].trim().removePrefix("\uFEFF")
                        key to parts.getOrNull(1)?.trim().orEmpty()
                    }
                    .toMap()

                keyAlias = keystoreProperties["keyAlias"]
                    ?: error("keyAlias is not set in key.properties")
                keyPassword = keystoreProperties["keyPassword"]
                    ?: error("keyPassword is not set in key.properties")
                storeFile = file(
                    keystoreProperties["storeFile"]
                        ?: error("storeFile is not set in key.properties")
                )
                storePassword = keystoreProperties["storePassword"]
                    ?: error("storePassword is not set in key.properties")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}

// Force Material Components to 1.4.0 to avoid android:attr/lStar (API 31+) in release builds.
// The `printing` plugin transitively pulls a newer Material version that references lStar,
// which fails AAPT when that plugin compiles with compileSdk < 31.
configurations.all {
    resolutionStrategy {
        force("com.google.android.material:material:1.4.0")
    }
}
