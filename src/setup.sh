#!/bin/bash
trap '' HUP
mkdir -p "$HOME/Library/Logs"; exec >"$HOME/Library/Logs/Lost Island.log" 2>&1
set -e
SORGENTE="$1"; [ -d "$SORGENTE/Contents/MacOS" ] || exit 1
DEST="/Applications"
[ -w "$DEST" ] || { DEST="$HOME/Applications"; mkdir -p "$DEST"; }
TMP="$(mktemp -d)"; APP="$TMP/Lost Island.app"
/usr/bin/ditto --noqtn "$SORGENTE" "$APP"
/usr/bin/xattr -cr "$APP" || true
chmod -R u+w "$APP"; chmod 755 "$APP/Contents/MacOS/Lost Island"; touch "$APP/Contents/Resources/pronta"
cd /
ID="io.github.superlongevity.lostisland"; NAME="Lost Island Local Signing"
CASA="$HOME/Library/Application Support/Lost Island"; CHIAVI="$CASA/firma.keychain-db"; SEGRETO="$CASA/firma"
impronta() { [ -f "$CHIAVI" ] || return 0; /usr/bin/security find-certificate -c "$NAME" -Z "$CHIAVI" 2>/dev/null | /usr/bin/awk '/SHA-1 hash:/ {print $3; exit}' || true; }
crea() {
  mkdir -p "$CASA" && chmod 700 "$CASA" || return 1
  if [ -e "$CHIAVI" ]; then mv "$CHIAVI" "$TMP/vecchia.keychain-db" || return 1; fi
  cat > "$TMP/firma.cnf" <<FINE_FILE
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
FINE_FILE
  P="$(/usr/bin/uuidgen)"
  (umask 077; printf '%s' "$P" > "$SEGRETO") &&
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 7300 -config "$TMP/firma.cnf" -keyout "$TMP/firma.key" -out "$TMP/firma.crt" >/dev/null 2>&1 &&
  /usr/bin/openssl pkcs12 -export -name "$NAME" -inkey "$TMP/firma.key" -in "$TMP/firma.crt" -out "$TMP/firma.p12" -passout "pass:$P" >/dev/null 2>&1 &&
  /usr/bin/security create-keychain -p "$P" "$CHIAVI" &&
  /usr/bin/security set-keychain-settings "$CHIAVI" &&
  /usr/bin/security unlock-keychain -p "$P" "$CHIAVI" &&
  /usr/bin/security import "$TMP/firma.p12" -k "$CHIAVI" -P "$P" -T /usr/bin/codesign >/dev/null &&
  /usr/bin/security set-key-partition-list -S apple-tool:,apple: -s -k "$P" "$CHIAVI" >/dev/null 2>&1 &&
  touch "$CASA/pronta"
  R=$?
  rm -f "$TMP/firma.key" "$TMP/firma.p12"
  return $R
}
requisito() { /usr/bin/codesign -d -r- "$1" 2>&1 | /usr/bin/grep 'designated =>' | /usr/bin/sed 's/^# *//' || true; }
controlla() { /usr/bin/codesign --verify --strict "$APP" && requisito "$APP" | /usr/bin/grep -q 'certificate'; }
applica() { /usr/bin/codesign --force --timestamp=none -o runtime -i "$ID" --keychain "$CHIAVI" -s "$H" "$APP" && controlla; }
firma() {
  [ -f "$CASA/pronta" ] && [ -n "$H" ] || { echo "chiave non disponibile"; return 1; }
  /usr/bin/security unlock-keychain -p "$(cat "$SEGRETO")" "$CHIAVI" || return 1
  ESITO=1
  if applica; then ESITO=0; else
    ELENCO=()
    while IFS= read -r RIGA; do [ -n "$RIGA" ] && ELENCO+=("$RIGA"); done < <(/usr/bin/security list-keychains -d user | /usr/bin/sed 's/^ *"//;s/"$//')
    if [ "${#ELENCO[@]}" -gt 0 ]; then
      /usr/bin/security list-keychains -d user -s "${ELENCO[@]}" "$CHIAVI" || true
      if applica; then ESITO=0; fi
      /usr/bin/security list-keychains -d user -s "${ELENCO[@]}" || true
    fi
  fi
  /usr/bin/security lock-keychain "$CHIAVI" || true
  return $ESITO
}
{ set +x; } 2>/dev/null
/usr/bin/security delete-identity -c "$NAME" "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1 || true
mkdir -p "$CASA" "$HOME/Library/Logs"; REGISTRO="$HOME/Library/Logs/Lost Island firma.log"
FATTA=0
if [ ! -f "$CASA/semplice" ]; then
  if {
    H="$(impronta)"
    if [ -z "$H" ] || [ ! -f "$CASA/pronta" ]; then crea || true; H="$(impronta)"; fi
    firma
  } >"$REGISTRO" 2>&1; then FATTA=1; fi
fi
if [ "$FATTA" = 0 ]; then
  touch "$CASA/semplice"
  /usr/bin/codesign --force -o runtime -i "$ID" -s - -r="designated => identifier \"$ID\"" "$APP"
  echo "Firma: semplice"
else echo "Firma: locale"; fi
AZZERA=0
if [ -e "$DEST/Lost Island.app" ] && [ "$(requisito "$APP")" != "$(requisito "$DEST/Lost Island.app")" ]; then AZZERA=1; fi
RUN="Lost Island.app/Contents/MacOS/Lost Island"
riapri() {
sleep 0.5
for i in 1 2 3 4 5 6 7 8; do
  /usr/bin/open "$DEST/Lost Island.app" || true
  sleep 1
  if /usr/bin/pgrep -U "$(id -u)" -f "$RUN" >/dev/null; then break; fi
done
}
trap riapri EXIT
/usr/bin/pkill -U "$(id -u)" -f "$RUN" || true
for i in 1 2 3 4 5 6 7 8 9 10; do /usr/bin/pgrep -U "$(id -u)" -f "$RUN" >/dev/null || break; sleep 0.3; done
for F in "$HOME/Library/Preferences/"net.*.lostisland.plist; do
  [ -f "$F" ] || continue
  VECCHIO="$(basename "$F" .plist)"
  if [ ! -f "$HOME/Library/Preferences/$ID.plist" ]; then /usr/bin/defaults export "$VECCHIO" "$TMP/preferenze.plist" && /usr/bin/defaults import "$ID" "$TMP/preferenze.plist" || true; fi
  for V in asked folders guiding guard; do /usr/bin/defaults delete "$ID" "$V" >/dev/null 2>&1 || true; done
  /usr/bin/tccutil reset All "$VECCHIO" >/dev/null 2>&1 || true
  A="$HOME/Library/LaunchAgents/$VECCHIO.plist"
  if [ -f "$A" ]; then mv "$A" "$HOME/Library/LaunchAgents/$ID.plist" || true; fi
  /usr/bin/defaults delete "$VECCHIO" >/dev/null 2>&1 || true
  rm -f "$F"
done
if [ -e "$DEST/Lost Island.app" ]; then mv "$DEST/Lost Island.app" "$HOME/.Trash/Lost Island $(date +%Y%m%d-%H%M%S).app" || mv "$DEST/Lost Island.app" "$TMP/precedente.app"; fi
/usr/bin/ditto "$APP" "$DEST/Lost Island.app"
echo "Fatto. Lost Island e' in $DEST"
/usr/bin/pkill -9 -U "$(id -u)" -f "$RUN" || true
if [ "$AZZERA" = 1 ]; then
  /usr/bin/tccutil reset All "$ID" >/dev/null 2>&1 || true
  /usr/bin/defaults delete "$ID" asked >/dev/null 2>&1 || true
  /usr/bin/defaults delete "$ID" folders >/dev/null 2>&1 || true
  echo "Per sicurezza i vecchi permessi sono stati tolti: Lost Island li chiedera' di nuovo."
fi
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST/Lost Island.app" || true
riapri
trap - EXIT
if [ -n "$2" ]; then /usr/bin/hdiutil detach "$2" -force >/dev/null 2>&1 || true; rm -f "$3/Lost-Island.dmg"; rmdir "$2" "$3" >/dev/null 2>&1 || true
elif [ -d "/Volumes/Lost Island/Lost Island.app" ]; then /usr/bin/hdiutil detach "/Volumes/Lost Island" >/dev/null 2>&1 || true; fi
