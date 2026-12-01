import java.util.Properties
import com.android.build.api.dsl.ApplicationExtension
import org.gradle.api.Action
import org.gradle.api.GradleException
import org.gradle.api.execution.TaskExecutionGraph

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

val debugSigningProperties = Properties()
val debugSigningPropertiesFile = rootProject.file("key.properties")
if (debugSigningPropertiesFile.isFile) {
    debugSigningPropertiesFile.inputStream().use {
        debugSigningProperties.load(it)
    }
}

val releaseSigningProperties = Properties()
val releaseSigningPropertiesFile = rootProject.file("release-key.properties")
if (releaseSigningPropertiesFile.isFile) {
    releaseSigningPropertiesFile.inputStream().use {
        releaseSigningProperties.load(it)
    }
}

fun requiredSigningProperty(
    properties: Properties,
    name: String,
    propertiesFile: String,
): String =
    properties.getProperty(name)
        ?.takeIf(String::isNotBlank)
        ?: error("Missing '$name' in android/$propertiesFile.")

val productionSigningPropertyNames = listOf(
    "storeFile",
    "storePassword",
    "keyAlias",
    "keyPassword",
)
val missingProductionSigningProperties = productionSigningPropertyNames.filter {
    releaseSigningProperties.getProperty(it).isNullOrBlank()
}
val productionKeystoreFile = releaseSigningProperties
    .getProperty("storeFile")
    ?.takeIf(String::isNotBlank)
    ?.let { rootProject.file(it) }
val productionSigningIsConfigured =
    releaseSigningPropertiesFile.isFile &&
        missingProductionSigningProperties.isEmpty() &&
        productionKeystoreFile?.isFile == true

val productionReleaseArtifactTasks = setOf(
    "assembleProductionRelease",
    "bundleProductionRelease",
    "packageProductionRelease",
    "packageProductionReleaseBundle",
    "packageProductionReleaseUniversalApk",
    "signProductionReleaseBundle",
)
gradle.taskGraph.whenReady(object : Action<TaskExecutionGraph> {
    override fun execute(taskGraph: TaskExecutionGraph) {
        if (taskGraph.allTasks.any { it.name in productionReleaseArtifactTasks }) {
            if (!releaseSigningPropertiesFile.isFile) {
                throw GradleException(
                    "Production release requires android/release-key.properties.",
                )
            }
            if (missingProductionSigningProperties.isNotEmpty()) {
                throw GradleException(
                    "Production signing properties are missing or blank: " +
                        "${missingProductionSigningProperties.joinToString()}.",
                )
            }
            if (productionKeystoreFile?.isFile != true) {
                throw GradleException(
                    "The Production keystore referenced by " +
                        "android/release-key.properties was not found.",
                )
            }
        }
    }
})

val appExtension = extensions.getByType<ApplicationExtension>()

android {
    namespace = "com.buildarchsolutions.buildarch"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    signingConfigs {
        if (debugSigningPropertiesFile.isFile) {
            create("buildArchDebug") {
                storeFile = rootProject.file(
                    requiredSigningProperty(
                        debugSigningProperties,
                        "storeFile",
                        "key.properties",
                    ),
                )
                storePassword = requiredSigningProperty(
                    debugSigningProperties,
                    "storePassword",
                    "key.properties",
                )
                keyAlias = requiredSigningProperty(
                    debugSigningProperties,
                    "keyAlias",
                    "key.properties",
                )
                keyPassword = requiredSigningProperty(
                    debugSigningProperties,
                    "keyPassword",
                    "key.properties",
                )
            }
        }
        if (productionSigningIsConfigured) {
            create("productionRelease") {
                val releaseStoreFile = rootProject.file(
                    requiredSigningProperty(
                        releaseSigningProperties,
                        "storeFile",
                        "release-key.properties",
                    ),
                )
                check(releaseStoreFile.isFile) {
                    "Production Android keystore file was not found."
                }
                storeFile = releaseStoreFile
                storePassword = requiredSigningProperty(
                    releaseSigningProperties,
                    "storePassword",
                    "release-key.properties",
                )
                keyAlias = requiredSigningProperty(
                    releaseSigningProperties,
                    "keyAlias",
                    "release-key.properties",
                )
                keyPassword = requiredSigningProperty(
                    releaseSigningProperties,
                    "keyPassword",
                    "release-key.properties",
                )
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.buildarchsolutions.buildarch"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "environment"

    productFlavors {
        create("development") {
            dimension = "environment"
        }

        create("production") {
            dimension = "environment"
        }
    }

}

androidComponents {
    onVariants(selector().all()) { variant ->
        when (variant.name) {
            "developmentDebug", "developmentRelease" -> {
                if (debugSigningPropertiesFile.isFile) {
                    variant.signingConfig.setConfig(
                        appExtension.signingConfigs.getByName("buildArchDebug"),
                    )
                }
            }

            "productionRelease" -> {
                if (productionSigningIsConfigured) {
                    variant.signingConfig.setConfig(
                        appExtension.signingConfigs.getByName("productionRelease"),
                    )
                }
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
