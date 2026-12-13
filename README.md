# SH Secure Messenger

Single-file encrypted messenger wrapped as an Android application with Capacitor.

The web application itself lives in:

    www/index.html

The Android project is generated automatically by GitHub Actions, so you do not need to manually create or commit the android/ directory.

## Important security and deployment facts

This application preserves the original Firebase Realtime Database, PeerJS and CryptoJS compatibility behavior while adding stronger client-side encryption and call recovery.

You must still configure the following for a real deployment:

1. Firebase Authentication if you want server-enforced ownership of user identities.
2. Restrictive Firebase Realtime Database Security Rules.
3. A real TURN service for reliable calls across carrier NAT, enterprise Wi-Fi and restrictive firewalls.
4. FCM plus server-side push infrastructure if you require incoming ringing while the Android application is fully closed.

Do not put permanent TURN credentials in www/index.html.

The preferred deployment is a short-lived TURN credential endpoint configured in the ICE_CONFIG block near the top of www/index.html.

## TURN configuration

Open:

    www/index.html

Find:

    const ICE_CONFIG = {

The block contains placeholders such as:

    PUT_YOUR_TURN_URL_HERE
    PUT_YOUR_TURN_USERNAME_HERE
    PUT_YOUR_TURN_CREDENTIAL_HERE

For production, use TURN credentials with a short lifetime instead of permanent credentials.

Three realistic TURN options are:

- run coturn on your own VPS;
- use a managed WebRTC TURN provider;
- expose your own HTTPS endpoint that generates temporary coturn credentials.

For the best compatibility, provide relay listeners for:

- TURN over UDP;
- TURN over TCP;
- TURN TLS on port 443.

## Firebase Authentication

The recommended database.rules.json assumes Firebase Authentication.

The browser app retains its original visible User ID feature, but a visible/user-selected ID is not a cryptographic identity.

For production, enable Firebase Authentication, for example Anonymous Authentication or your own account system, then map the authenticated Firebase UID to the app's public user ID.

Do not deploy with public read/write database rules.

## Create the GitHub repository

1. Create a new empty GitHub repository.
2. Reproduce the directory structure from this project.
3. Upload every file from this package.
4. Commit the files to your default branch.
5. Open the Actions tab.
6. Run the "Build Android APK" workflow, or push a commit to trigger it.

The workflow installs dependencies, creates the Capacitor Android project if required, synchronizes www/, patches the generated Android project, builds a debug APK and uploads it as an Actions artifact.

## Debug APK

After the workflow finishes:

1. Open the GitHub repository.
2. Open Actions.
3. Open the completed "Build Android APK" run.
4. Scroll to Artifacts.
5. Download:

       SH-Messenger-debug-apk

6. Extract the downloaded artifact.
7. Install app-debug.apk on your Android device.

Android may require you to allow installation from the browser/file-manager application used to open the APK.

## Optional signed release APK

The workflow also contains a signed-release job.

It runs only when the following GitHub repository secrets exist:

    ANDROID_KEYSTORE_BASE64
    ANDROID_KEYSTORE_PASSWORD
    ANDROID_KEY_ALIAS
    ANDROID_KEY_PASSWORD

Create your own Android keystore locally. Never commit the keystore to Git.

Encode the keystore as base64 and save the encoded content as:

    ANDROID_KEYSTORE_BASE64

Store its passwords and alias in the other three secrets.

You must provide the real keystore yourself. No keystore is included in this project.

## Firebase rules deployment

database.rules.json is intentionally restrictive.

Before using it, enable Firebase Authentication and adapt any UID-to-public-ID mapping to your account model.

You can deploy rules using the Firebase CLI after linking this repository to your Firebase project.

Never weaken the rules to:

    ".read": true
    ".write": true

just to make testing easier.

## Android camera and microphone

The CI patch script adds the required Android manifest permissions, including CAMERA and RECORD_AUDIO.

WebRTC getUserMedia also requires runtime Android permissions.

Capacitor's WebView can service normal web permission requests, but the Android application must still have the corresponding manifest/runtime permissions. The generated application's WebChromeClient behavior should be validated on the target Capacitor version and Android devices.

The patch script includes a small native runtime-permission bridge in MainActivity so camera and microphone permissions are requested before the WebView is used.

## Background and closed-app calls

This package does not implement closed-app incoming-call ringing.

When the activity is visible, Firebase/PeerJS signaling works normally.

If you require calls to ring after Android has killed the application or while it has been fully closed, you need:

- Firebase Cloud Messaging;
- server-side push generation;
- Android notification/call UI handling;
- appropriate Android foreground-service behavior.

That cannot be implemented reliably by a static HTML document alone.

## CDN dependencies

The original external libraries remain exactly represented by CDN script tags in www/index.html:

- PeerJS 1.5.2
- Firebase App 8.10.1
- Firebase Database 8.10.1
- CryptoJS 4.1.1

The app checks for missing dependencies and displays a useful error rather than failing silently.

For a truly offline build, vendor audited copies of those libraries into www/vendor/ and update the loader. They are not fabricated or duplicated in this text package because the requirement is to retain the original external libraries.

## Icons and splash screens

No binary image resources are included.

You may generate native icons and splash screens yourself with @capacitor/assets.

A text-only guide is included at:

    resources/README.md

## Testing

Use two real devices whenever possible.

Test:

- text messages;
- Bengali and emoji messages;
- wrong and correct secret keys;
- old CryptoJS messages;
- images, video, files and voice notes;
- offline sending and reconnect;
- message retry and receipts;
- typing state;
- audio calls;
- video calls;
- front/back camera;
- video off/on;
- microphone mute;
- speaker control;
- screen sharing where available;
- call minimization;
- reject/busy/no-answer;
- Wi-Fi to Wi-Fi;
- Wi-Fi to mobile data;
- mobile data to mobile data;
- permission denial;
- interruption and reconnection;
- poor-network audio-only fallback.

This source has been reviewed statically. It has not been runtime-tested in your Firebase project, on your TURN service, or on physical Android/iOS devices.
