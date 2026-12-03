# AppliFashion Mobile Automation

mabl end-to-end suite for **Applifashion** (Applitools Android demo app), with GitHub Actions CI.

## What this is

- 9 mobile UI tests recorded in mabl Trainer, running against the real APK on a cloud Pixel.
- **One** mabl plan (`Applifashion Regression Suite`) containing all tests.
- CI runs that plan on demand and nightly. Nothing runs on push, on purpose: a 9-test cloud run per commit burns trial minutes for little value.

## Layout

```
Application/
  apks/                  main-app-inst.apk, dev-app-inst.apk, prod-app-inst.apk
  evidence/              screenshots + UI dumps from manual verification (gitignored)
  .secrets/mabl.key      your API key (gitignored, never commit)
.github/workflows/
  mabl-regression.yml    the only pipeline: nightly + manual
scripts/
  check-key.ps1          verify the API key and list applications
  run-mabl.ps1           run the plan locally, same path as CI
```

## mabl identifiers

| Item | Value |
|---|---|
| Workspace | `Default` |
| Application | Applifashion — `tE1gdYWzqkH4LvzOV37XKA-a` |
| Environment | Stage — `EHj6BFOcWoN2AajScoKeHA-e` |
| Plan | Applifashion Regression Suite — `bOsOfvuQ6YMFwgLasCRKVg-p` |
| Linked build | `main-app-inst.apk` (Android) |
| Device | Pixel 6 Pro, Android 14 (API 34) |

## Setup

### 1. API key

mabl web app -> `Settings` -> `APIs` -> `Create API key` -> type **CI/CD Integration**.

Save it (one line, no quotes, no trailing spaces):

```
Application/.secrets/mabl.key
```

That path is gitignored. Verify:

```powershell
.\scripts\check-key.ps1
```

### 2. GitHub

```powershell
git init
git add .
git commit -m "mabl Applifashion suite + CI"
git branch -M main
git remote add origin https://github.com/<you>/<repo>.git
git push -u origin main
```

Then repo -> `Settings` -> `Secrets and variables` -> `Actions` -> `New repository secret` -> name `MABL_API_KEY`.

### 3. Run it

Local (same code path as CI):

```powershell
.\scripts\run-mabl.ps1
```

CI: `Actions` -> `mabl Mobile E2E` -> `Run workflow`.

## How CI triggers tests

First it authenticates:

```
mabl auth activate-key "$MABL_API_KEY"
```

That is the only non-interactive auth path. It validates the key against the mabl API and persists it for the rest of the job. **`--api-key` is accepted by `deployments create` only** - `applications list` and `mobile-build-files upload` reject it with `Unknown arguments: api-key, apiKey`, so never pass it to those two.

The workflow keeps only printable ASCII from the secret before use. `mabl.key` is saved with CRLF on Windows, and a key pasted into the GitHub secret with its trailing newline is rejected by mabl with a bare `401` - which looks exactly like a revoked key. A leading space, a zero-width character or a truncated key produce the identical 401, so the log prints the sanitised key length (expected: 22).

The workflow pins `@mablhq/mabl-cli@2.154.17` and asserts that `--plan-ids` exists before using it. An unpinned `npm install -g` once resolved an older build and failed with `Unknown arguments: plan-ids, planIds, repository-branch, repositoryBranch` - version skew that reads exactly like a configuration error. Bump the pin deliberately, not by accident.

Then the workflow calls:

```
mabl deployments create --plan-ids bOsOfvuQ6YMFwgLasCRKVg-p --await-completion
```

`--plan-ids` is used instead of `--labels` on purpose: it is deterministic. A missing label makes CI run **zero tests and still report success**, which is the most dangerous failure mode in this setup.

If you rename or recreate the plan, update `MABL_PLAN_ID` in `.github/workflows/mabl-regression.yml`.

## Test inventory

| ID | Test |
|---|---|
| FASH-01 | App launches |
| FASH-02 | List shows four shoes |
| FASH-03 | Open a product |
| FASH-04 | Product details |
| FASH-05 | Product page Add to Cart |
| FASH-06 | Open filter |
| FASH-07 | Apply filters |
| FASH-08 | Clear a filter |
| FASH-09 | Rotate screen (cloud only) |

## Known facts about the app (verified on device)

| Finding | Evidence |
|---|---|
| Four products, prices $33 / $110 / $140 / $52 | UI dump of main list |
| Filter `Soccer + Black + $0-$50` returns exactly 1 product | manual run |
| `ADD TO CART` is inert - no cart, no toast | tapped on emulator, no change |
| Product description has broken UTF-8 text (`â?olookâ??`) | screenshot |
| No cart / login / checkout anywhere in the app | manifest has 3 activities only |
| All 3 APKs share package `com.applitools.applifashion.main` | upload replaces the previous install |

## Known limitations

- **Back navigation cannot be automated** on gesture-nav cloud devices: mabl has no native back action, the system bar has no triangle, and the JS step sandbox has no `driver` object.
- **Rotate is ignored in the local trainer**; test it in cloud only.
- **Wait 10s** is set on assertions because cloud devices render slower than the local emulator. Do not remove it to "speed up" runs.
- A CI/CD API key **cannot list tests** (`mabl tests list` returns 403). That is expected and does not affect running plans.

## Cost control

| Action | Approx minutes |
|---|---|
| Full plan (9 tests, sequential) | 12-18 |
| One test, run alone | 2-3 |

Keep the plan off `push` triggers. Use `workflow_dispatch` while iterating; rely on the nightly schedule once the suite is stable.

## Rotating the key

1. mabl -> Settings -> APIs -> revoke old key, create new.
2. Update `Application/.secrets/mabl.key` locally.
3. Update the `MABL_API_KEY` secret in GitHub.
