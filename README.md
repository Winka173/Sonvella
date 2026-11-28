# Sonvella

**Sound becomes a world.** Rain Observatory V2 pairs recorded rainfall with field wind and optional piano. Play the world, save a mix, set a sleep timer or open Rituals for a focus interval, breathing guidance and an authored journey.

## Repository and legal documents

Git contains source, platform configuration, tests and content metadata. Audio and preview captures are kept locally; artwork, icons and their masters are tracked in Git. The UI fonts (Be Vietnam Pro, Spectral) are tracked in `assets/fonts/` with their OFL notices, so Vietnamese never falls back to a face without its letters. To build after cloning, restore the local assets and the evidence referenced by the registries at their documented paths. See the [source archive](docs/SOURCE_ARCHIVE.md), [content setup](docs/STORE_CONTENT_SETUP.md) and [asset registry](docs/ASSET_REGISTRY.md).

The app includes the [Privacy Policy](docs/PRIVACY_POLICY.md) and [Terms of Service](docs/TERMS_OF_SERVICE.md) in English and Vietnamese. Open **About Sonvella** to read them offline.

## Development builds

Use Flutter 3.50.1 and Python 3.14. This workspace installed Flutter at `%LOCALAPPDATA%\SonvellaTools\flutter`. Use any compatible Flutter executable if it is already on PATH. On a Windows workstation without Developer Mode, set `FLUTTER_WINDOWS=false` in the shell only for the web build.

```powershell
$env:FLUTTER_WINDOWS = 'false'
.\tools\project\build.ps1 web -Development -Flutter "$env:LOCALAPPDATA/SonvellaTools/flutter/bin/flutter.bat"
py -3.14 tools/web/serve.py
```

Open `http://127.0.0.1:8786/` in a browser. In Studio, choose among six rain recordings and two listening perspectives. Saved mixes and new share codes retain the selected recording. The local server enables the SoLoud AudioWorklet backend. The versioned web starter cache enables offline reloads once populated. Browser storage policies can evict it.

Build an Android debug APK with an installed Android SDK and a supported JDK. The resulting APK is in `build/app/outputs/flutter-apk/`.

```powershell
$env:FLUTTER_WINDOWS = 'false'
$env:ANDROID_HOME = "$env:LOCALAPPDATA/Android/Sdk"
$env:JAVA_HOME = "$env:LOCALAPPDATA/SonvellaTools/jdk-21.0.13.1+2"
py -3.14 tools/project/build.py apk --development --flutter "$env:LOCALAPPDATA/SonvellaTools/flutter/bin/flutter.bat"
```

On a Mac with Xcode and Flutter on `PATH`, resolve packages and build the iOS Simulator app. For an unsigned device build, use `--no-codesign` in place of `--simulator`.

```sh
flutter pub get
python3 tools/project/build.py ios --development --simulator
```

The development switch permits internal testing with pending assets. Commercial builds validate the publisher's approval records. Android release builds use the signing configuration in the untracked `android/key.properties`. See [current status](docs/IMPLEMENTATION_STATUS.md), [test results](docs/TEST_REPORT.md) and [next actions](docs/NEXT_ACTIONS.md).
