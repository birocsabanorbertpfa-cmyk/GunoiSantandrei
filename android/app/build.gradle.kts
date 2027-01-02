import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
}

android {
    namespace = "ro.gunoisantandrei"
    compileSdk = 36

    defaultConfig {
        applicationId = "ro.gunoisantandrei"
        minSdk = 26
        targetSdk = 36
        versionCode = 5
        versionName = "0.5"
        buildConfigField(
            "String",
            "CALENDAR_URL",
            "\"https://raw.githubusercontent.com/birocsabanorbertpfa-cmyk/GunoiSantandrei/main/naptar/naptar.json\"",
        )
    }

    // Shown in Settings under "Write to me"; the row is hidden while this is empty.
    defaultConfig.buildConfigField("String", "CONTACT_EMAIL", "\"\"")

    // Sample notifications can be asked for in Settings. Never in the store version.
    defaultConfig.buildConfigField("boolean", "TRYOUT", "false")

    androidResources {
        @Suppress("UnstableApiUsage")
        generateLocaleConfig = true
    }

    // The signing key never enters the repo; without keystore.properties the release build is unsigned.
    val keystoreProps = rootProject.file("keystore.properties").takeIf { it.exists() }?.let { f ->
        Properties().apply { f.inputStream().use { load(it) } }
    }
    signingConfigs {
        if (keystoreProps != null) create("release") {
            storeFile = file(keystoreProps.getProperty("storeFile"))
            storePassword = keystoreProps.getProperty("storePassword")
            keyAlias = keystoreProps.getProperty("keyAlias")
            keyPassword = keystoreProps.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
        debug { buildConfigField("boolean", "TRYOUT", "true") }
        // What we put on our own phones: the release build, plus the sample notifications.
        create("tryout") {
            initWith(getByName("release"))
            signingConfig = signingConfigs.getByName("debug")
            matchingFallbacks += "release"
            buildConfigField("boolean", "TRYOUT", "true")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
    // The bundled calendar is the very file the app later downloads: one source for Android and iOS.
    sourceSets["main"].assets.srcDir("../../naptar")
}

kotlin { jvmToolchain(17) }

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.work.runtime)
    implementation(libs.androidx.glance.appwidget)
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.ui.tooling.preview)
    implementation(libs.compose.material3)
    debugImplementation(libs.compose.ui.tooling)
    implementation(libs.kotlinx.serialization.json)
    testImplementation(libs.junit)
}
