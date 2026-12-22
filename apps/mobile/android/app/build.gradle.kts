import java.util.Properties
import java.util.Base64
import java.net.URI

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

// Development LAN access follows the build's actual URL, without committing a laptop IP.
val localDefines = (project.findProperty("dart-defines") as? String).orEmpty()
    .split(',').filter { it.isNotBlank() }.mapNotNull { encoded ->
        val parts = String(Base64.getDecoder().decode(encoded)).split('=', limit = 2)
        if (parts.size == 2) parts[0] to parts[1] else null
    }.toMap()
val rtcProbeBuild = localDefines["DILKI_RTC_SMOKE"] == "true"
// Ignored flavor-specific Firebase configs are optional in clean checkouts and RTC probes.
val firebaseConfigPresent = listOf("google-services.json", "src/dev/google-services.json",
    "src/staging/google-services.json", "src/prod/google-services.json").any { file(it).exists() }
if (!rtcProbeBuild && firebaseConfigPresent) {
    apply(plugin = "com.google.gms.google-services")
}
val localLanHosts = listOf("DILKI_API_BASE_URL", "DILKI_VOICE_SMOKE_URL")
    .mapNotNull { key -> localDefines[key]?.let { URI(it) } }
    .filter { it.scheme == "http" || it.scheme == "ws" }
    .mapNotNull { it.host }
    .filter { host ->
        val bytes = host.split('.').mapNotNull { it.toIntOrNull()?.takeIf { value -> value in 0..255 } }
        host.split('.').size == 4 && bytes.size == 4 && (bytes[0] == 10 || bytes[0] == 127 ||
            (bytes[0] == 192 && bytes[1] == 168) || (bytes[0] == 172 && bytes[1] in 16..31))
    }.distinct()
val voiceNetworkResources = layout.buildDirectory.dir("generated/voiceNetworkResources")
val generateVoiceNetworkPolicy = tasks.register("generateVoiceNetworkPolicy") {
    inputs.property("localLanHosts", localLanHosts.joinToString(","))
    outputs.dir(voiceNetworkResources)
    doLast {
        val output = voiceNetworkResources.get().file("xml/voice_network_security_config.xml").asFile
        output.parentFile.mkdirs()
        val hosts = (listOf("10.0.2.2", "localhost", "127.0.0.1") + localLanHosts).distinct()
        val domains = hosts.joinToString("\n") { "        <domain includeSubdomains=\"false\">$it</domain>" }
        output.writeText("""<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <domain-config cleartextTrafficPermitted="true">
$domains
    </domain-config>
</network-security-config>
""")
    }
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
        manifestPlaceholders["callPushEnabled"] = (!rtcProbeBuild && localDefines["DILKI_FLAVOR"] in setOf("dev", "staging") &&
            localDefines["DILKI_VOICE_CALLS"] == "true" && localDefines["DILKI_CALL_PUSH"] != "false").toString()
    }

    // The app name differs per flavor (resValue below); AGP 9 needs this switched on.
    buildFeatures {
        resValues = true
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = if (rtcProbeBuild) ".dev.rtccheck" else ".dev"
            resValue("string", "app_name", if (rtcProbeBuild) "Dilki RTC Check" else "Dilki Dev")
        }
        create("staging") {
            dimension = "env"
            applicationIdSuffix = ".stg"
            resValue("string", "app_name", "Dilki Staging")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Dilki")
        }
    }

    sourceSets.getByName("dev").res.srcDir(voiceNetworkResources.get().asFile)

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

// Direct QA downloads compress native libraries to reduce transfer size. Android extracts
// them during installation, so installed storage is larger than the APK. Store release
// packaging retains Flutter's defaults and the existing upload-key requirement.
androidComponents {
    onVariants(selector().withBuildType("profile")) { variant ->
        variant.packaging.jniLibs.useLegacyPackaging.set(true)
    }
}

tasks.named("preBuild").configure { dependsOn(generateVoiceNetworkPolicy) }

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
    implementation(platform("com.google.firebase:firebase-bom:34.7.0"))
    implementation("com.google.firebase:firebase-messaging")
    implementation("androidx.media3:media3-transformer:1.9.2")
    testImplementation("junit:junit:4.13.2")
}
