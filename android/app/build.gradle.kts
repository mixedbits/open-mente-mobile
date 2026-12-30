plugins {
    id("com.android.application") version "9.5.3"
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.10"
}

android {
    namespace = "io.mixedbits.openmente.mobile"
    compileSdk { version = release(37) }
    defaultConfig {
        applicationId = "io.mixedbits.openmente.mobile"
        minSdk = 24
        targetSdk = 37
        versionCode = 1
        versionName = "0.1.0"
    }
    buildFeatures { compose = true }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

dependencies {
    implementation(platform("androidx.compose:compose-bom:2026.02.01"))
    implementation("androidx.activity:activity-compose:1.8.2")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
}

providers.gradleProperty("localChannel").orNull?.let { directory ->
    android.sourceSets["debug"].jniLibs.srcDir(directory)
    android.sourceSets["debug"].assets.srcDir(layout.buildDirectory.dir("reader").get().asFile)
}
