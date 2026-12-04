import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
val guardianBuild = providers.gradleProperty("target").orNull
    ?.replace('\\', '/')
    ?.endsWith("/main_guardian.dart") == true

if (keyPropertiesFile.exists()) {
    keyPropertiesFile.inputStream().use(keyProperties::load)
}

android {
    namespace = "id.ac.trisakti.sis.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "id.ac.trisakti.sis.mobile"
        if (guardianBuild) {
            applicationId = "id.ac.trisakti.sis.mobile.guardian"
        }
        manifestPlaceholders["sisAppLabel"] = if (guardianBuild) {
            "SIS Mobile Orang Tua"
        } else {
            "SIS Universitas Trisakti"
        }
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("release") {
                storeFile = keyProperties.getProperty("storeFile")
                    ?.takeIf(String::isNotBlank)
                    ?.let(::file)
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (keyPropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any { task ->
        task.name.contains("release", ignoreCase = true)
    }
    if (releaseRequested) {
        val requiredProperties = listOf(
            "storePassword",
            "keyPassword",
            "keyAlias",
            "storeFile",
        )
        val missingProperties = requiredProperties.filter { property ->
            keyProperties.getProperty(property).isNullOrBlank()
        }
        if (!keyPropertiesFile.exists() || missingProperties.isNotEmpty()) {
            throw GradleException(
                "Release signing requires android/key.properties with non-empty " +
                    "storePassword, keyPassword, keyAlias, and storeFile values. " +
                    "Copy android/key.properties.example and provide the SIS upload keystore credentials.",
            )
        }
    }
}

flutter {
    source = "../.."
}
