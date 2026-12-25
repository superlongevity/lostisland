<p align="center">
  <img src="icon.png" width="160" alt="Lost Island icon">
</p>

<h1 align="center">Lost Island</h1>

<p align="center">
  <b>The island your Mac never got.</b><br>
  Battery, timer, calculator, screenshots and files. They drop from the top when you need them, then disappear.
</p>

<p align="center">
  <b>English</b> · <a href="README.it.md">Italiano</a>
</p>

<p align="center">
  <a href="#installation">Installation</a> ·
  <a href="#everything-it-does">Features</a> ·
  <a href="#formats">Formats</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#development">Development</a>
</p>

<p align="center">
  <img src="demo.webp" width="840" alt="Lost Island in action">
</p>

| Always within reach | Made for yesterday's Macs | Everything stays on your Mac |
|---|---|---|
| Move the pointer to the top and the island drops down. Move away and it's gone. | Works from macOS Mojave onward, on Intel and Apple silicon. The app takes up less than 2 MB. | No account, no ads, no data sent. |

## One move, and it's there

Older Macs still have a lot to give. Lost Island adds a new space to them, in the one part of the screen you weren't using: the top edge.

Rest the pointer there, or press **⌘ ↓**. You get what you need without opening another window or leaving what you were doing.

## Installation

1. Download [`Lost-Island.dmg`](https://github.com/superlongevity/lostisland/releases/latest/download/Lost-Island.dmg) and open it.
2. Hold **Control**, click **Lost Island** and choose **Open**. If you only see **Move to Trash** and **Cancel**, click **Cancel** and repeat: the second time, **Open** appears.
3. Click **Install**. The app copies itself to Applications and opens.

You only need to do this once, because the app isn't notarized by Apple. On macOS 15 Sequoia and later, open the app, close the warning, go to **System Settings > Privacy & Security** and choose **Open Anyway**.

You'll find its icon at the top right, in the menu bar.

**Requirements:** macOS 10.14 Mojave or later on Intel Macs, macOS 11 Big Sur or later on Apple silicon. Development and testing take place on Big Sur 11.7.

During installation, the app tries to sign itself with a key created on your Mac, which never leaves the computer. If that fails, it uses a simple signature.

## Everything it does

### Island

- Always drops in the center, below the menu bar, so it never covers your apps' menus.
- Opens from the whole top edge or, if you prefer, only from the center.
- **⌘ ↓** opens and closes it. You can choose another shortcut.
- Respects the **Reduce Motion** setting in macOS.
- Speaks English or Italian, depending on your Mac's language.

### Battery

- Percentage at a glance. Click it to see the time remaining.
- A bolt on the icon when the charger is connected.
- A note when you plug in or unplug the charger.
- A reminder at 20, 10 and 5%.
- A warning if macOS says the battery needs service.

### Timer

<img src="media/timer.webp" width="840" alt="The sun sets while the timer runs">

- One button opens the presets: **1, 5 or 10 minutes**.
- **Choose** sets any time you like, up to 999 minutes. It remembers the last one.
- Pause, add a minute, stop.
- The countdown keeps running next to the icon in the menu bar.
- While it runs, the sun goes down over the sea. The lower it is, the less time is left.
- When time is up, the stars come out and the island tells you.

### Calculator

<img src="media/calculator.webp" width="840" alt="The calculator">

- Works with the mouse or the keyboard.
- Shows the result as you type and follows the order of operations.
- Percentages work the way you expect: 200 + 10% is 220.
- **Copy** puts the result on the clipboard.
- Stays open while you work in other apps.

### File shelf

<img src="media/keep.webp" width="840" alt="Files floating in bubbles">

- Drag files to the top and drop them on **Keep**. They float in bubbles under the sea, and photos show a preview.
- Pick them up whenever you want, one at a time or all together.
- Files aren't duplicated: they stay where they are until you move them.
- Up to 20 files, or 14 on Macs without a battery.

### Convert

<img src="media/convert.webp" width="840" alt="Converting a picture to PDF">

- Drop a file on **Convert** and choose the format. The island only offers the ones that fit.
- Works with screenshots too, and with several files of the same type.
- The original isn't touched. The new file appears next to it and on the island, ready to drag.

### Crop

<img src="media/crop.webp" width="840" alt="Cropping a picture">

- Drop a photo on **Crop**, or double-click an image that's already on the shelf.
- Crop freely or to **1:1, 3:4, 4:5 and 9:16**. **⇄** turns them to landscape: 4:3, 5:4 and 16:9.
- Move the area, resize it from the corners and read the exact size in pixels.
- The cropped photo is a new file. The original stays as it was.

### Screenshots

- Choose the **whole screen**, an **area** you drag, or a single **window**. The island hides before the shot.
- **5 s** waits five seconds, so you can open a menu and capture it.
- The image stays on the island, ready to drag, crop or convert.
- With several displays, it creates one image for each.
- Screenshots go to **Pictures > Lost Island**, or to a folder you choose.

### Compress

<img src="media/compress.webp" width="840" alt="Compressing a picture">

- Images become lighter JPGs, videos become 720p MP4s, everything else becomes a ZIP.
- If an image or video is already small, the island tells you and creates nothing.

### Drives

- Connect a USB stick or an external drive and the island shows its name, free space and total space.
- **Eject** disconnects it safely, without hunting for its icon on the Desktop.
- While it's connected, you'll find it whenever you open the island.
- If a file is still in use, the island tells you and doesn't force anything.

### Design

<img src="media/design.webp" width="840" alt="Colors, palette, type scale and text">

A set of tools for people who design. It's off at first: in **Preferences > Island**, drag **Design** onto the island.

- **Color:** copy a color as HEX, RGB or CMYK and the island shows it in all three. Click one to copy it. The dropper picks any color on the screen.
- **CMYK uses the FOGRA39 coated profile**, relative colorimetric with black point compensation.
- **Palette:** drop a photo on **Palette** and get its 5 main colors.
- **Scale:** type a base size, choose a ratio and see H1, H2 and H3.
- **Text:** Lorem ipsum, as many words or paragraphs as you need.

### QR code

<img src="media/qrcode.webp" width="840" alt="A QR code on the island">

- Copy a link, some text, a photo or a file and click the **QR** button: a code appears, ready to scan with your iPhone.
- Or drag them to the top edge. With Firefox, you can drag the tab itself.
- **Photos and files** go from your Mac to your iPhone over the same Wi-Fi, without the internet. A folder becomes a ZIP.
- On the iPhone, **Save to Photos** shows you the picture and how to add it to Photos.
- The code only works while it's open: close the island and the file can no longer be reached.
- Dragging your Wi-Fi password? **Join Wi-Fi** creates a code that connects the iPhone to the network you're using.
- The text is never written next to the code, which is created on your Mac.

### Bottle

<img src="media/bottle.webp" width="840" alt="Throwing a bottle into the sea">

- Write a message, press Return and throw it out to sea.
- It's back the next day, from 9 or at the time you prefer. Thrown at night, before 6, it's back that same morning. If your Mac is off, it waits for you.
- When it surfaces, mark it as **Done**, throw it back or copy it.
- Want it sooner? Click the bottle and choose **Fish out**.
- The message stays on your Mac as plain text: don't use it for passwords.

### Copy, cut and paste

- A small capsule confirms what you copied, cut or pasted.
- For files, it shows the name. Text stays hidden unless you choose to see it.
- It lets you know if there was nothing to cut.
- It confirms when you press **⌘ ⌫** in Finder to move a file to the Trash.
- You can turn it off in Preferences.

### Frozen apps

- If an app stops responding for about ten seconds, the island drops down and shows it to you.
- **Close** ends it right away: anything you haven't saved in that app is lost. **Wait** gives it another minute.
- If the app recovers by itself, the note goes away.
- You can turn it off in Preferences.

### Progress

- A bar shows how far along the copy is when you paste more than 20 MB of files in Finder.
- The same bar follows conversions and compressions, which you can cancel.

### Preferences and updates

- **General:** open at login (on from the start), capsules, frozen-app alerts, update checks, shortcut, screenshot folder and bottle time.
- **Island:** how quickly it opens and from where. Drag the icons in the preview to reorder or remove them.
- **Permissions:** all in one place, with the status of each.
- **Check for Updates…** looks for the new version on GitHub and installs it. It can also check every day.
- **What's New** shows what was added, fixed or changed.

## Shortcuts

| Shortcut | Action |
|---|---|
| Pointer on the top edge | Opens the island |
| **⌘ ↓** | Opens or closes the island |
| **⌘ P** with the island open | Opens Preferences |
| Drag a file to the top | Shows Keep, Convert, Crop, Compress and QR code |
| Double-click an image on the shelf | Opens the crop view |
| Drag a link or text to the top edge | Creates a QR code |
| **⌘ C** in the calculator | Copies the result |
| **Esc** in the calculator or crop view | Closes it |
| **Return** in the crop view | Saves the cropped photo |

## Formats

| Type | From | Converts to | Compresses to |
|---|---|---|---|
| Images | JPG, PNG, HEIC, TIFF, GIF, BMP, WebP, PSD | JPG, PNG, PDF | JPG |
| Video | MOV, MP4, M4V | MP4, M4A | 720p MP4 |
| Audio | MP3, M4A, WAV, AIFF, CAF, AAC, FLAC | M4A, WAV | ZIP |
| Documents | DOC, DOCX, RTF, ODT, TXT, HTML | DOCX, RTF, TXT | ZIP |
| Other files and folders | Any | – | ZIP |

When converting to JPG, transparent areas turn white. Lost Island uses the tools already in macOS: there's nothing else to install.

## Privacy

Lost Island only goes online to look for updates on GitHub and download them. You can turn off the daily check in Preferences. It doesn't collect data and doesn't record what you type.

When you send a file with a QR code, your Mac makes it available on the local network, at a random address contained in the code. The transfer isn't encrypted: for confidential documents, use a network you trust, not public Wi-Fi.

All permissions are in **Preferences**: **Turn On All** walks you through them. If macOS quits the app, Lost Island reopens by itself.

| Permission | What it's for | Required? |
|---|---|---|
| **Accessibility** | Recognizing ⌘X, ⌘C, ⌘V and ⌘⌫, nothing else | No. Without it, you still get the copy confirmation. |
| **Screen Recording** | Taking screenshots | Only for this feature |
| **Files and Folders** | Saving converted files | Only for these features |

The text you copy isn't shown. If you turn on **Also show the copied text**, a password that your password manager doesn't mark as private may appear for a moment.

Lost Island prevents other programs from loading code inside it. When local signing succeeds, permissions only apply to the copy signed on your Mac.

## Uninstalling

Choose **Uninstall…** from the Lost Island menu. The app goes to the Trash, leaves the Dock and gives up its permissions. Preferences, the signing key and support files in the Library are deleted.

Your images in **Pictures > Lost Island** and the files on the shelf stay where they are.

## Development

Lost Island is a native Objective-C app with no external libraries. It builds on Linux with LLVM 18, without Xcode. Creating the icon and the DMG also requires Python 3 with Pillow. The CMYK table comes from the FOGRA39L Coated profile, which is free of known copyright restrictions: `fogra.py` rebuilds it.

```bash
export LLD=/usr/lib/llvm-18/bin/ld64.lld
export LIPO=/usr/lib/llvm-18/bin/llvm-lipo
bash build.sh
python3 package.py
```

The result is `Lost-Island.dmg`, for both Intel and Apple silicon.

## License

[MIT](LICENSE). You can use, modify and redistribute the code, as long as you keep the copyright notice.

---

© 2026 Superlongevity
