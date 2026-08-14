import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun signingProp(name: String): String? {
    val fromEnv = System.getenv(name)
    if (!fromEnv.isNullOrBlank()) {
        return fromEnv
    }
    val fromFile = keystoreProperties.getProperty(name)
    if (!fromFile.isNullOrBlank()) {
        return fromFile
    }
    return null
}

android {
    namespace = "net.roamkit.status"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "net.roamkit.status"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val storeFilePath =
                signingProp("KEYSTORE_PATH") ?: signingProp("storeFile")
            val storePasswordValue =
                signingProp("KEYSTORE_PASSWORD") ?: signingProp("storePassword")
            val keyAliasValue =
                signingProp("KEYSTORE_ALIAS") ?: signingProp("keyAlias")
            val keyPasswordValue =
                signingProp("KEY_PASSWORD") ?: signingProp("keyPassword")
            if (
                !storeFilePath.isNullOrBlank() &&
                !storePasswordValue.isNullOrBlank() &&
                !keyAliasValue.isNullOrBlank() &&
                !keyPasswordValue.isNullOrBlank()
            ) {
                storeFile = file(storeFilePath)
                storePassword = storePasswordValue
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
            }
        }
    }

    buildTypes {
        release {
            val releaseSigning = signingConfigs.getByName("release")
            val hasReleaseSigning = releaseSigning.storeFile != null
            val requireSigning =
                System.getenv("CI") == "true" ||
                    System.getenv("ROAMKIT_REQUIRE_RELEASE_SIGNING") == "true"
            if (requireSigning && !hasReleaseSigning) {
                throw GradleException(
                    "Release signing required but KEYSTORE_* / key.properties missing",
                )
            }
            signingConfig =
                if (hasReleaseSigning) {
                    releaseSigning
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
