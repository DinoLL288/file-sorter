# File Sorter

One small script that keeps your macOS Desktop tidy by automatically filing screenshots and screen recordings into date-organized folders.

## What happens when you download it

You get one file:

| File | What it is |
| ---- | ---------- |
| `sort_desktop_by_date.sh` | The script that sorts screenshots and screen recordings, and installs its own Folder Action |

The one-command install below downloads it, makes it executable, and runs it once. That first run attaches a **Finder Folder Action** to your Desktop, so the moment a new screenshot or video lands there, macOS runs the sorter automatically. You never need to run it again by hand.

## How to use it

> **Fastest way (one command):** open Terminal and paste the line below. It downloads the script into `~/.local/bin/`, makes it executable, installs the automation, and does an initial sort.
>
> ```sh
> mkdir -p ~/.local/bin && curl -L -o ~/.local/bin/sort_desktop_by_date.sh https://raw.githubusercontent.com/DinoLL288/file-sorter/main/sort_desktop_by_date.sh && chmod +x ~/.local/bin/sort_desktop_by_date.sh && ~/.local/bin/sort_desktop_by_date.sh --install
> ```
>
> The first run may ask you to allow Terminal (or your terminal app) to control **System Events**. Click **OK** — that's just macOS letting the installer attach the Folder Action.
>
> Logs go to `~/Library/Logs/sort-desktop-by-date.log`.

### 1. Download (manual alternative)

*(Skip this step if you used the one-command install above.)*

On the repo page, click `sort_desktop_by_date.sh`, then download the raw file. Move it into `~/.local/bin/`:

```sh
mkdir -p ~/.local/bin
mv ~/Downloads/sort_desktop_by_date.sh ~/.local/bin/
chmod +x ~/.local/bin/sort_desktop_by_date.sh
```

(`~/.local/bin/` is the standard place macOS looks for per-user command-line tools. It's a hidden folder — use Terminal (`ls ~/.local/bin/`) or press **Cmd + Shift + .** in your home folder to reveal hidden files.)

Then install the automation:

```sh
~/.local/bin/sort_desktop_by_date.sh --install
```

### 2. Automation

The script creates and attaches a compiled AppleScript Folder Action for you:

- `~/Library/Scripts/Folder Action Scripts/sort-desktop-by-date.scpt`
- Attached to `~/Desktop` and triggered whenever something is added to it
- Persists across logins/reboots (Finder manages it)
- Uses a LaunchAgent-free approach, so it does **not** need Full Disk Access for a background daemon

Useful commands:

```sh
~/.local/bin/sort_desktop_by_date.sh --install     # reinstall / refresh the Folder Action, then sort
~/.local/bin/sort_desktop_by_date.sh --uninstall   # detach and remove the Folder Action
~/.local/bin/sort_desktop_by_date.sh --no-install  # just sort once, leave automation alone
```

### 3. What it does from then on

- Any file on your Desktop named `Screenshot ...` or `Screen Shot ...` (png, jpg, heic, tiff, gif, pdf, mov) gets moved into `~/Desktop/Screenshots/YYYY/YYYY-MM-DD/`.
- Any `.mp4` / `.mov` on your Desktop gets moved into `~/Desktop/MP4s/YYYY/YYYY-MM-DD/`.
- The date folder is based on when the file was taken (creation date), and name clashes get a suffix (`file 1.png`).
- Screenshots already sitting in a date-named folder directly under `Screenshots/` are merged into the right `YYYY/YYYY-MM-DD/` folder.

## Upgrading from the two-script version

This used to be two scripts (`sort_screenshots_by_date.sh` and `sort_desktop_mp4s_by_date.sh`); they are now merged into the one script above, so the old files and their LaunchAgents are no longer needed. If you already had them set up, remove them first, then run the installer above:

```sh
launchctl unload ~/Library/LaunchAgents/com.lukeligman.sort-screenshots-by-date.plist 2>/dev/null || true
launchctl unload ~/Library/LaunchAgents/com.lukeligman.sort-desktop-mp4s-by-date.plist 2>/dev/null || true
rm -f ~/Library/LaunchAgents/com.lukeligman.sort-screenshots-by-date.plist ~/Library/LaunchAgents/com.lukeligman.sort-desktop-mp4s-by-date.plist
rm -f ~/.local/bin/sort_screenshots_by_date.sh ~/.local/bin/sort_desktop_mp4s_by_date.sh
```

If you previously used the LaunchAgent version of this repo, `--install` automatically removes `com.lukeligman.sort-desktop-by-date.plist` and replaces it with the Folder Action.

## Reverting

To uninstall completely:

```sh
~/.local/bin/sort_desktop_by_date.sh --uninstall
rm ~/.local/bin/sort_desktop_by_date.sh
```

Your files are never deleted — folders are created on your Desktop and your screenshots/recordings stay there, just organized.

## For the curious: how the script works

- One script, `sort_desktop_by_date.sh`, sorts both screenshots and recordings and installs its own Folder Action.
- It uses Spotlight creation-date metadata (`mdls`) and falls back to `stat`. Duplicate names get a numeric suffix.
- The Folder Action calls the script with `--no-install`, so it doesn't reinstall itself on every screenshot.
