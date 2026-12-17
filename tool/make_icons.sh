#!/bin/sh
# Иконки приложения из assets/brand (sips есть на любом Mac).
# flutter_launcher_icons не ставится: конфликт cli_util с flutter_svg.
set -e
cd "$(dirname "$0")/.."
SRC=assets/brand/icon.png
FG=assets/brand/icon_android.png
TMP=$(mktemp -d)

# iOS: без прозрачности (App Store не принимает иконку с альфой).
sips -s format jpeg "$SRC" --out "$TMP/icon.jpg" >/dev/null
sips -s format png "$TMP/icon.jpg" --out "$TMP/icon.png" >/dev/null
DIR=ios/Runner/Assets.xcassets/AppIcon.appiconset
for f in "$DIR"/Icon-App-*.png; do
  name=$(basename "$f" .png)            # Icon-App-83.5x83.5@2x
  pt=${name#Icon-App-}; pt=${pt%%x*}    # 83.5
  scale=${name##*@}; scale=${scale%x}   # 2
  px=$(echo "$pt * $scale / 1" | bc)
  sips -z "$px" "$px" "$TMP/icon.png" --out "$f" >/dev/null
done

# Android: обычная иконка и адаптивная (передний план 108dp, логотип в центре).
RES=android/app/src/main/res
for d in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  dens=${d%%:*}; rest=${d#*:}; px=${rest%%:*}; fg=${rest#*:}
  sips -z "$px" "$px" "$SRC" --out "$RES/mipmap-$dens/ic_launcher.png" >/dev/null
  sips -z "$fg" "$fg" "$FG" --out "$RES/mipmap-$dens/ic_launcher_foreground.png" >/dev/null
done
mkdir -p "$RES/mipmap-anydpi-v26"
cat > "$RES/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@android:color/black" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
XML
rm -rf "$TMP"
echo "icons done"
