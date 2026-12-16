# Daily Reader for macOS

Daily Reader reads the English daily scripture and commentary from [Watchtower Online Library](https://wol.jw.org/en/wol/h/r1/lp-e). The native SwiftUI app uses installed macOS voices through AVSpeechSynthesizer. It has no Kokoro model, speech service, or third-party library dependency.

## Using the app

- Open **Daily Reader** and choose **Read aloud now**. Use Space to play, pause or resume and Command-period to stop. The menu bar book also has playback controls.
- Choose an installed English voice, set the speed from 0.75× to 1.40× and select **Preview voice**. Playback speaks the date, scripture, reference and commentary. It expands Bible references and skips parenthetical citations and trailing publication codes. The display retains these references.
- Use the toolbar to change text size or refresh the reading. Command-R refreshes. The last complete reading stays available offline. A previous day is clearly marked and never played as today's automatic reading.
- For the desktop widget, Control-click the desktop, choose **Edit Widgets**, search for **Daily Reader** or **Daily Text** and select a size. The refresh arrow requests an update. macOS controls widget update timing.

## Background playback

Set the local time with the pencil, then turn on **Daily schedule**. A fresh installation starts with the schedule off and a 7 AM preset. The app can be quit completely. At the scheduled time, macOS opens it in the background. The menu bar controls remain available after the main window closes.

The account must be logged in and background launches must be allowed. If the Mac sleeps through the scheduled time, macOS can deliver the alarm on wake that day. The app does not power on a Mac or wake it from sleep. New readings require internet access. If the app is moved, open it in the new location to update the scheduled path.

Turning the switch off removes the per-user launch agent at `~/Library/LaunchAgents/com.keisha.dailyreader.mac.schedule.plist`. Turn it off before uninstalling. The main app is unsandboxed to manage this one user-level job. No administrator privileges are needed.

## Siri

Say **“Hey Siri, read me the daily text.”** Siri uses the name of a [shortcut in your library](https://support.apple.com/guide/shortcuts-mac/apd07c25bb38/mac). The voice trigger requires Siri listening to be enabled. To set it up on another Mac, open the app once, then create a shortcut named **Read me the daily text**. Give it one **Open URLs** action with `dailytextreader://read-today`. Run the shortcut to confirm playback. It only requests the current reading, with no text passed in the URL.

## Build and test

The checked-in Xcode project targets macOS 14 or later. Open `DailyReader.xcodeproj` and select the **DailyReader** scheme, or run `./Scripts/build.sh` with Xcode installed. The script runs the offline tests and produces `build/Daily Reader.zip`. The build is locally signed for development. Public distribution requires appropriate signing and notarization. If changing the target or file layout, regenerate the Xcode project with `xcodegen generate` using `project.yml`.

The app saves the latest complete text in `~/Library/Application Support/DailyReader/reading.json` and preferences in the app's defaults. The sandboxed WidgetKit extension maintains a separate copy. No reading text is sent to a speech server.

The artwork and speech conventions come from the supplied [Android project](https://github.com/thriftydorcas/dailytext-reader). Daily Reader is independently developed and is not affiliated with or endorsed by Jehovah’s Witnesses. Readings remain subject to their owners’ rights and the source site's terms. Site layout changes can affect retrieval.
