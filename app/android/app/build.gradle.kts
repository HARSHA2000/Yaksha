import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// White-label: the brand is chosen with -Pbrand=<id> (default "yaksha") and read from
// app/brand/<id>/brand.json. The same file is passed to Dart with --dart-define-from-file.
val brandId = (project.findProperty("brand") as String?) ?: "yaksha"
val brandFile = rootProject.file("../brand/$brandId/brand.json")
require(brandFile.exists()) { "Brand config not found: $brandFile" }
@Suppress("UNCHECKED_CAST")
val brand = groovy.json.JsonSlurper().parseText(brandFile.readText()) as Map<String, Any>
val brandAppId = brand["APPLICATION_ID"] as String
val brandAppName = brand["APP_NAME"] as String

// Release signing: android/key.properties (never committed; CI writes it from GitHub Secrets).
// Without it, release builds fall back to the debug key so local `--release` runs still work.
val keyPropsFile = rootProject.file("key.properties")
val keyProps = Properties().apply { if (keyPropsFile.exists()) keyPropsFile.inputStream().use { load(it) } }
val hasReleaseKey = keyPropsFile.exists()

android {
    // Kotlin/Java package of MainActivity. Fixed; the per-brand ID is applicationId below.
    namespace = "in.askyaksha.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = brandAppId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appName"] = brandAppName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appName"] = "$brandAppName Dev"
        }
        create("prod") {
            dimension = "env"
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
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
