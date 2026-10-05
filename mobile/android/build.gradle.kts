allprojects {
    repositories {
        google()
        mavenCentral()
        // F00-HOTFIX backup: aggregated Google Maven + Maven Central mirror.
        // Reachable from VPN-restricted networks (e.g. Iran); harmless where
        // google()/mavenCentral() already work. Keep last as a fallback.
        maven("https://maven.aliyun.com/repository/public/")
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
