import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeyFile = rootProject.file("key.properties")
val releaseKey = Properties().apply {
    if (releaseKeyFile.isFile) {
        releaseKeyFile.inputStream().use { load(it) }
    }
}

val storePlan = providers.environmentVariable("SONVELLA_STORE_PLAN").orNull?.let { rootProject.file(it) }

android {
    namespace = "studio.sonvella.sonvella"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "studio.sonvella.sonvella"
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
    }

    signingConfigs {
        if (releaseKeyFile.isFile) {
            create("release") {
                fun field(name: String) = requireNotNull(releaseKey.getProperty(name)) {
                    "Missing ${name} in android/key.properties"
                }
                keyAlias = field("keyAlias")
                keyPassword = field("keyPassword")
                storeFile = rootProject.file(field("storeFile"))
                storePassword = field("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            // R8 drops Room's generated WorkDatabase_Impl that Play Asset
            // Delivery's WorkManager builds by reflection: release crashed at launch.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    if (storePlan != null) {
        val mode = storePlan.resolve("mode.txt").readText().trim()
        require(mode in listOf("development", "store"))
        assetPacks += storePlan.resolve("android/packs.txt").readLines()
            .filter { it.isNotBlank() }.map { ":$it" }
        val sourceSet = if (mode == "development") "debug" else "main"
        sourceSets.getByName(sourceSet).assets.srcDir(storePlan.resolve("android/base"))
        if (mode == "development") {
            gradle.taskGraph.whenReady {
                check(allTasks.none { it.name.contains("Release", ignoreCase = true) }) {
                    "Development asset packs may only be used with a debug bundle"
                }
            }
        }
    }
}

// The player widgets set their titles in the app's display face. The font file
// stays registered once, in assets/fonts; the build copies it into resources.
abstract class CopyWidgetFont : DefaultTask() {
    @get:InputFile
    abstract val font: RegularFileProperty

    @get:OutputDirectory
    abstract val output: DirectoryProperty

    @TaskAction
    fun copy() {
        val folder = output.get().asFile.resolve("font").apply { mkdirs() }
        font.get().asFile.copyTo(folder.resolve("spectral_light.ttf"), overwrite = true)
    }
}

val copyWidgetFonts = tasks.register<CopyWidgetFont>("copyWidgetFonts") {
    font.set(rootProject.file("../assets/fonts/Spectral-Light.ttf"))
}
androidComponents {
    onVariants { variant ->
        variant.sources.res?.addGeneratedSourceDirectory(copyWidgetFonts, CopyWidgetFont::output)
    }
}

dependencies {
    implementation("com.google.android.play:asset-delivery:2.3.0")
    implementation("com.android.billingclient:billing:9.1.0")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
