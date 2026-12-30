#!/usr/bin/env python3
"""Menerapkan identitas FINORA pada folder android/ hasil `flutter create`.

Aman dijalankan berulang. Berhenti dengan pesan jelas bila templat berubah.
"""
import shutil
import sys
from pathlib import Path

APP = Path(__file__).resolve().parent.parent
MAIN = APP / "android" / "app" / "src" / "main"
GRADLE = APP / "android" / "app" / "build.gradle.kts"
MARKER = "// FINORA"

GRADLE_BLOCK = '''
// FINORA
android {
    defaultConfig {
        applicationId = "com.finora.app"
    }
}

val finoraKeystore: String? = System.getenv("FINORA_KEYSTORE_PATH")
if (!finoraKeystore.isNullOrEmpty()) {
    android {
        signingConfigs {
            create("finora") {
                storeFile = file(finoraKeystore)
                storePassword = System.getenv("FINORA_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("FINORA_KEY_ALIAS")
                keyPassword = System.getenv("FINORA_KEY_PASSWORD")
            }
        }
        buildTypes {
            getByName("release") {
                signingConfig = signingConfigs.getByName("finora")
            }
        }
    }
}
'''


def fail(message):
    sys.exit(f"configure_android: {message}")


if not GRADLE.exists():
    fail("android/app/build.gradle.kts tidak ada. Jalankan `flutter create` dulu.")

gradle = GRADLE.read_text()
if MARKER not in gradle:
    GRADLE.write_text(gradle + GRADLE_BLOCK)

manifest_path = MAIN / "AndroidManifest.xml"
manifest = manifest_path.read_text()
if 'android:label="FINORA"' not in manifest:
    if 'android:label="finora"' not in manifest:
        fail("label aplikasi tidak ditemukan di AndroidManifest.xml")
    manifest_path.write_text(
        manifest.replace('android:label="finora"', 'android:label="FINORA"'))

shutil.copytree(APP / "branding" / "res", MAIN / "res", dirs_exist_ok=True)
print("Konfigurasi Android FINORA diterapkan.")
