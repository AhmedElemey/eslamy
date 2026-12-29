import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing — mirrors xstore's android/app/build.gradle.kts pattern.
// android/key.properties and the keystore it points at are both gitignored;
// CI decodes them from secrets right before a release build and deletes them
// straight after (see .github/workflows/build-and-release-apk.yml).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

fun isReleaseBuildTask(): Boolean =
    gradle.startParameter.taskNames.any { task ->
        val t = task.lowercase()
        (t.contains("assemble") || t.contains("bundle") || t.contains("package")) &&
            t.contains("release")
    }

fun requireReleaseSigningProperties(): Properties {
    if (!keystorePropertiesFile.exists()) {
        throw GradleException(
            """
            Release build requires android/key.properties, but the file was not found.

            Create android/key.properties with:
              storePassword=<keystore-password>
              keyPassword=<key-password>
              keyAlias=<key-alias>
              storeFile=app/release.keystore

            Generate the keystore locally with keytool and keep both files out of git.
            See: https://docs.flutter.dev/deployment/android#signing-the-app
            """.trimIndent(),
        )
    }

    val requiredKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missingKeys = requiredKeys.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    if (missingKeys.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing required properties: ${missingKeys.joinToString()}",
        )
    }

    val storeFile = rootProject.file(keystoreProperties.getProperty("storeFile")!!)
    if (!storeFile.exists()) {
        throw GradleException(
            """
            Release keystore not found at: ${storeFile.absolutePath}

            Generate a keystore locally, place it at that path (or update storeFile in
            android/key.properties), and retry the release build.
            """.trimIndent(),
        )
    }

    return keystoreProperties
}

// Only enforced for an actual release build (assemble/bundle/package + "release" in the
// task name) — debug builds and `flutter analyze`/tests never need a keystore at all.
val releaseSigningProperties: Properties? =
    if (isReleaseBuildTask()) requireReleaseSigningProperties() else null

android {
    // The package of the Kotlin classes. It never leaves the app, so it kept the
    // old name when Google Play needed another applicationId.
    namespace = "com.eslamy.eslamy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Also in lib/core/android_app_id.dart.
        applicationId = "com.ahmedelemey.eslamy"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningProperties != null) {
            create("release") {
                keyAlias = releaseSigningProperties.getProperty("keyAlias")
                keyPassword = releaseSigningProperties.getProperty("keyPassword")
                storePassword = releaseSigningProperties.getProperty("storePassword")
                storeFile = rootProject.file(releaseSigningProperties.getProperty("storeFile")!!)
            }
        }
    }

    bundle {
        // Google Play normally installs only the phone's own languages. The
        // app has its own language setting, and the home-screen widget reads
        // its text from Android resources, so every language must be there.
        language {
            enableSplit = false
        }
    }

    // `flutter build apk --target-platform` leaves out Flutter's own libraries
    // for the other processor types, but not those of the plugins. An APK with
    // any library for a type claims to support it, so a phone would install it
    // and crash at launch, looking for the missing Flutter library.
    val abis = mapOf(
        "android-arm" to "armeabi-v7a",
        "android-arm64" to "arm64-v8a",
        "android-x64" to "x86_64",
    )
    val builtPlatforms = (project.findProperty("target-platform") as String?)?.split(",")
    if (builtPlatforms != null) {
        packaging.jniLibs.excludes +=
            abis.filterKeys { it !in builtPlatforms }.values.map { "lib/$it/**" }
        // An APK for one processor type is one people download directly, so
        // compress its native libraries: 11 MB less to download, but the phone
        // unpacks them on install and uses that much more storage. Google Play
        // compresses downloads itself, so the AAB, built for every type, keeps
        // the default.
        packaging.jniLibs.useLegacyPackaging = builtPlatforms.size == 1
    }

    buildTypes {
        release {
            // requireReleaseSigningProperties() above already throws with a
            // clear message for any release-assembling task before this
            // point is reached if key.properties/the keystore is missing —
            // so by the time we get here for a release build, signing
            // properties are always present. (Non-release tasks, e.g. `flutter
            // analyze` or a debug build, never touch this — releaseSigningProperties
            // stays null and this branch is simply never evaluated for them.)
            if (releaseSigningProperties != null) {
                signingConfig = signingConfigs.getByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.3")
    // BubbleOverlayService talks to audio_service's MediaSession via
    // MediaBrowserCompat/MediaControllerCompat — audio_service depends on
    // this itself but only as `implementation`, so it isn't exposed
    // transitively; declare it directly.
    implementation("androidx.media:media:1.8.0")
}
