plugins {
    id("com.android.application")
    kotlin("android")
}
android {
    sourceSets["main"].res.srcDir(rootProject.file("artwork/android-res"))
    sourceSets["main"].res.srcDir(rootProject.file("artwork/android-View"))
    namespace = "app.smartiban.demo"
    compileSdk = 36
    defaultConfig {
        applicationId = "app.dudesoft.smartiban.demo"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        minSdk = 23
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
dependencies {
    implementation(project(":android-view"))
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("androidx.test.ext:junit:1.3.0")
    implementation("com.google.android.material:material:1.13.0")
}
