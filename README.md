# Jorgemrht Skills

![Version 1.1.0](https://img.shields.io/badge/version-1.1.0-blue)
![Xcode 27+](https://img.shields.io/badge/Xcode-27%2B-blue)
![Swift 6.4+](https://img.shields.io/badge/Swift-6.4%2B-orange)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

Agent skills by [Jorgemrht](https://github.com/jorgemrht) for Claude Code, Codex, Cursor, Gemini CLI and any other
tool that reads the [Agent Skills open format](https://agentskills.io/home). Install them all with one command, one
family as a plugin, or a single skill.

## Install everything

```bash
npx skills add jorgemrht/jorgemrht-skills -g
```

The installer lists every skill in this repository and asks which ones and which agents to install for. Add `-y`
to take them all without asking, or leave out `-g` to install them only in the current project. To update, run
`npx skills update`.

## Apple Development

![Apple Development](documentation/apple-development/images/apple-development.jpg)

Six skills for building and shipping apps on Apple platforms 27 with Xcode 27 and Swift 6.4. They complement Apple's own agent
skills (`swiftui-specialist`, `swiftui-whats-new-27`, `modernize-tests` and others), load by themselves when a task
matches them, and follow Apple wherever Apple's documentation or SDK says otherwise.

**Export Apple's skills first.** These skills are a complement, not a replacement: they leave to Apple's skills what
those already teach (SwiftUI data flow, what is new in the 27 SDKs, moving tests from XCTest, profiling) and add the
rest. Apple ships its skills inside Xcode 27; export them to the folder your agent reads skills from, for example
Claude Code's:

```bash
xcrun agent skills export --output-dir ~/.claude/skills
```

After each Xcode update, run it again with `--replace-existing` to get Apple's latest versions. Without Apple's
skills, these six still load, but the topics they hand over to Apple's skills go uncovered.

| Skill | What it covers | Docs |
|---|---|---|
| **Interface SwiftUI** | SwiftUI 27 views, Liquid Glass, toolbars, sheets, shapes, layout, platforms, foldables, localization | [interface-swiftui](documentation/apple-development/interface-swiftui.md) |
| **Concurrency Swift** | Swift 6.4 concurrency: settings, isolation, `Sendable`, actors, `Mutex`, tasks, cancellation, diagnostics | [concurrency-swift](documentation/apple-development/concurrency-swift.md) |
| **Testing Swift** | Swift Testing design: expected values, parameterized cases, traits, isolation, async and UI tests | [testing-swift](documentation/apple-development/testing-swift.md) |
| **Accessibility SwiftUI** | VoiceOver, Voice Control, Switch Control, keyboard, hit regions, Dynamic Type, audits, accessibility tests | [accessibility-swiftui](documentation/apple-development/accessibility-swiftui.md) |
| **Performance Swift** | Swift code that is slow or allocates too much: copies, lookups, ownership, `UniqueArray`, `Span`, binary data | [performance-swift](documentation/apple-development/performance-swift.md) |
| **Review App Store** | What App Review would reject: guidelines, upload checks, privacy, purchases, review notes, replies to rejections | [review-appstore](documentation/apple-development/review-appstore.md) |

How they work together, what they share and which Apple skills they complement:
[Apple Development docs](documentation/apple-development/README.md).

**Just one skill:**

```bash
npx skills add jorgemrht/jorgemrht-skills --skill interface-swiftui
```

**What you need:** Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs, for apps whose deployment target
is 27 on iOS, iPadOS, macOS, watchOS, tvOS, visionOS or Mac Catalyst, and Apple's agent skills exported from Xcode
(above).

## Install as a plugin

A plugin installs a whole family and updates itself; `npx skills` copies the skills you choose and updates them
when you run `npx skills update`. Pick one way per agent: both give you every skill twice.

<details>
<summary><strong>Claude Code</strong></summary>

```text
/plugin marketplace add jorgemrht/jorgemrht-skills
/plugin install apple-development@jorgemrht-skills
```

To offer the plugin to everyone working in a repository, add this to the repository's `.claude/settings.json`;
Claude Code prompts each team member to install it when they open the project:

```json
{
  "enabledPlugins": {
    "apple-development@jorgemrht-skills": true
  },
  "extraKnownMarketplaces": {
    "jorgemrht-skills": {
      "source": {
        "source": "github",
        "repo": "jorgemrht/jorgemrht-skills"
      }
    }
  }
}
```

</details>

<details>
<summary><strong>Codex</strong></summary>

```bash
codex plugin marketplace add jorgemrht/jorgemrht-skills
codex plugin add apple-development@jorgemrht-skills
```

Or install Apple Development from `/plugins` in Codex.

</details>

<details>
<summary><strong>Cursor</strong></summary>

```bash
git clone https://github.com/jorgemrht/jorgemrht-skills.git
ln -s "$PWD/jorgemrht-skills/plugins/apple-development" ~/.cursor/plugins/local/apple-development
```

Then reload the window. Run `git pull` in the clone to update.

</details>

<details>
<summary><strong>Gemini CLI</strong></summary>

```bash
gemini skills install https://github.com/jorgemrht/jorgemrht-skills.git --path plugins/apple-development/skills
```

Run it again to update.

</details>

**How to verify:** ask your agent to add a settings screen with a toolbar that minimizes on scroll. It should read
the target's settings first, use `toolbarMinimizationBehavior(_:for:)` (the name in the SDK) only where the platform
has it, and compile the view before answering.

## Also by the author

**[macOS Sparkle Updates](https://github.com/jorgemrht/macos-sparkle-updates)** adds secure Sparkle 2 updates to Mac
apps distributed outside the Mac App Store: integration, Developer ID signing, notarization, EdDSA-signed appcasts,
publishing and a real update test. It lives in its own repository, and this marketplace lists it too:

```text
/plugin install macos-sparkle-updates@jorgemrht-skills
```

**[DSUIKit](https://github.com/jorgemrht/DSUIKit)** is a Swift package, not a skill: a SwiftUI design system for every
Apple platform, built on Apple's own styles and modifiers. It brings buttons, Liquid Glass buttons, text fields, forms,
cards, banners, skeletons and more, a color theme that starts from Apple's values, and tokens for spacing, size, corner
radius and opacity. It needs Xcode 27.1 or later and version 27 or later of each platform. In Xcode, choose *File > Add
Package Dependencies* and enter its URL, or add it to `Package.swift`:

```swift
.package(url: "https://github.com/jorgemrht/DSUIKit", from: "3.0.0")
```

## Repository structure

Each family of skills is a plugin of its own in `plugins/`, with the same layout, so new families and new skills
slot in without moving anything:

```
plugins/
└── apple-development/
    ├── .claude-plugin/, .codex-plugin/, .cursor-plugin/   # the plugin's manifests
    ├── assets/                                          # plugin icon
    ├── skills/
    │   ├── interface-swiftui/                           # SKILL.md, references/, evals/, agents/, assets/
    │   ├── concurrency-swift/
    │   ├── testing-swift/
    │   ├── accessibility-swiftui/
    │   ├── performance-swift/
    │   └── review-appstore/
    └── CHANGELOG.md
documentation/
└── apple-development/                                   # one page per skill, with its banner
.claude-plugin/marketplace.json                          # Claude Code marketplace: every plugin
.agents/plugins/marketplace.json                         # Codex marketplace: every plugin
```

## Contributing

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first. In short:

- Keep Markdown concise. Every line of `SKILL.md` costs tokens each time the skill loads.
- Do not repeat what Apple's skills or the models already know.
- All work is licensed under the MIT License.
- Follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## About the Author

Created by [Jorgemrht](https://github.com/jorgemrht).

## License

These skills are open source and available under the MIT License. See [LICENSE](LICENSE) for details.
