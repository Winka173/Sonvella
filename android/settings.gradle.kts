pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("com.android.asset-pack") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
}

include(":app")

val storePlan = providers.environmentVariable("SONVELLA_STORE_PLAN").orNull?.let { file(it) }
if (storePlan != null) {
    val names = storePlan.resolve("android/packs.txt").readLines().filter { it.isNotBlank() }
    require(names.size in 1..100 && names.distinct().size == names.size)
    for (name in names) {
        require(name.matches(Regex("[a-z][a-z0-9_]{0,49}")))
        include(":$name")
        project(":$name").projectDir = storePlan.resolve("android/packs/$name")
    }
}
