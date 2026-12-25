# Workflow

How we build Lychee Desktop step by step, with small changes you can review, test and undo.

## Who does what

- **Claude** writes the code, makes branches and pull requests, and puts changes on the test Pi.
- **You** test on the Pi, look at the pull request and decide: merge, change or throw away.

## Branches

```
main       ●───────────────●───────────────●      stable: always works, published as packages
            \             /               /
develop      ●───●───●───●───●───●───●───●        development: runs on the test Pi
                  \     /       \     /
feature/…          ●───●         ●───●            one topic per branch
```

| Branch | Purpose | Rules |
|---|---|---|
| `main` | The stable version. Everything in it works. Every push builds a package for the [package repository](technical-design.md#52-installing); a release on GitHub also builds an image. | Only from `develop`, when a step is finished and tested. |
| `develop` | Where the work comes together. This runs on the test Pi. | Only through pull requests from `feature/…` or `fix/…`. |
| `feature/<topic>` | One new part, for example `feature/top-bar`. | Keep it small: three small ones rather than one big one. |
| `fix/<topic>` | Fixing a bug, for example `fix/clock-time-zone`. | |

## A change, from start to finish

1. Claude makes a branch from `develop`, for example `feature/top-bar`.
2. Claude writes the code, puts it on the test Pi and takes a screenshot.
3. Claude opens a **pull request** to `develop` with an explanation and a screenshot.
4. You look on the Pi and in the pull request.
5. Good? Then it is **merged** (squash) and the branch is deleted. Not good? You say what should change.
6. When a step is finished, `develop` goes to `main`, and GitHub Actions publishes a new package.

## Raspberry Pi and PC

Lychee Desktop is being made ready for PCs and laptops (AMD64) too, in this same project ([technical design §2.1](technical-design.md#21-pcs-and-laptops-planned)). There is no separate branch or repository for it: a fix is made once, for both. Every item is in one of the three lists of the [backlog](backlog.md):

| The change is for | Test it on | Before the merge |
|---|---|---|
| Shared | Pi and PC | Works on both; until step 1 of the PC list is finished, the Pi is enough |
| Raspberry Pi | Pi | Works on the Pi |
| PC | PC | Works on the PC; when it touches shared code, also a quick check on the Pi |

- The pull request says which list the change belongs to and on which computers it was tested.
- Code asks what the computer has (a battery, GPIO pins), never which processor it is.
- `main` must always work on the Pi. An unfinished PC part may be in it, as long as a Pi does not notice.

## Language

The repository is in English: code, comments, file names, commands, documentation, commit messages and pull requests. Lychee Desktop itself follows the language of Raspberry Pi OS (see [Languages](technical-design.md#37-languages)).

## Commits

Short, clear messages in English that start with what changed:

```
Top bar: add clock and date
Themes: make the Kiwi colours lighter
```

## Versions

The numbers are MAJOR.MINOR.PATCH:

- **MAJOR** goes up with a complete new version, and the other two go back to 0. It was 0 during development; 1.0.0 (22 December 2026) is the first full release, and `1.0.0-rc.1` to `1.0.0-rc.4` were the release candidates before it. 2.0.0 (from `2.0.0-rc.1`, December 2026) brings PCs, the apps Backup and Drives, Nemo as Files, the firewall, VPN and twelve languages.
- **MINOR** goes up with every new feature, and PATCH goes back to 0: 0.9.2 → 0.10.0 (after 9 comes 10).
- **PATCH** goes up when there are only fixes or documentation: 0.9.0 → 0.9.1.

Until 0.8.34 every change, new features too, raised only the last number. 0.9.0 is the start of this numbering.

The version in `packaging/VERSION`, plus the time and commit, is the package version, for example `0.6.3~202612171207.cf7435d`: version 0.6.3, built on 17 December 2026 at 12:07 from commit `cf7435d`. A package built from local changes ends in `.modified`. Market shows only `0.6.3` and the full version on hover.

A release candidate is `1.0.0-rc.1` in `packaging/VERSION`, in the tag (`v1.0.0-rc.1`) and in the name of the image. The package is then called `1.0.0~~rc1~<time>.<commit>`: with two tildes apt sees it as newer than 0.17.0 and older than 1.0.0, so 1.0.0 arrives as an update. `packaging/build.sh` does this. Only fixes go in between a candidate and the full release; each new candidate raises the last number. One exception, decided on 25 December 2026: the redesign Horizon ([backlog](backlog.md#the-redesign-horizon)) goes into 2.0.0, in new candidates from rc.9; 2.0.0 comes out when it is finished.

The Pi and the PC have the same version number, also when a change is for one of them. The PC version is called beta, whatever the number, until item PC13 is finished.

Every change that reaches `main` raises the version in `packaging/VERSION`, so the Pis that run Lychee Desktop see it as an update.

## Releases and the image

A release is a version worth handing to others as an image. When `main` has the version you want:

1. Claude makes the release on GitHub, with a tag after the version: `gh release create v0.8.0 --target main --title "Lychee Desktop 0.8.0" --notes "…"` (with `--prerelease` for a beta or a release candidate).
2. GitHub Actions (workflow **Image**) builds the package and the image on an Arm machine of GitHub, in about half an hour.
3. The image (`lychee-desktop-<version>-<date>-arm64.img.zst`), its checksum (`.sha256`) and its description for Imager (`.imager.json`) appear under the release as downloads. Raspberry Pi Imager writes it with "Use custom".
4. For a full release, the workflow then writes the list for Raspberry Pi Imager to GitHub Pages (`imager.json`, workflow **Imager list**; [technical design §5.4](technical-design.md#54-image)). Release candidates never go into it. Check it with `python3 tools/imager-list.py check imager.json` (add `--download` to unpack the image too); to try the list with a candidate, `imager-list.py build --candidates` and open the file in Imager.

The notes of a release say for each change whether it is for the Pi, the PC or both. The installer for PCs comes under the same release: workflow **Installer for PCs** builds the ISO (`lychee-setup.iso`), installs it in virtual machines and publishes it only when that works. It also runs for a pull request that changes the installer (`installer/`, `tools/build-iso.sh`, `tools/iso-test.py`). A change elsewhere can break it too, so look at that run before you announce a release.

A test image without a release: Actions → Image → Run workflow. It is then a download of that run for a week.
