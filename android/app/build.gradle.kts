plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.opassage.opassage"
    compileSdk = 36
    // NDK r28+ produit par défaut des bibliothèques ELF compatibles avec les
    // appareils Android utilisant des pages mémoire de 16 Ko.
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.opassage.opassage"
        minSdk = flutter.minSdkVersion
        // Android 16 (API 36) et les exigences Google Play associées.
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    buildTypes {
        release {
            // Réduit le code Android/Java embarqué. Le code Dart est compilé
            // en natif et obfusqué via les options de la commande Flutter.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
            )

            // Signature réservée aux APK de tests internes. Une clé de
            // publication dédiée devra remplacer celle-ci pour le Play Store.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
