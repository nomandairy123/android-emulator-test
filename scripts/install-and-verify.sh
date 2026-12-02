#!/usr/bin/env bash
# install-and-verify.sh — runs INSIDE the emulator-runner step, after the
# Pixel API 34 emulator has booted. Installs aurora-store.apk (downloaded
# fresh from F-Droid by the workflow), launches Aurora Store, screenshots
# it, and prints clear PASS/FAIL lines. Exits 0 only if every check passes.
#
# Usage (on the Actions runner): bash scripts/install-and-verify.sh
# Requires: adb on PATH (the emulator-runner step provides it), and
# aurora-store.apk in the repo root.

set -u
APK="aurora-store.apk"
PKG="com.aurora.store"
SHOT_DIR="screenshots"
FAILURES=0

pass() { echo "[PASS] $*"; }
fail() { echo "[FAIL] $*"; FAILURES=$((FAILURES + 1)); }

mkdir -p "${SHOT_DIR}"

echo "== 1. Wait for emulator boot =="
adb wait-for-device
BOOT_OK=0
for i in $(seq 1 60); do
  if [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then
    BOOT_OK=1
    break
  fi
  sleep 5
done
if [ "${BOOT_OK}" = "1" ]; then
  pass "Emulator booted (sys.boot_completed=1)"
else
  fail "Emulator did not finish booting within 300 s"
fi

SDK="$(adb shell getprop ro.build.version.sdk 2>/dev/null | tr -d '\r')"
MODEL="$(adb shell getprop ro.product.model 2>/dev/null | tr -d '\r')"
echo "Device: model=${MODEL} sdk=${SDK}"
[ "${SDK}" = "34" ] && pass "API level is 34" || fail "Expected API 34, got '${SDK}'"
{
  echo "model=${MODEL}"
  echo "sdk=${SDK}"
  echo "android_version=$(adb shell getprop ro.build.version.release 2>/dev/null | tr -d '\r')"
} > "${SHOT_DIR}/device-info.txt"

echo "== 2. Check the APK =="
if [ -f "${APK}" ]; then
  pass "APK present: ${APK} ($(stat -c%s "${APK}") bytes)"
else
  fail "APK missing: ${APK} was not downloaded"
fi

echo "== 3. Install Aurora Store =="
if adb install -r "${APK}"; then
  pass "adb install succeeded"
else
  fail "adb install failed"
fi
if adb shell pm list packages | grep -q "${PKG}"; then
  pass "Package ${PKG} is installed"
else
  fail "Package ${PKG} not found after install"
fi

echo "== 4. Launch Aurora Store =="
adb shell monkey -p "${PKG}" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
# Fix 2026-12-02: Aurora's cold start can take longer than the old single
# check after a fixed 5 s sleep (runs #3/#4 failed on identical code while
# run #2 passed). Poll the focused window for up to 30 s instead.
FOCUS=""
for i in $(seq 1 10); do
  sleep 3
  FOCUS="$(adb shell dumpsys window 2>/dev/null | grep -m1 'mCurrentFocus' || true)"
  echo "Focus check ${i}/10: ${FOCUS}"
  case "${FOCUS}" in
    *"${PKG}"*) break ;;
  esac
done
case "${FOCUS}" in
  *"${PKG}"*) pass "Aurora Store is in the foreground" ;;
  *)           fail "Aurora Store is not in the foreground after 30 s: ${FOCUS}" ;;
esac

echo "== 5. Screenshots =="
adb exec-out screencap -p > "${SHOT_DIR}/01-aurora-store-launched.png"
sleep 3
adb exec-out screencap -p > "${SHOT_DIR}/02-aurora-store-after-3s.png"
for f in "${SHOT_DIR}"/*.png; do
  SIZE="$(stat -c%s "${f}")"
  if [ "${SIZE}" -gt 10000 ]; then
    pass "Screenshot ${f} (${SIZE} bytes)"
  else
    fail "Screenshot ${f} is suspiciously small (${SIZE} bytes)"
  fi
done

echo "== Result =="
if [ "${FAILURES}" = "0" ]; then
  echo "ALL CHECKS PASSED — Aurora Store installed and launched on API 34 emulator."
  exit 0
else
  echo "${FAILURES} CHECK(S) FAILED — see [FAIL] lines above."
  exit 1
fi
