import com.android.build.gradle.internal.api.BaseVariantOutputImpl
import java.io.File
import java.util.Properties
import javax.xml.parsers.DocumentBuilderFactory
import javax.xml.transform.OutputKeys
import javax.xml.transform.TransformerFactory
import javax.xml.transform.dom.DOMSource
import javax.xml.transform.stream.StreamResult
import org.gradle.api.file.DirectoryProperty
import org.w3c.dom.Element

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val flutterVersionCode = 1
val flutterVersionName = "1.0.0"
val appId = "com.gzctdi.dform_core"

// 签名配置：从 key.properties 读取（文件不入库，禁止明文密码进版本库）。
// 创建 android/key.properties：
//   storeFile=../gzctdi.jks
//   storePassword=xxx / keyAlias=xxx / keyPassword=xxx
val keystoreProperties = Properties().apply {
    val propsFile = rootProject.file("key.properties")
    if (propsFile.exists()) {
        propsFile.inputStream().use { load(it) }
    }
}

fun getGitVersion(): String =
    ProcessBuilder("git", "rev-list", "--count", "HEAD")
        .directory(rootDir)
        .start()
        .inputStream
        .bufferedReader()
        .use { it.readText().trim() }

val ANDROID_NS = "http://schemas.android.com/apk/res/android"

fun isLauncherFilter(filter: Element): Boolean {
    val actionName = "android.intent.action.MAIN"
    val categoryName = "android.intent.category.LAUNCHER"
    val actions = filter.getElementsByTagName("action")
    val categories = filter.getElementsByTagName("category")
    val hasMain = (0 until actions.length).any {
        (actions.item(it) as? Element)?.getAttributeNS(ANDROID_NS, "name") == actionName
    }
    val hasLauncher = (0 until categories.length).any {
        (categories.item(it) as? Element)?.getAttributeNS(ANDROID_NS, "name") == categoryName
    }
    return hasMain && hasLauncher
}

/**
 * 合并后的 Manifest 修复：禁止备份、清空 taskAffinity、非白名单组件强制 exported=false。
 * 等价于原 manifest.gradle（Groovy XmlParser 版本），已内联到 app 构建脚本。
 */
fun repairManifest(file: File) {
    if (!file.exists()) return
    val document = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(file)
    val application = document.getElementsByTagName("application").item(0) as? Element ?: return
    application.setAttributeNS(ANDROID_NS, "android:allowBackup", "false")
    application.setAttributeNS(ANDROID_NS, "android:taskAffinity", "")

    val children = application.childNodes
    val whiteList = mutableSetOf<String>()
    for (i in 0 until children.length) {
        val node = children.item(i) as? Element ?: continue
        if (node.tagName != "activity") continue
        val filters = node.getElementsByTagName("intent-filter")
        if ((0 until filters.length).any { isLauncherFilter(filters.item(it) as Element) }) {
            whiteList.add(node.getAttributeNS(ANDROID_NS, "name"))
        }
    }

    val componentTypes = setOf("activity", "provider", "service", "receiver")
    for (i in 0 until children.length) {
        val node = children.item(i) as? Element ?: continue
        if (node.tagName !in componentTypes) continue
        val exported = if (node.hasAttributeNS(ANDROID_NS, "exported")) {
            node.getAttributeNS(ANDROID_NS, "exported")
        } else {
            null
        }
        val name = node.getAttributeNS(ANDROID_NS, "name")
        if (exported != "false" && name !in whiteList) {
            println(name)
            node.setAttributeNS(ANDROID_NS, "android:exported", "false")
        }
    }

    TransformerFactory.newInstance().newTransformer().apply {
        setOutputProperty(OutputKeys.INDENT, "yes")
        setOutputProperty("{http://xml.apache.org/xslt}indent-amount", "4")
    }.transform(DOMSource(document), StreamResult(file))
}

android {
    namespace = "com.gzctdi.example"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_1_8)
        }
    }

    sourceSets["main"].java.srcDir("src/main/kotlin")

    defaultConfig {
        applicationId = appId
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutterVersionCode
        versionName = flutterVersionName

        ndk {
            abiFilters.addAll(listOf("armeabi-v7a", "arm64-v8a", "x86_64", "x86"))
            // cFlags 已在 AGP 8.13 移除；如需 C/C++ 编译参数，请写入 CMakeLists.txt 或 Application.mk
        }
    }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        getByName("release") {
            isMinifyEnabled = true
            isShrinkResources = true
            if (keystoreProperties.isNotEmpty()) {
                signingConfig = signingConfigs.getByName("release")
            }
            proguardFiles(getDefaultProguardFile("proguard-android.txt"), "proguard-rules.pro")
            resValue("string", "app_name", "dform_core 示例")
        }

        getByName("debug") {
            applicationIdSuffix = ".debug"
            signingConfig = signingConfigs.getByName("debug")
            resValue("string", "app_name", "dform_core 测试版")
        }
    }

    applicationVariants.configureEach {
        val userName = System.getProperty("user.name")
        outputs.configureEach {
            val output = this as? BaseVariantOutputImpl
            val apkName = "GZCTDI_DFORM_CORE_V$flutterVersionName" +
                "(${userName}_${output?.name}_${getGitVersion()}).apk"
            output?.outputFileName = apkName

            val manifestTask = processManifestProvider.get()
            manifestTask.doLast {
                val dir = manifestTask.property("multiApkManifestOutputDirectory") as DirectoryProperty
                repairManifest(File(dir.get().asFile, "AndroidManifest.xml"))
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib")
}
