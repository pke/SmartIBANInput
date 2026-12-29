plugins {
    id("com.android.library")
    kotlin("android")
}
android {
    namespace = "app.smartiban.view"
    compileSdk = 36
    defaultConfig { minSdk = 23 }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
dependencies { api(project(":kotlin")) }
