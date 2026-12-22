# Contributing to Jorgemrht Skills

Contributions are welcome: corrections, updates when Apple changes an API or its guidance, and clearer instructions.
Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Reporting a problem

Open an issue with the agent you used (and its version), the skill, what you asked, what the skill told the agent to
do, and what the current official documentation or SDK says instead. Link Apple's page, or quote the line of the SDK
interface.

## Proposing a change

Open an issue before restructuring a skill, adding a reference file or proposing a new skill, so the idea can be
agreed before the work is done. Small fixes can go straight to a pull request.

1. Fork the repository and create a branch from `main`.
2. Edit the files in the skill's folder, `plugins/<plugin>/skills/<skill>/`.
3. Validate the skill with [`skills-ref`](https://github.com/agentskills/agentskills/tree/main/skills-ref):
   `skills-ref validate plugins/<plugin>/skills/<skill>`.
4. Compile every Swift example you add or change with the Xcode 27 app template's settings (Swift 6, default
   isolation `MainActor`, Approachable Concurrency) for each platform it claims; each skill's "Before you finish" gives
   the command.
5. Try the change in at least one agent, for example by installing your branch into a scratch project with
   `npx skills add <path-to-your-clone> --skill <skill>`.
6. Run the skill's evals from the skill's own folder (`plugins/<plugin>/skills/<skill>`, not from `evals/`, which leaves
   the skill out): `claude plugin eval . --allow-tools Write,Edit,Bash --scaffold --output-dir <folder outside the repo>`.
   Each case runs with and without the skill. They run the model for real, on your own account. If
   the change fixes a mistake the agent made, add a case that would have caught it. In graders, use
   `focus: last_message` or the file the prompt names: with `focus: trace` the judge sees only the start and end of a
   long session. The sandbox blocks macro plugins (`@State`, `#Preview`), so no grader can require a clean SwiftUI build:
   check that the compiler ran with a `tool_used` grader, and compile the delivered code yourself.
7. Update the skill's page in `documentation/<plugin>/` when what the skill does or when it loads changes.
8. Open a pull request that says what changed, why, and which official page or SDK line supports it.

## What a change has to respect

- The [Agent Skills specification](https://agentskills.io/specification): `name` matches the folder, `description`
  stays under 1,024 characters and says what the skill does and when to use it, and `SKILL.md` stays well under 500
  lines.
- Keep Markdown concise. Every line of `SKILL.md` costs tokens each time the skill loads, so put detail in
  `references/` and link it from `SKILL.md`, one level deep.
- Complement Apple's skills; do not repeat them. Add only what an agent would get wrong or miss without the skill, and
  point to Apple's skill where it already covers a topic.
- Apple wins: every API comes from the SDK interface or Apple's documentation, and where a skill and Apple disagree,
  Apple's documentation is followed unless the SDK or a test shows it is wrong.
- Never state a behaviour you deduced. Run it on each device, pose and platform the sentence names, even when Apple
  documents it; if the result differs, write what you measured, with the version ("on iOS 27.3"), and what Apple says.
  Attribute what cannot be tested, such as an App Store rule, to the page that says it.
- The Apple Development baseline is Xcode 27, Swift 6.4 and the version 27 SDKs on every platform: no `#available`
  checks or fallbacks for older systems.
- Use one term per concept across all files, and write in English.
- When a change is released, update the plugin's `CHANGELOG.md`, the `metadata.version` in each changed `SKILL.md`,
  and the `version` in the plugin's `.claude-plugin/plugin.json`, `.codex-plugin/plugin.json` and
  `.cursor-plugin/plugin.json`. Check the plugin with `claude plugin validate plugins/<plugin>` and the marketplace
  with `claude plugin validate .`.

## Adding a skill or a plugin

- A new skill joins the plugin of its family: add its folder under `plugins/<plugin>/skills/`, list it in the
  plugin's `.claude-plugin/plugin.json` and `.cursor-plugin/plugin.json`, and give it a page in `documentation/<plugin>/`.
- A new family is a new plugin: a folder under `plugins/` with the same layout as `plugins/apple-development`, an
  entry in `.claude-plugin/marketplace.json` and `.agents/plugins/marketplace.json`, its pages in `documentation/`, and a
  section in the README.

## License

By contributing, you agree that your contribution is licensed under the [MIT License](LICENSE), as the rest of the
project.
