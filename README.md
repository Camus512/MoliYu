# MoliYu

**English** · [简体中文](README.zh-CN.md)　|　[Download for Apple silicon](https://github.com/Camus512/MoliYu/releases/latest) · [Build from source](#build-from-source)

MoliYu (茉莉雨) is a white dragon who lives in the corner of your Mac desktop. Tap her wing and she’ll flap it. Leave her to her tea and she’ll stay there, steam curling from the cup, until you come back.

![MoliYu in Moon Frost, holding a cat in Starry Night, drinking tea in Crimson Rose and playing the lyre in Amber Dancer](Docs/moliyu.png)

[All nine outfits](Docs/wardrobe-en.png) · [Idle poses](Docs/poses-en.png) · [Four outfits in action](Docs/collection-en.png)

## Get started

1. On an **Apple silicon Mac running macOS 14 or later**, download the app ZIP from [Releases](https://github.com/Camus512/MoliYu/releases/latest).
2. Quit any older copy, unzip the archive and open **MoliYu.app**. Look in the bottom-right corner of your desktop.
3. **Right-click** MoliYu to open her menu. Try **Idle Poses → Cuddle a Cat**, then pick a new dress under **Wardrobe**. The cat stays asleep and the idle timer keeps running.

The download is ad hoc signed and has not been notarized by Apple. If macOS blocks it, you can review the code and [build it locally](#build-from-source).

## Controls

| To do this | Try this |
| --- | --- |
| Get a reaction | Click her horns, hair, wings or tail. All nine outfits support the same eight touch zones and 28 actions. |
| Move her | Drag her anywhere, choose **Perch on Front Window**, or use **Return to Bottom Right**. |
| Reach the window behind her | Hold **⌥ Option** to click through her. Transparent areas always pass clicks through. |
| Pick a pose | Choose one of 15 **Idle Poses** or wait 30 seconds for her to choose. She holds the pose until you interact or select another mode. |
| See every action | Open **Preview Actions** for a single animation or choose **Play All Actions**. |
| Take a break | **Focus & Reminders** offers 15, 25 and 50-minute timers, plus optional water and stretch reminders. |
| Open ChatGPT | Double-click her dress. To chat in a small panel instead, choose **Chat with MoliYu…**. |

### Language and sound

Right-click and select **Language / 语言 → English** or **简体中文**. On first launch, MoliYu uses Simplified Chinese for Chinese and Cantonese system preferences and English otherwise. She remembers your choice. Switching languages keeps her outfit, pose, idle time and volume.

Each language has **168 lines** for touch and idle interactions. Her idle remarks gradually grow more affectionate. You can adjust their frequency or turn them off under **Voice & Dialogue**.

Sound starts at **0% (Muted)**. The optional 156 recordings are **in Mandarin**, with bubbles in your selected language. The 12 extra lines for long idle sessions are text only. **Voice & Dialogue → Voice Volume** controls playback independently of your Mac’s volume.

## Offline use and Codex

Touch responses, outfits, animations, timers and recorded audio work offline without an account or API key. MoliYu stores settings, interaction points and any linked thread ID on your Mac.

| Feature | What it uses |
| --- | --- |
| **Follow Local Codex Tasks** | Enabled by default. Reads task IDs, status, tool types and timing from local Codex history. Message bodies and command text stay out of this query. |
| **Check Every 15 Minutes While Working** | Enabled by default. While Codex is busy, MoliYu can check your remaining quota online through the Codex app server. You can turn off either option in the **Codex** menu. |
| **Chat with MoliYu…** | Requires a signed-in installation of ChatGPT with the bundled Codex CLI in `/Applications/ChatGPT.app`. Sending a message uses your Codex quota. Each request includes your message (up to 800 characters) and up to three previous exchanges. Closing the panel clears its in-memory history. |

Before sending your message, MoliYu requests a tool-free chat and checks that the server confirms a temporary session with isolated tools and no attached environments. The desktop interactions keep working if Codex is unavailable.

## Build from source

Install Apple’s Command Line Tools for Xcode, then run these commands from the repository root. There are no third-party Swift dependencies.

```sh
./Build.command
dist/MoliYu.app/Contents/MacOS/Jasmine --self-test
open dist/MoliYu.app
```

The self-test runs in a graphical macOS session with separate preferences. It checks both languages, menu actions, outfit changes, touch zones, idle timing, playback at zero volume and simulated Codex states. It sends no model requests.

To regenerate the English preview images, run `./Render.command preview --en --still`. Omit `--still` to include silent demo videos. Omit `--en` for Chinese captions.

## Project files

- [Source](Source) contains the Swift, AppKit and Core Animation code.
- [Dialogue](Dialogue) pairs English and Chinese lines by category and index. [Voices](Voices) contains the matching Mandarin recordings created with Sound.
- [Artwork](Artwork) contains the layered character art and prompts. The artwork was created with ImageGen from a supplied character reference. [Media](Media) renders the previews from the same animation code used by the app.
