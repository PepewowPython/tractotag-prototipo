plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "co.tractotag.tractotag"
    // Lo exigen flutter_local_notifications y androidx.core. No cambia en qué celulares se instala: eso lo dice minSdk.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Lo exige flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // La demostración se instala al lado de la app normal, con otro nombre.
        val demo = System.getenv("TRACTOTAG_DEMO") == "1"
        applicationId = if (demo) "co.tractotag.tractotag.demo" else "co.tractotag.tractotag"
        manifestPlaceholders["nombreApp"] = if (demo) "Tractotag demo" else "Tractotag"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 28 // Android 9 (RNF-05)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Llave fija, para que Android instale una versión sobre la anterior (ADR 021). Sin ella se firma con la de prueba.
    val llave = System.getenv("TRACTOTAG_LLAVE")
    if (llave != null) {
        signingConfigs.create("propia") {
            storeFile = file(llave)
            storePassword = System.getenv("TRACTOTAG_LLAVE_CLAVE")
            keyAlias = "tractotag"
            keyPassword = System.getenv("TRACTOTAG_LLAVE_CLAVE")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (llave != null) "propia" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
