# Contributing

Thank you for helping. This project is small on purpose, so contributions that keep it simple are the best ones.

## Good contributions

- **Setup notes** for a tool or agent you use (in `docs/connecting-agents.md`, or a new file in `docs/`).
- **Patterns** that worked for you (in `docs/patterns.md`).
- **Scripts** for other platforms, such as PowerShell.
- **Improvements** to `scripts/check-archive.sh`.
- **Fixes** for typos, unclear text, and broken links.
- **Examples** that are fictional and small.

## Changes to the protocol

`templates/PROTOCOL.md` is the heart of the project. Every change affects every archive that follows it. So:

1. Open an issue with the **Protocol proposal** template first.
2. Say what problem the change solves, and what it costs (more rules means more to follow).
3. Wait for discussion before you open a pull request.

If the protocol changes, we bump the version line at the top of the file. We keep `examples/text-drops/PROTOCOL.md` identical to `templates/PROTOCOL.md`. The CI check fails if they differ.

## Privacy: very important

This is a public repository.

- **Never** include real notes, real names, email addresses, phone numbers, or account details in a pull request, issue, or example.
- Examples use fictional people, places, and businesses.
- Run `scripts/check-archive.sh examples/text-drops` before you push.

## Style

- Plain words. Short sentences. One idea per sentence.
- Explain a big word the first time you use it.
- Keep file names, paths, and commands exact.
- Scripts are plain bash that runs on macOS and Linux. Avoid features that need a newer bash than macOS ships.

## How to send a pull request

1. Fork the repository.
2. Make a branch.
3. Make your change. Keep it focused.
4. Run `scripts/check-archive.sh examples/text-drops`.
5. Open a pull request. Say what changed and why.

## Code of conduct

Be kind and be useful. We follow the [Contributor Covenant](https://www.contributor-covenant.org/version/2/1/code_of_conduct/), version 2.1.

## License

By contributing, you agree that your contribution is licensed under the [MIT License](LICENSE).
