# Contributing to skeletonkey

Thanks for your interest. skeletonkey is a small tool for recovering **your own**
forgotten credential passwords. Contributions that make it clearer, safer, or
able to handle more formats are welcome.

## Ground rules

- **Scope and ethics.** skeletonkey is for credentials you own or are explicitly
  authorized to recover. Please don't propose features whose main purpose is
  attacking systems or data you don't control.
- **Never commit secrets.** No hashes, pot files, wordlists, keys, or real
  credential files (`.p12`, etc.). The `.gitignore` guards the common cases —
  keep your working files in an ignored `work/` directory.
- **Keep the CLI consistent.** A new subcommand is a `cmd_*` function, takes its
  paths relative to `--work`, and never prints a recovered secret except from
  `show`.

## Making a change

`main` is protected, so changes land through pull requests:

1. Fork the repo and branch: `git checkout -b my-change`.
2. Make the change. Keep the CLI POSIX-friendly bash and run `bash -n skeletonkey`
   (no syntax errors). If you touched the `Dockerfile`, `./skeletonkey build`
   should still succeed.
3. For a cracking or behaviour change, sanity-check it with
   `./skeletonkey selftest <format>` on your device.
4. Open a pull request against `main` describing what changed and why. CI builds
   the image on every PR, and a maintainer review is required before merge.

## Commit messages

A short imperative subject, a blank line, then the why. Keep one logical change
per pull request where you can.

## Reporting issues

Open an issue with what you ran, what you expected, and what happened. Never paste
a real hash, password, or credential file into an issue.
