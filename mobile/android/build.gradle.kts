allprojects {
    repositories {
        google()
        mavenCentral()
        // F00-HOTFIX backup: aggregated Google Maven + Maven Central mirror.
        // F02: Aliyun is unreachable from this network (TCP connect
        // timeouts), so it was rotated to Tencent's aggregate mirror. Kept
        // last as a fallback; inert while dependencyResolutionManagement uses
        // PREFER_SETTINGS (settings repositories win).
        maven("https://mirrors.cloud.tencent.com/nexus/repository/maven-public/")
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
