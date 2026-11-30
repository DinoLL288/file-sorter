# File Sorter

One small script that keeps your macOS Desktop tidy by automatically filing screenshots and screen recordings into date-organized folders.

## What happens when you download it

You get one file:

| File | What it is |
| ---- | ---------- |
| `sort_desktop_by_date.sh` | The script that sorts screenshots and screen recordings |

It does **not** change anything by itself. Nothing is installed, nothing runs, and your Desktop is untouched until you follow the setup steps below.

## How to use it

> **Fastest way (one command):** open Terminal and paste the line below. It downloads the script straight into `~/.local/bin/` and makes it executable. Then skip to step 2.
>
> ```sh
> mkdir -p ~/.local/bin && curl -L -o ~/.local/bin/sort_desktop_by_date.sh https://raw.githubusercontent.com/DinoLL288/file-sorter/main/sort_desktop_by_date.sh && chmod +x ~/.local/bin/sort_desktop_by_date.sh
> ```

### 1. Download

*(Skip this step if you used the one-command install above.)*

On the repo page, click `sort_desktop_by_date.sh`, then download the raw file. Move it into `~/.local/bin/`:

```sh
mkdir -p ~/.local/bin
mv ~/Downloads/sort_desktop_by_date.sh ~/.local/bin/
chmod +x ~/.local/bin/sort_desktop_by_date.sh
```

(`~/.local/bin/` is the standard place macOS looks for per-user command-line tools. It's a hidden folder — use Terminal (`ls ~/.local/bin/`) or press **Cmd + Shift + .** in your home folder to reveal hidden files.)

### 2. Create the LaunchAgent

This tells macOS to run the script every 10 seconds (or whenever something changes on your Desktop).

```sh
cat > ~/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.lukeligman.sort-desktop-by-date</string>
  <key>ProgramArguments</key>
  <array>
    <string>PLACEHOLDER_HOME/.local/bin/sort_desktop_by_date.sh</string>
  </array>
  <key>WatchPaths</key>
  <array>
    <string>PLACEHOLDER_HOME/Desktop</string>
    <string>PLACEHOLDER_HOME/Desktop/Screenshots</string>
    <string>PLACEHOLDER_HOME/Desktop/MP4s</string>
  </array>
  <key>StartInterval</key>
  <integer>10</integer>
</dict>
</plist>
EOF
```

Then replace `PLACEHOLDER_HOME` with your home folder:

```sh
sed -i '' 's|PLACEHOLDER_HOME|'"$HOME"'|g' ~/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist
```

### 3. Start it up

```sh
launchctl load ~/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist
```

To make it stop on reboot? No — this is a **LaunchAgent**, so macOS automatically starts it every time you log in. Logs are written to `~/Library/Logs/sort-desktop-by-date.log`.

### 4. What it does from then on

- Any file on your Desktop named `Screenshot ...` or `Screen Shot ...` (png, jpg, heic, tiff, gif, pdf, mov) gets moved into `~/Desktop/Screenshots/YYYY/YYYY-MM-DD/`.
- Any `.mp4` / `.mov` on your Desktop gets moved into `~/Desktop/MP4s/YYYY/YYYY-MM-DD/`.
- The date folder is based on when the file was taken (creation date), and name clashes get a suffix (`file 1.png`).

## Upgrading from the two-script version

This used to be two scripts (`sort_screenshots_by_date.sh` and `sort_desktop_mp4s_by_date.sh`); they are now merged into the one script above, so the old files and their LaunchAgents are no longer needed. If you already had them set up, remove them first, then follow the setup above:

```sh
launchctl unload ~/Library/LaunchAgents/com.lukeligman.sort-screenshots-by-date.plist
launchctl unload ~/Library/LaunchAgents/com.lukeligman.sort-desktop-mp4s-by-date.plist
rm ~/Library/LaunchAgents/com.lukeligman.sort-screenshots-by-date.plist ~/Library/LaunchAgents/com.lukeligman.sort-desktop-mp4s-by-date.plist
rm ~/.local/bin/sort_screenshots_by_date.sh ~/.local/bin/sort_desktop_mp4s_by_date.sh
```

## Reverting

To uninstall:

```sh
launchctl unload ~/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist
rm ~/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist
rm ~/.local/bin/sort_desktop_by_date.sh
```

Your files are never deleted — folders are created on your Desktop and your screenshots/recordings stay there, just organized.

## For the curious: how the script works

- One script, `sort_desktop_by_date.sh` (75 lines), sorts both screenshots and recordings. It shares one date lookup, one duplicate-name handler and one mover for both jobs.
- It uses Spotlight creation-date metadata (`mdls`) and falls back to `stat`. Duplicate names get a numeric suffix.
- Screenshots also get a tidy-up pass: a folder already named like a date (e.g. `2026-11-26`) inside Screenshots is merged into `Screenshots/YYYY/YYYY-MM-DD/`.
