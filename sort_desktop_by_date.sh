#!/bin/zsh
set -u

DESKTOP_DIR="$HOME/Desktop"
SCREENSHOT_DIR="$HOME/Desktop/Screenshots"
VIDEO_DIR="$HOME/Desktop/MP4s"
LOG_FILE="$HOME/Library/Logs/sort-desktop-by-date.log"
IMG_EXTS='png|jpg|jpeg|heic|tiff|gif|pdf|mov'
VID_EXTS='mp4|mov'
IMG_NAME='screenshot *|screen shot *'
FA_NAME='sort-desktop-by-date.scpt'
FA_DIR="$HOME/Library/Scripts/Folder Action Scripts"
FA_SCRIPT="$FA_DIR/$FA_NAME"
FA_TMP="$FA_DIR/.sort-desktop-by-date.applescript"
SCRIPT_PATH="${0:A}"

log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
}

date_for_file() {
  local file="$1" raw
  raw="$(mdls -raw -name kMDItemContentCreationDate "$file" 2>/dev/null || true)"
  if [[ -n "$raw" && "$raw" != "(null)" ]]; then
    date -j -f "%Y-%m-%d %H:%M:%S %z" "$raw +0000" "+%Y-%m-%d" 2>/dev/null && return 0
  fi
  stat -f "%Sm" -t "%Y-%m-%d" "$file" 2>/dev/null
}

unique_target() {
  local target="$1"
  local dir="${target:h}"
  local base="${target:t:r}"
  local ext="${target:e}"
  local candidate="$target"
  local i=1
  while [[ -e "$candidate" ]]; do
    if [[ -n "$ext" ]]; then candidate="$dir/$base $i.$ext"; else candidate="$dir/$base $i"; fi
    (( i++ ))
  done
  printf '%s\n' "$candidate"
}

sort_file() {
  local file="$1" dest="$2" exts="$3" namepat="$4" day year destination target
  [[ -f "$file" ]] || return 0
  [[ "${file:t}" == .* ]] && return 0
  [[ -n "$namepat" && "${file:t:l}" != ${~namepat} ]] && return 0
  [[ "${file:e:l}" == ${~exts} ]] || return 0
  day="$(date_for_file "$file")"
  [[ -n "$day" ]] || { log "Skipped, no date: $file"; return 0; }
  year="${day%%-*}"
  destination="$dest/$year/$day"
  mkdir -p "$destination"
  target="$(unique_target "$destination/${file:t}")"
  if [[ "$file" != "$target" ]]; then mv "$file" "$target"; log "Moved: $file -> $target"; fi
}

merge_date_folder() {
  local folder="$1"
  local name="${folder:t}"
  local year destination target
  [[ -d "$folder" ]] || return 0
  [[ "$name" == <-><-><-><->-<-><->-<-><-> ]] || return 0
  year="${name%%-*}"
  destination="$SCREENSHOT_DIR/$year/$name"
  [[ "$folder" == "$destination" ]] && return 0
  mkdir -p "$destination"
  find "$folder" -mindepth 1 -maxdepth 1 -print0 | while IFS= read -r -d '' item; do
    target="$(unique_target "$destination/${item:t}")"
    mv "$item" "$target"
    log "Moved: $item -> $target"
  done
  rmdir "$folder" 2>/dev/null || true
}

install_automation() {
  local js uid
  uid="$(id -u)"
  launchctl bootout "gui/$uid" "$HOME/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist"
  mkdir -p "$FA_DIR"
  cat > "$FA_TMP" <<APPLESCRIPT
on adding folder items to thisFolder after receiving addedItems
	do shell script "/bin/zsh $SCRIPT_PATH --no-install"
end adding folder items to
APPLESCRIPT
  if ! osacompile -o "$FA_SCRIPT" "$FA_TMP" >/dev/null 2>&1; then
    log "Failed to compile Folder Action script"
    rm -f "$FA_TMP"
    return 1
  fi
  rm -f "$FA_TMP"

  js="var se = Application('System Events'); se.folderActionsEnabled = true;"
  js+="var s = se.Script({name:'$FA_NAME', posixPath:'$FA_SCRIPT'});"
  js+="var fa = se.folderActions.whose({path:'$HOME/Desktop'})();"
  js+="if (fa.length === 0) { fa = se.FolderAction({name:'Desktop', path:'$HOME/Desktop'}); se.folderActions.push(fa); } else { fa = fa[0]; }"
  js+="var names = fa.scripts().map(function(x){ return x.name(); });"
  js+="if (names.indexOf('$FA_NAME') === -1) fa.scripts.push(s);"
  if ! osascript -l JavaScript -e "$js" >/dev/null 2>&1; then
    log "Failed to attach Folder Action to $HOME/Desktop"
    return 1
  fi
  log "Automation installed: $FA_SCRIPT (Folder Action on Desktop)"
}

uninstall_automation() {
  local js uid
  uid="$(id -u)"
  launchctl bootout "gui/$uid" "$HOME/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/com.lukeligman.sort-desktop-by-date.plist"
  js="var se = Application('System Events');"
  js+="var fa = se.folderActions.whose({path:'$HOME/Desktop'})();"
  js+="if (fa.length > 0) { var old = fa[0].scripts.whose({name:'$FA_NAME'})(); old.forEach(function(s){ fa[0].scripts.remove(s); }); if (fa[0].scripts.length === 0) se.folderActions.remove(fa[0]); }"
  osascript -l JavaScript -e "$js" >/dev/null 2>&1 || true
  rm -f "$FA_SCRIPT" "$FA_TMP"
  log "Automation removed"
}

case "${1:-}" in
  --install) install_automation ;;
  --uninstall) uninstall_automation; exit 0 ;;
  --no-install) ;;
  *) install_automation ;;
esac

mkdir -p "$SCREENSHOT_DIR" "$VIDEO_DIR"

find "$SCREENSHOT_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | while IFS= read -r -d '' folder; do
  merge_date_folder "$folder"
done
find "$SCREENSHOT_DIR" -maxdepth 1 -type f -print0 | while IFS= read -r -d '' file; do sort_file "$file" "$SCREENSHOT_DIR" "$IMG_EXTS" "$IMG_NAME"; done
find "$SCREENSHOT_DIR" -mindepth 2 -maxdepth 2 -type f -print0 | while IFS= read -r -d '' file; do sort_file "$file" "$SCREENSHOT_DIR" "$IMG_EXTS" "$IMG_NAME"; done
find "$DESKTOP_DIR" -maxdepth 1 -type f -print0 | while IFS= read -r -d '' file; do
  sort_file "$file" "$SCREENSHOT_DIR" "$IMG_EXTS" "$IMG_NAME"
  sort_file "$file" "$VIDEO_DIR" "$VID_EXTS" ""
done
find "$VIDEO_DIR" -maxdepth 1 -type f -print0 | while IFS= read -r -d '' file; do sort_file "$file" "$VIDEO_DIR" "$VID_EXTS" ""; done
