import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // Crashlytics: envia o mapeamento do R8 no build de release (ADR 0021).
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de release (docs/release.md, seção 3): o key.properties fora do Git, na
// máquina que faz o build, ou as variáveis do release.yml, vindas dos secrets.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun releaseKey(property: String, env: String): String? =
    keyProperties.getProperty(property) ?: System.getenv(env)

val releaseStoreFile = releaseKey("storeFile", "ANDROID_KEYSTORE_PATH")

android {
    namespace = "br.com.voleiin"
    // O flutter_local_notifications (fatia 7) pede o compileSdk 37. O alvo
    // continua o targetSdk abaixo.
    compileSdk {
        version = release(37) { minorApiLevel = 0 }
    }
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Exigido pelo flutter_local_notifications (fatia 7).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "br.com.voleiin"
        // RNF01: Android 10 é a versão mínima. RNF02: a versão alvo acompanha a
        // exigência da Google Play (36 desde 31/08/2026).
        minSdk = 29
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (releaseStoreFile != null) {
                storeFile = file(releaseStoreFile)
                storePassword = releaseKey("storePassword", "ANDROID_KEYSTORE_PASSWORD")
                keyAlias = releaseKey("keyAlias", "ANDROID_KEY_ALIAS")
                keyPassword = releaseKey("keyPassword", "ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Sempre a chave de release, nunca a de debug: sem ela, o build
            // para (abaixo). O R8 e a redução de recursos vêm ligados do Flutter.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Build de release sem a chave falha, em vez de sair assinado com outra
// (docs/release.md, seção 3).
gradle.taskGraph.whenReady {
    val wantsRelease = allTasks.any {
        it.project == project && it.name.contains("Release")
    }
    if (wantsRelease && releaseStoreFile == null) {
        throw GradleException(
            "Chave de release ausente: crie app/android/key.properties " +
                "(docs/setup.md, 5.3) ou defina ANDROID_KEYSTORE_PATH.",
        )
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
