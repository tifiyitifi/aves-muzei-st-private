import com.android.build.api.variant.FilterConfiguration.FilterType
import com.android.build.api.variant.ResValue
import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.ksp)
    alias(libs.plugins.compose.compiler)
    alias(libs.plugins.kotlin.parcelize)
    alias(libs.plugins.kotlin.serialization)
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val packageName = "deckers.thibault.aves"

// Build number (versionCode) is maintained in `android/version.properties`
// and auto-incremented by `.githooks/pre-commit`, so that every machine and CI
// build of a given commit shares the same, monotonically increasing build number.
val buildNumberProperties = Properties()
val buildNumberFile: File = rootProject.file("version.properties")
if (buildNumberFile.exists()) {
    buildNumberFile.inputStream().use { buildNumberProperties.load(it) }
}
val buildVersionCode: Int = buildNumberProperties.getProperty("versionCode")?.toIntOrNull() ?: flutter.versionCode

// Keys

val keystoreProperties = Properties()
val keystorePropertiesFile: File = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    println("Load keystore props from file=$keystorePropertiesFile")
    // for release using credentials stored in a local file
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
} else {
    println("Load keystore props from system environment")
    // for release using credentials in environment variables set up by GitHub Actions
    // warning: in property file, single quotes should be escaped with a backslash,
    // but they should not be escaped when stored in env variables
    val env = System.getenv()
    fun getEnv(propKey: String, envKey: String) {
        if (envKey in env) {
            keystoreProperties[propKey] = env[envKey]
        }
    }
    getEnv("storeFile", "AVES_STORE_FILE")
    getEnv("storePassword", "AVES_STORE_PASSWORD")
    getEnv("keyAlias", "AVES_KEY_ALIAS")
    getEnv("keyPassword", "AVES_KEY_PASSWORD")
    getEnv("googleApiKey", "AVES_GOOGLE_API_KEY")
}

android {
    namespace = "deckers.thibault.aves"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // enable support for the new language APIs on older devices
        // e.g. `java/util/function/Supplier` on Android 5.0 (API 21)
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        // Gradle looks up toolchain JDKs (for this app and each of its modules)
        // among locally installed JDKs (including in `~/.gradle/jdks/` and `~/jdks`)
        // and download them from configured repositories if necessary.
        jvmToolchain {
            languageVersion.set(JavaLanguageVersion.of(21))
            vendor.set(JvmVendorSpec.ADOPTIUM) // Temurin
            // for consistency, refresh `gradle-daemon-jvm.properties` with the following:
            // ./gradlew updateDaemonJvm --jvm-version=21 --jvm-vendor=ADOPTIUM
        }
    }

    defaultConfig {
        applicationId = packageName
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = buildVersionCode
        versionName = flutter.versionName
        manifestPlaceholders["googleApiKey"] = keystoreProperties["googleApiKey"] ?: "NONE"
    }

    // remove dependency metadata from build artifacts
    // cf https://izzyondroid.org/about/security/ApkScans/#signingblock-checks
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    packaging {
        // exclude redundant `BouncyCastle` subpackage files
        resources.excludes.add("META-INF/LICENSE.md")
    }

    signingConfigs {
        val storeFilePath = keystoreProperties["storeFile"] as String?
        if (storeFilePath != null) {
            println("Create signing config for release using file=$storeFilePath")
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(storeFilePath)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }

        // Shared debug keystore, committed to the repository, so that `debug`/`profile`
        // builds have the same signature on every machine (and can update each other).
        create("sharedDebug") {
            storeFile = file("debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }

    flavorDimensions += "store"

    productFlavors {
        create("play") {
            // Google Play
            dimension = "store"
        }

        create("izzy") {
            // IzzyOnDroid
            // check offending libraries with `scanapk`
            // cf https://android.izzysoft.de/articles/named/app-modules-2
            dimension = "store"
        }

        create("libre") {
            // F-Droid
            // check offending libraries with `fdroidserver`
            // cf https://f-droid.org/en/docs/Submitting_to_F-Droid_Quick_Start_Guide/
            dimension = "store"
            applicationIdSuffix = ".libre"
        }

        create("custom") {
            // private fork build
            // same feature set as `play`, but without Crashlytics, and with a distinct application id
            // so it can be installed alongside the stock Aves
            dimension = "store"
            applicationIdSuffix = ".custom"
        }
    }

    buildFeatures {
        buildConfig = true
        resValues = true
        // The fork-only ReFra editor is a native Compose UI hosted by this module.
        compose = true
    }

    buildTypes {
        getByName("debug") {
            applicationIdSuffix = ".debug"
            signingConfig = signingConfigs.getByName("sharedDebug")
        }

        getByName("profile") {
            applicationIdSuffix = ".profile"
            signingConfig = signingConfigs.getByName("sharedDebug")
        }

        getByName("release") {
            if (signingConfigs.names.contains("release")) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                println("Skip release signing as it is not configured")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")

            // NDK ABI filters are incompatible with split APK generation,
            // but filters are necessary to exclude x86 native libs from universal APKs
            // cf https://github.com/flutter/flutter/issues/37566#issuecomment-640879500
            var useNdkAbiFilters = true
            if (rootProject.extra.has("split-per-abi")) {
                val splitPerAbi = rootProject.extra["split-per-abi"]
                if (splitPerAbi == "true" || splitPerAbi == true) {
                    useNdkAbiFilters = false
                }
            }
            if (useNdkAbiFilters) {
                ndk {
                    //noinspection ChromeOsAbiSupport
                    abiFilters += listOf("armeabi-v7a", "arm64-v8a", "x86_64")
                }
            }
        }
    }
}

androidComponents {
    val abiCodes = mapOf(
        "armeabi-v7a" to 1,
        "arm64-v8a" to 2,
        "x86" to 3,
        "x86_64" to 4
    )
    // `--target-platform` narrows the bundled native libraries without creating an ABI-split
    // output, so an output filter alone would miss the offset for those builds.
    val targetPlatformAbi = mapOf(
        "android-arm" to "armeabi-v7a",
        "android-arm64" to "arm64-v8a",
        "android-x64" to "x86_64"
    )[project.findProperty("target-platform") as String?]

    onVariants(selector().all()) { variant ->
        val applicationId = variant.applicationId.get()
        println("`onVariants` applicationId=${applicationId} variant=${variant.name}")

        variant.resValues.apply {
            put(variant.makeResValueKey("string", "screen_saver_settings_activity"), ResValue("$applicationId/$packageName.ScreenSaverSettingsActivity"))
            put(variant.makeResValueKey("string", "search_provider"), ResValue("$applicationId.search_provider"))
        }

        variant.outputs.forEach { output ->
            val abi = output.filters.find { it.filterType == FilterType.ABI }?.identifier ?: targetPlatformAbi
            val baseAbiVersionCode = abiCodes[abi]
            if (baseAbiVersionCode != null) {
                val versionCode = output.versionCode.get()
                val versionCodeOverride = versionCode * 100 + baseAbiVersionCode
                println("  output versionCodeOverride=$versionCodeOverride for versionCode=$versionCode abi=$abi")
                output.versionCode = versionCodeOverride
            }
        }
    }

    onVariants(selector().withFlavor("store", "izzy")) { variant ->
        // uncompressed native libraries are recommended:
        // https://developer.android.com/build/releases/agp-4-2-0-release-notes#compress-native-libs-dsl
        // but compressed native libraries yield smaller APK files, following Izzy's policy
        variant.packaging.jniLibs.useLegacyPackaging = true
    }
}

flutter {
    source = "../.."
}

repositories {
    maven {
        url = uri("https://jitpack.io")
        content {
            includeGroup("com.github.contentauth")
            includeGroup("com.github.deckerst")
            includeGroup("com.github.deckerst.mp4parser")
            // ReFra editor adjustments: stack blur and sharpness primitives.
            includeGroup("com.github.awxkee")
        }
    }
    maven {
        url = uri("https://s3.amazonaws.com/repo.commonsware.com")
        content {
            excludeGroupByRegex("com\\.github\\.deckerst.*")
        }
    }
}

dependencies {
    // cf https://developer.android.com/studio/write/java8-support#library-desugaring
    coreLibraryDesugaring(libs.android.desugarJdkLibs)

    implementation(libs.kotlinx.coroutines.android)
    implementation(libs.kotlinx.serialization.json)

    implementation(libs.compose.activity)
    implementation(libs.compose.adaptive)
    implementation(libs.compose.adaptive.layout)
    implementation(libs.compose.adaptive.navigation)
    implementation(libs.compose.animation)
    implementation(libs.compose.foundation)
    implementation(libs.compose.lifecycle.runtime)
    implementation(libs.compose.lifecycle.viewmodel)
    implementation(libs.compose.material.icons.extended)
    implementation(libs.compose.material3)
    implementation(libs.compose.navigation)
    implementation(libs.compose.runtime)
    implementation(libs.compose.ui)
    implementation(libs.compose.ui.graphics)
    implementation(libs.compose.ui.tooling.preview)
    // ONNX Runtime (CPU + NNAPI) powers the editor's Smart tools.
    implementation(libs.onnxruntime.android)

    implementation(libs.androidx.annotation)
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.ktx)
    implementation(libs.androidx.performance)
    implementation(libs.androidx.lifecycle)
    implementation(libs.androidx.media)
    // Jetpack `security-crypto` library is deprecated:
    // https://developer.android.com/privacy-and-security/cryptography#security-crypto-jetpack-deprecated
    implementation(libs.androidx.security.crypto)
    implementation(libs.androidx.work.runtime)

    implementation(libs.bouncycastle.bcpg)
    implementation(libs.bouncycastle.bcpkix)
    implementation(libs.commonsware.cwac)
    implementation(libs.contentauth.c2pa)
    implementation(libs.metadata.extractor)
    implementation(libs.glide)
    implementation(libs.glide.compose)
    implementation(libs.google.material)
    // SLF4J implementation for `mp4parser`
    implementation(libs.slf4j)
    // Photo Lab / imaging helpers used by the ported ReFra adjustments (stack blur, sharpness).
    implementation(libs.aire)
    // Encoders for the source formats the editor writes back (JXL, AVIF/HEIC).
    implementation(libs.avif.coder)
    implementation(libs.jxl.coder)
    // Zoomable image surface used by the editor preview.
    implementation(libs.zoomimage.compose.glide)

    // forked, built by JitPack:
    // - https://jitpack.io/p/deckerst/Android-TiffBitmapFactory
    // - https://jitpack.io/p/deckerst/androidsvg
    // - https://jitpack.io/p/deckerst/mp4parser
    // - https://jitpack.io/p/deckerst/pixymeta-android
    implementation(libs.deckerst.tiffbitmapfactory)
    implementation(libs.deckerst.androidsvg)
    implementation(libs.deckerst.mp4parser.isoparser)
    implementation(libs.deckerst.mp4parser.muxer)
    implementation(libs.deckerst.pixymeta)
    implementation(project(":exifinterface"))

    testImplementation(libs.junit)
    // Gradle 9 no longer bundles the JUnit Platform launcher, and the Kotlin
    // tests are written against JUnit Jupiter.
    testRuntimeOnly(libs.junit.platform.launcher)

    ksp(libs.glideKsp)

    compileOnly(rootProject.findProject(":streams_channel")!!)
}

// The Kotlin unit tests use JUnit Jupiter, which Gradle's default JUnit 4
// runner never discovers.
tasks.withType<Test>().configureEach {
    useJUnitPlatform()
}

if (rootProject.extra["aves_useCrashlytics"] as Boolean) {
    println("Building flavor with Crashlytics plugin")
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
} else {
    println("Building flavor without reporting plugin")
}
