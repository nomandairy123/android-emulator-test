# GitHub Actions Android Emulator Pipeline

Boots a real Android emulator with KVM on a GitHub Actions `ubuntu-latest`
runner, installs the Aurora Store APK (downloaded fresh from F-Droid),
launches it, screenshots it, and uploads the screenshots as artifacts.

This is the only **free hardware-accelerated Android** available to us
without a credit card: GitHub Actions runners expose `/dev/kvm`, and the
[reactivecircus/android-emulator-runner](https://github.com/ReactiveCircus/android-emulator-runner)
action (v2.38.0, verified 2026-12-02) boots a Pixel API 34 emulator in
about 30 seconds warm.

## What it proves

- The emulator boots on a free runner (KVM, API 34, `google_apis`, x86_64).
- Aurora Store 4.8.4 installs from a fresh F-Droid download and launches.
- Screenshots prove it visually — no "trust me, it worked".

## Files

| File | What it does |
| --- | --- |
| `.github/workflows/android-emulator-test.yml` | The workflow: KVM check → KVM perms → fresh APK download → emulator boot + verify → upload screenshots |
| `scripts/install-and-verify.sh` | Runs inside the emulator step: waits for boot, checks API 34, installs the APK, launches Aurora Store, takes 2 screenshots, prints `[PASS]` / `[FAIL]` lines, exits non-zero on any failure |
| `README.md` | This file |

## Setup — exactly what Noman must do to switch it on

1. **Create a GitHub repo** (any name, e.g. `android-emulator-test`).
   Public is best: public repos get **unlimited** Actions minutes.
   Private repos get 2,000 free minutes/month (one run costs ~5–10 min).
2. **Push these files** into the repo, keeping the same paths:
   `git add .github scripts README.md && git commit -m "Android emulator test" && git push`
   (Pushing needs Noman's GitHub login — `gh` is not logged in on this
   machine, so this step is his.)
3. **Run it:** GitHub repo → **Actions** tab → **Android emulator test**
   → **Run workflow** (or push a change to the workflow/script files —
   that triggers it automatically).
4. **Read the result:** the run shows the `[PASS]` / `[FAIL]` lines in the
   "Boot emulator, install and verify Aurora Store" step. If it is green,
   the emulator booted, Aurora Store installed and launched.
5. **Get the screenshots:** the run's **Artifacts** section →
   `emulator-screenshots` → download the ZIP. It contains
   `01-aurora-store-launched.png`, `02-aurora-store-after-3s.png` and
   `device-info.txt` (model + API level). Artifacts are kept 30 days.

## Cost

| | Free account |
| --- | --- |
| Public repo | Unlimited Actions minutes |
| Private repo | 2,000 minutes/month |
| One run | ~5–10 minutes (emulator image download dominates the first run) |
| Job limit | 6 hours max per job |

No card, no payment, no trial — GitHub Actions free tier only.

## Honest limits

- **Ephemeral, automation-only.** The emulator dies when the job ends.
  This is a test pipeline, NOT a phone you can use every day — no
  YouTube sign-in that persists, no apps that stay installed, no
  interactive screen you can tap.
- **No Play Store.** The `google_apis` image has Google APIs but no Play
  Store app. That is why the test installs Aurora Store (an open-source
  Play Store client) instead of side-loading YouTube.
- **KVM is required.** The workflow fails fast with a clear error if
  `/dev/kvm` is missing on the runner. GitHub's standard `ubuntu-latest`
  runners expose it; if a future runner does not, the run tells you so
  instead of hanging.
- **First run is slower** (system image + SDK download, ~2–4 min).
  Later runs reuse the runner's cache where possible.
- **6-hour job cap.** A run cannot last longer than 6 hours, and there
  is no way to keep the emulator alive between runs.

## What to do with it next

- Swap the APK step to test any other app (same F-Droid pattern, or
  your own APK uploaded to the repo).
- Add a second job that runs `uiautomator2`/`adb` UI checks against the
  emulator for automated app testing.
- For a **persistent** phone you can actually use daily, this pipeline
  is not the answer — that needs a real Linux host with a binder-capable
  kernel (Redroid), e.g. the Tencent Cloud free VM (see
  `../own-android/BUILD_PLAN.md` §5).

## Verification (done 2026-12-02, before this was written)

- F-Droid APK: `https://f-droid.org/repo/com.aurora.store_76.apk` —
  HTTP 200, `application/vnd.android.package-archive`, 9,360,088 bytes.
  F-Droid API confirms 76 is the current suggested version code
  (Aurora Store 4.8.4).
- Action repo: `ReactiveCircus/android-emulator-runner` — public,
  latest release v2.38.0 (2026-07-05); its README documents Linux
  runners, KVM setup, `api-level` / `target` / `arch` / `profile` /
  `script` inputs, all used here.
- Workflow YAML parses cleanly (see validation below); the script passes
  `bash -n` syntax check.

**Not yet run live.** This pipeline has been built and validated, but
no GitHub repo exists for it and no workflow run has happened — the
first live run is step 3 above, and its screenshots are the real proof.
