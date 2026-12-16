# Daily Reader for macOS

Read or listen to today’s English scripture and commentary from [Watchtower Online Library](https://wol.jw.org/en/wol/h/r1/lp-e). Start a reading from the app, ask Siri, or schedule it to play each day, even after you quit Daily Reader.

Daily Reader runs on **macOS 14 or later** and uses the English voices installed on your Mac. Speech is generated on the device. No Kokoro model or separate speech service is required.

![Daily Reader in light mode with a sample reading, the daily schedule and voice controls](docs/screenshots/reading.png)

*The light and dark mode screenshots use a sample reading and settings. The app retrieves the current reading when you open it.*

## Install Daily Reader

The DMG works on Apple silicon and Intel Macs running macOS 14 or later. You don’t need Xcode to install it.

**Private test build.** The app is signed locally and hasn’t been notarized by Apple. macOS may block a downloaded copy on first launch. You can also [build from source](#build-from-source) on your own Mac.

1. Open the **Daily Reader** disk image (`.dmg`) from [GitHub Releases](https://github.com/stephentwig/dailytext_auto_reader_macos/releases). Downloads require access to this private repository.
2. Drag **Daily Reader** onto **Applications**. Wait for the copy to finish, then eject the disk image.
3. Open **Daily Reader** from **Applications** while connected to the internet. This gives your schedule and Siri shortcut a permanent app location.
4. Choose a **Reading voice**, adjust the speed from 0.75× to 1.40× and click **Preview voice**. Click **Read aloud now** to hear today’s reading.

## Listen and read along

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

Control-click the desktop, choose **Edit Widgets** and search for **Daily Reader** or **Daily Text**. Drag a small, medium or large widget onto the desktop and click **Done**. Click the widget to open the app or use the refresh arrow to request an update. macOS manages automatic widget updates.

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

The artwork and speech conventions come from the [Android project](https://github.com/thriftydorcas/dailytext-reader). Daily Reader is independently developed and is not affiliated with or endorsed by Jehovah’s Witnesses. The readings remain subject to their owners’ rights and the source site’s terms. Changes to the source page can affect retrieval.
