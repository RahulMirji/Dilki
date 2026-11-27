import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/** android/key.properties: keyAlias, keyPassword, storeFile, storePassword. Empty when absent. */
val releaseKeyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "in.dilki.mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Application IDs per environment: env_setup.md §1.3.
        applicationId = "in.dilki.mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The app name differs per flavor (resValue below); AGP 9 needs this switched on.
    buildFeatures {
        resValues = true
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "Dilki Dev")
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".stg"
            resValue("string", "app_name", "Dilki Stg")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Dilki")
        }
    }

    // Release builds are signed with the upload key from android/key.properties (git-ignored,
    // env_setup.md §8.2). Without it there is no release signing config, and the check below
    // stops the build instead of shipping a debug-signed APK (review M-20).
    signingConfigs {
        if (releaseKeyProperties.isNotEmpty()) {
            create("release") {
                keyAlias = releaseKeyProperties.getProperty("keyAlias")
                keyPassword = releaseKeyProperties.getProperty("keyPassword")
                storeFile = file(releaseKeyProperties.getProperty("storeFile"))
                storePassword = releaseKeyProperties.getProperty("storePassword")
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

gradle.taskGraph.whenReady {
    val releaseTask = allTasks.firstOrNull { task ->
        task.project == project && task.name.endsWith("Release") &&
            listOf("assemble", "bundle", "package").any { task.name.startsWith(it) }
    }
    if (releaseTask != null && releaseKeyProperties.isEmpty()) {
        throw GradleException(
            "${releaseTask.name} needs the upload key in android/key.properties (env_setup.md §8.2). " +
                "Use a debug or profile build locally.",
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
    implementation("androidx.media3:media3-transformer:1.9.2")
    testImplementation("junit:junit:4.13.2")
}
