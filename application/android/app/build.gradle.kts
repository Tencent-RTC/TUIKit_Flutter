import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream
import org.gradle.api.artifacts.type.ArtifactTypeDefinition

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.tencent.uikit.app_uikit"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.trtc.uikit.livekit.example"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            excludes += setOf(
                "lib/armeabi/**",
                "lib/armeabi-v7a/**",
                "lib/x86/**",
                "lib/x86_64/**",
                "lib/mips/**",
                "lib/mips64/**",
                "lib/riscv64/**",
            )
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    // TEBeautyKit references OkHttp in Release builds, with or without a CI AtomicXCore AAR.
    implementation("com.squareup.okhttp3:okhttp:3.12.12")
}

// CallKit 5.0.0 needs rtc_room_engine 4.3.x AAR (libtuikitengineroom.so and the
// TUIVideoView/SoLoader classes), while AtomicXCore 5.4.0 ships atomicx-core AAR
// (libatomicengine.so). Both AARs contain the same
// com.tencent.cloud.tuikit.engine.base.* utility classes, which D8 rejects.
// Strip only those duplicates from the room-engine AAR at build time; the
// atomicx-core copy is used instead.
val roomEngineAar = configurations.detachedConfiguration(dependencies.create("io.trtc.uikit:rtc_room_engine:4.3.+")).apply {
    isTransitive = false
    attributes.attribute(ArtifactTypeDefinition.ARTIFACT_TYPE_ATTRIBUTE, "aar")
}
val strippedRoomEngineAar = layout.buildDirectory.file("generated/room_engine_stripped.aar")
val stripRoomEngineAar = tasks.register("stripRoomEngineAar") {
    inputs.files(roomEngineAar)
    outputs.file(strippedRoomEngineAar)
    doLast {
        val target = strippedRoomEngineAar.get().asFile
        target.parentFile.mkdirs()
        ZipOutputStream(target.outputStream().buffered()).use { out ->
            ZipFile(roomEngineAar.singleFile).use { aar ->
                for (entry in aar.entries()) {
                    if (entry.name == "classes.jar") {
                        val stripped = ByteArrayOutputStream()
                        ZipInputStream(ByteArrayInputStream(aar.getInputStream(entry).use { it.readBytes() })).use { jar ->
                            ZipOutputStream(stripped).use { jarOut ->
                                var item = jar.nextEntry
                                while (item != null) {
                                    if (!item.name.startsWith("com/tencent/cloud/tuikit/engine/base/")) {
                                        jarOut.putNextEntry(ZipEntry(item.name))
                                        jar.copyTo(jarOut)
                                        jarOut.closeEntry()
                                    }
                                    item = jar.nextEntry
                                }
                            }
                        }
                        out.putNextEntry(ZipEntry(entry.name))
                        out.write(stripped.toByteArray())
                        out.closeEntry()
                    } else {
                        out.putNextEntry(ZipEntry(entry.name))
                        if (!entry.isDirectory) aar.getInputStream(entry).use { it.copyTo(out) }
                        out.closeEntry()
                    }
                }
            }
        }
    }
}
configurations.configureEach {
    exclude(group = "io.trtc.uikit", module = "rtc_room_engine")
}
dependencies {
    implementation(files(strippedRoomEngineAar).builtBy(stripRoomEngineAar))
}

// CI-only: the Flutter plugin uses the downloaded AAR to compile; only the app
// module packages it. AGP does not allow a local AAR as an Android library's api.
providers.gradleProperty("atomicXCoreLocalAar").orNull?.let { aar ->
    dependencies {
        implementation(files(aar))
    }
}

flutter {
    source = "../.."
}
