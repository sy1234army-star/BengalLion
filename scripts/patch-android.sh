#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_DIR="$ROOT_DIR/android"
MANIFEST="$ANDROID_DIR/app/src/main/AndroidManifest.xml"
JAVA_ROOT="$ANDROID_DIR/app/src/main/java"
APP_ID_PATH="com/shsecure/messenger"
MAIN_DIR="$JAVA_ROOT/$APP_ID_PATH"
MAIN_JAVA="$MAIN_DIR/MainActivity.java"
MAIN_KT="$MAIN_DIR/MainActivity.kt"

if [[ ! -f "$MANIFEST" ]]; then
  echo "AndroidManifest.xml not found. Run 'npx cap add android' first." >&2
  exit 1
fi

python3 - "$MANIFEST" <<'PY'
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

path = Path(sys.argv[1])
ET.register_namespace("android", "http://schemas.android.com/apk/res/android")

tree = ET.parse(path)
root = tree.getroot()

ANDROID = "{http://schemas.android.com/apk/res/android}"

permissions = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.CAMERA",
    "android.permission.RECORD_AUDIO",
    "android.permission.MODIFY_AUDIO_SETTINGS",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.WAKE_LOCK",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_MICROPHONE",
    "android.permission.FOREGROUND_SERVICE_CAMERA"
]

existing_permissions = {
    node.get(ANDROID + "name")
    for node in root.findall("uses-permission")
}

for permission in permissions:
    if permission not in existing_permissions:
        node = ET.Element("uses-permission")
        node.set(ANDROID + "name", permission)
        root.insert(0, node)

features = [
    ("android.hardware.camera.any", "false"),
    ("android.hardware.microphone", "false")
]

existing_features = {
    node.get(ANDROID + "name")
    for node in root.findall("uses-feature")
}

for name, required in features:
    if name not in existing_features:
        node = ET.Element("uses-feature")
        node.set(ANDROID + "name", name)
        node.set(ANDROID + "required", required)
        root.insert(0, node)

application = root.find("application")
if application is None:
    raise SystemExit("Manifest has no <application> element")

application.set(ANDROID + "usesCleartextTraffic", "false")

main_activity = None
for activity in application.findall("activity"):
    name = activity.get(ANDROID + "name", "")
    if name.endswith(".MainActivity") or name == "com.shsecure.messenger.MainActivity":
        main_activity = activity
        break

if main_activity is None:
    raise SystemExit("MainActivity declaration not found in AndroidManifest.xml")

main_activity.set(ANDROID + "windowSoftInputMode", "adjustResize")
main_activity.set(ANDROID + "screenOrientation", "unspecified")

tree.write(path, encoding="utf-8", xml_declaration=True)
PY

mkdir -p "$MAIN_DIR"

if [[ -f "$MAIN_KT" ]]; then
  python3 - "$MAIN_KT" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()

if "SH_RUNTIME_PERMISSION_PATCH" in text:
    raise SystemExit(0)

package_line = "package com.shsecure.messenger"
if package_line not in text:
    raise SystemExit("Unexpected MainActivity.kt package")

patched = r'''package com.shsecure.messenger

// SH_RUNTIME_PERMISSION_PATCH
import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.getcapacitor.BridgeActivity

class MainActivity : BridgeActivity() {
    companion object {
        private const val SH_MEDIA_PERMISSION_REQUEST = 9042
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        val permissions = mutableListOf(
            Manifest.permission.CAMERA,
            Manifest.permission.RECORD_AUDIO
        )

        if (android.os.Build.VERSION.SDK_INT >= 33) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
        }

        val missing = permissions.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }

        if (missing.isNotEmpty()) {
            ActivityCompat.requestPermissions(
                this,
                missing.toTypedArray(),
                SH_MEDIA_PERMISSION_REQUEST
            )
        }
    }

    override fun onPause() {
        super.onPause()
        // The web app separately controls call/media lifetime.
        // KEEP_SCREEN_ON remains attached to the activity while a call UI may be active.
    }
}
'''

path.write_text(patched)
PY
else
  cat > "$MAIN_JAVA" <<'JAVA'
package com.shsecure.messenger;

// SH_RUNTIME_PERMISSION_PATCH
import android.Manifest;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.view.WindowManager;

import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import com.getcapacitor.BridgeActivity;

import java.util.ArrayList;
import java.util.List;

public class MainActivity extends BridgeActivity {
    private static final int SH_MEDIA_PERMISSION_REQUEST = 9042;

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        List<String> permissions = new ArrayList<>();
        permissions.add(Manifest.permission.CAMERA);
        permissions.add(Manifest.permission.RECORD_AUDIO);

        if (Build.VERSION.SDK_INT >= 33) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS);
        }

        List<String> missing = new ArrayList<>();
        for (String permission : permissions) {
            if (ContextCompat.checkSelfPermission(this, permission)
                    != PackageManager.PERMISSION_GRANTED) {
                missing.add(permission);
            }
        }

        if (!missing.isEmpty()) {
            ActivityCompat.requestPermissions(
                    this,
                    missing.toArray(new String[0]),
                    SH_MEDIA_PERMISSION_REQUEST
            );
        }
    }
}
JAVA
fi

echo "Android manifest/runtime permission patch applied successfully."
