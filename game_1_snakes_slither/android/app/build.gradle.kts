import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// On Windows, Flutter 3.50 hands over "lib\\main.dart" with the backslash
// doubled, and the Dart compiler then looks for "/main.dart".
(findProperty("target") as String?)?.let { extra["target"] = it.replace(Regex("""\\+"""), "/") }

// Firebase turns on once the project's google-services.json is added here.
// Without it the app builds and runs with launch defaults and local logs.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

// Upload key for Play: android/key.properties (git-ignored) names the
// keystore and its passwords. Release builds stop without it (see below).
val uploadKey = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

// A release build with a missing value would still run, but with Google's test
// ads, or taking payments it can never deliver. It stops here instead.
// -PallowTestConfig=true builds one anyway, for local testing only.
val dartDefines: Map<String, String> = ((findProperty("dart-defines") as String?) ?: "")
    .split(",")
    .filter { it.isNotBlank() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .associate { it.substringBefore("=") to it.substringAfter("=", "") }

val releaseProblems: List<String> = buildList {
    val testPublisher = "ca-app-pub-3940256099942544"
    fun checkAdId(name: String, value: String?) {
        if (value.isNullOrBlank()) add("$name is missing")
        else if (value.startsWith(testPublisher)) add("$name is Google's test id")
    }
    if (uploadKey.isEmpty) add("android/key.properties (upload key) is missing")
    checkAdId("-PadmobAppId", findProperty("admobAppId") as String?)
    for (key in listOf("ADMOB_BANNER_ANDROID", "ADMOB_INTERSTITIAL_ANDROID", "ADMOB_REWARDED_ANDROID")) {
        checkAdId("--dart-define=$key", dartDefines[key])
    }
    if (dartDefines["VERIFY_PURCHASE_URL"]?.startsWith("https://") != true) {
        add("--dart-define=VERIFY_PURCHASE_URL is missing or not https")
    }
}
val allowTestConfig = findProperty("allowTestConfig") == "true"

val checkReleaseConfig = tasks.register("checkReleaseConfig") {
    val problems = releaseProblems
    val allowed = allowTestConfig
    doLast {
        if (problems.isEmpty()) return@doLast
        val list = problems.joinToString("\n") { "  - $it" }
        if (!allowed) {
            throw GradleException("Release build stopped, settings missing:\n$list\nSee handoff/RELEASE_SETUP.md, section 2.")
        }
        logger.warn("TEST CONFIG release build, do not upload to Play:\n$list")
    }
}
// Both, so it stops before the slow Dart compile too.
tasks.matching { it.name == "preReleaseBuild" || it.name == "compileFlutterBuildRelease" }.configureEach {
    dependsOn(checkReleaseConfig)
}

android {
    namespace = "com.snakesslither.snakes_slither"
    // The reminders plugin needs 37; Flutter's own default is lower.
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // java.time on older Androids, used by the reminders plugin.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.snakesslither.snakes_slither"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Release builds must pass -PadmobAppId=…; debug uses Google's test app id.
        manifestPlaceholders["admobAppId"] =
            (project.findProperty("admobAppId") as String?) ?: "ca-app-pub-3940256099942544~3347511713"
        // Play Games Services project id (Play Console → Play Games Services →
        // Configuration); -PpgsAppId= (empty) keeps Play Games off.
        resValue("string", "game_services_project_id", (project.findProperty("pgsAppId") as String?) ?: "948952629451")
    }

    buildFeatures {
        resValues = true
    }

    signingConfigs {
        if (uploadKey.isNotEmpty()) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            signingConfig =
                if (uploadKey.isNotEmpty()) {
                    signingConfigs.getByName("upload")
                } else {
                    // Only reached with -PallowTestConfig=true; Play rejects this key.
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

dependencies {
    implementation("androidx.core:core-splashscreen:1.2.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
