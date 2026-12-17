# Daily Reader for macOS

## [📥 CLICK HERE to DOWNLOAD - Mac OS](https://github.com/stephentwig/dailytext_auto_reader_macos/releases/download/v1.1.0-beta.1/Daily-Reader-1.1.0.dmg)

**Daily Reader 1.1.0** · Mac installer (.dmg) · macOS 14 or later · Apple silicon and Intel

The link above downloads the Mac installer directly. You don’t need a GitHub account, Xcode or a separate voice model.

**Using Windows?** [🪟 Download Daily Reader for Windows PC](https://github.com/stephentwig/dailytext_auto_reader_windows)

Read or listen to today’s English scripture and commentary from [Watchtower Online Library](https://wol.jw.org/en/wol/h/r1/lp-e). Start a reading from the app, ask Siri, or schedule it to play each day, even after you quit Daily Reader.

> **Test release.** This build is locally signed and hasn’t been notarized by Apple, so [macOS may block the first launch](#if-macos-blocks-daily-reader).

## Install Daily Reader

1. [**📥 CLICK HERE to DOWNLOAD**](https://github.com/stephentwig/dailytext_auto_reader_macos/releases/download/v1.1.0-beta.1/Daily-Reader-1.1.0.dmg) and wait for the installer to finish downloading.
2. **Open the disk image.** In Finder, open **Downloads** and double-click **Daily-Reader-1.1.0.dmg**.
3. **Copy the app.** Drag the **Daily Reader** icon on the left onto the **Applications** folder on the right and wait for the copy to finish.
4. **Eject the disk image.** Click the eject symbol beside **Daily Reader** in the Finder sidebar.
5. **Start listening.** Open **Finder → Applications → Daily Reader** while connected to the internet. Choose a **Reading voice** and click **Read aloud now**.

<img src="docs/install.png" alt="Installation diagram showing the Daily Reader icon on the left and an arrow pointing to the Applications folder on the right" width="680">

**Updating an existing copy?** First choose **Quit Daily Reader** from its menu bar icon. In step 3, drag the app into the folder that holds your existing copy and choose **Replace** when Finder asks. Reopen the installed copy and check your [daily schedule](#schedule-a-daily-reading).

### If macOS blocks Daily Reader

If macOS says it can’t verify the developer, cancel the alert and review [Apple’s safety guidance](https://support.apple.com/en-us/102445). Only proceed if you trust the source and have verified the download.

1. After trying to open Daily Reader from **Applications**, go to **Apple menu → System Settings → Privacy & Security**.
2. Scroll to **Security**. If **Open Anyway** appears beside **Daily Reader**, select it and follow the prompts. [Apple says this option is available for about an hour](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).

**Stop if macOS reports damage or malware.** Discard that copy and contact the maintainer. If your organization manages your Mac and blocks installation, contact your administrator.

<details>
<summary>How to verify the download (optional)</summary>

If you saved the installer in Downloads, open Terminal and run the following command.

```sh
shasum -a 256 ~/Downloads/Daily-Reader-1.1.0.dmg
```

Compare the first 64 characters with the SHA-256 value for this release. If they differ, discard the file.

```text
85dc117b03e4c40624ec7b61b1a2e4ce5746a6e94d3ff822cc656f75c02ee308
```

</details>

## Listen and read along

Daily Reader uses the English voices installed on your Mac. Speech is generated on the device without Kokoro or a separate speech service. Choose a speed from 0.75× to 1.40× and click **Preview voice** to try it.

![Daily Reader in light mode with a sample reading, the daily schedule and voice controls](docs/screenshots/reading.png)

*The light and dark mode screenshots use a sample reading and settings. The app retrieves the current reading when you open it.*

Daily Reader expands abbreviated Bible references and pauses before the commentary. Parenthetical scripture references and publication codes stay visible on the page but are skipped during playback.

| Action | Control |
| --- | --- |
| Play, pause or resume | Space |
| Stop | ⌘. |
| Refresh today’s reading | ⌘R |
| Change text size | **Aa** in the toolbar |
| Control playback with the window closed | Daily Reader’s menu bar icon |

![Dark mode during playback with a progress bar, Pause and Stop controls](docs/screenshots/playback.png)

## Pictures from the cited article

Scroll past the commentary to see pictures and captions from the referenced Watchtower article. Select the article title to open the source at the cited passage. The pictures appear in article order and can illustrate paragraphs beyond the day’s excerpt.

Pictures load separately, so you can start listening while they download. If a picture fails to load, click **Retry picture**. Articles without pictures still have a link to the source.

<img src="docs/screenshots/article.png" alt="The first illustration and caption from the cited Watchtower article below the commentary" width="670">

*Example from [Remain Jehovah’s Guest Forever!](https://wol.jw.org/en/wol/d/r1/lp-e/2024446) in The Watchtower, June 2024.*

## Schedule a daily reading

Click the pencil beside the time, choose a local time, click **Save** and turn on **Daily schedule**. A fresh installation starts with the switch off and the time set to 7 AM.

You can close the window or quit the app. A per-user macOS launch agent starts Daily Reader in the background at the scheduled time. Stay signed in and allow background launches. If the Mac is asleep, playback can start when it wakes that day. The alarm cannot wake a sleeping Mac or turn on a powered-off Mac.

If you move the app, open it once from its new location to update the alarm. Turn off **Daily schedule** before uninstalling to remove the launch agent.

## Ask Siri

Say **“Hey Siri, read me the daily text.”** The reading uses the voice and speed selected in Daily Reader.

To set up the phrase on another Mac, open Daily Reader once, then follow these steps.

1. Create a new shortcut in the **Shortcuts** app.
2. Add the **Open URLs** action and enter `dailytextreader://read-today`.
3. Name the shortcut **Read me the daily text** and run it once to check playback.

Siri uses the [name of the shortcut](https://support.apple.com/guide/shortcuts-mac/apd07c25bb38/mac). Enable listening for Siri on your Mac to use the hands-free phrase.

<img src="docs/screenshots/siri.png" alt="Daily Reader’s built-in instructions for creating the Siri shortcut" width="410">

## Add the desktop widget

The **Daily Text** widget shows today’s verse on your Mac desktop. Click the widget to open the full reading and commentary in Daily Reader.

![The Daily Text widget on the left side of the Mac desktop shows the same verse as Daily Reader in dark mode on the right](docs/screenshots/desktop-widget.png)

1. Control-click the desktop and choose **Edit Widgets**.
2. Search for **Daily Reader** or **Daily Text**.
3. Drag a small, medium or large widget onto the desktop and click **Done**.

macOS manages automatic widget updates. Click the refresh arrow on the widget to request an update.

## Build from source

Open [`DailyReader.xcodeproj`](DailyReader.xcodeproj) in Xcode, select the **DailyReader** scheme, choose **My Mac** and press **⌘R**. To build a release from the command line, select Xcode as the active developer directory and run the following from the repository root.

```sh
./Scripts/build.sh
```

The [build script](Scripts/build.sh) runs the offline tests, builds a universal release app, checks its local signature and creates `build/Daily Reader.zip`. Unzip it, move **Daily Reader.app** into Applications and open it once.

To create a disk image and SHA-256 checksum as well, use Python 3.10 or later and run this command instead.

```sh
./Scripts/build.sh --dmg
```

The script installs the packaging tools in `build/dmg-tools` on first use. It mounts the image read-only, checks the Finder layout and Applications link, then verifies a temporary copy of the app and widget. The DMG and checksum appear in `build/`. This workflow uses local signing. For wider distribution, follow [Apple’s Developer ID signing and notarization guidance](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

The Xcode project is checked in. If you change targets or source file layout, update [`project.yml`](project.yml) and run `xcodegen generate` with XcodeGen installed.

## Offline use and local data

The app saves the latest complete reading in `~/Library/Application Support/DailyReader/reading.json`. If the connection fails, you can read the saved copy. Older readings are labeled and never played as today’s scheduled reading. The sandboxed widget keeps its own copy.

Preferences stay in macOS user defaults. The main app runs outside the App Sandbox to manage its own scheduled job at `~/Library/LaunchAgents/com.keisha.dailyreader.mac.schedule.plist`. The Siri link contains only the request to start today’s reading.

## Credits

The artwork and speech conventions come from the [Android project](https://play.google.com/store/apps/details?id=com.keisha.dailyreader). Daily Reader is independently developed and is not affiliated with or endorsed by Jehovah’s Witnesses. The readings remain subject to their owners’ rights and the source site’s terms. Changes to the source page can affect retrieval.
