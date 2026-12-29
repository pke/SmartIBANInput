pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
rootProject.name = "SmartIBANInput"
include(":kotlin", ":compose")
include(":android-view", ":android-demo")
include(":compose-demo")
