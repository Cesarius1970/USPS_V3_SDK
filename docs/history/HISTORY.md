# Interaction History

## 1. Design Alignment & Governance Setup (`/grill-me` + Master Prompt)

**Request:**
Initialize, design, and incrementally build `usps_v3_sdk` — a strongly-typed, pure Dart client SDK for USPS v3 REST APIs following Effective Dart, strict analyzer lints, and project governance rules (interaction history, Conventional Commits, technical manual, BSD-3-Clause license, and verification gates).

**Agreed Decisions:**
- **Scope:** Pure Dart library (`dart create -t package`), no CLI binary.
- **Repository:** `https://github.com/cesarvergarab/usps_v3_sdk`
- **Git Workflow:** Initialize `main` in Phase 0, then branch `feat/<topic>` per phase and merge back to `main`.
- **SDK Constraint:** `^3.6.0` (verified locally on Dart `3.14.0`).
- **Serialization:** Manual `fromJson`/`toJson` (zero codegen).
- **Specifications:** Verify endpoints and schemas against official USPS v3 OpenAPI specs (`USPS/api-examples` and `developer.usps.com`).
- **Client API Structure:** Resource-grouped sub-clients (`client.addresses.*`, `client.tracking.*`, etc.).
- **Retry Policy:** Configurable `RetryPolicy` (default `maxRetries=3`, `initialDelay=500ms`, `maxDelay=30s`, jitter, `Retry-After` on idempotent requests).
- **Execution Pace:** One phase at a time with verification gates, documentation updates, and commit before proceeding.

## 2. Phase 0: Project Initialization & Governance Setup

**Request:**
Execute Phase 0: scaffold `usps_v3_sdk`, configure `pubspec.yaml`, `.pubignore`, `analysis_options.yaml`, `LICENSE`, `README.md`, `CHANGELOG.md`, `docs/history/HISTORY.md`, `docs/TECHNICAL_MANUAL.md`, and `.github/workflows/ci.yml`, then verify and commit.

**Summary:**
- Scaffolded pure Dart package with `dart create -t package` and initialized `main` branch.
- Configured `pubspec.yaml` (`http`, `meta`, `lints`, `test`, `sdk: ^3.6.0`, pub.dev metadata), strict `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`, `public_member_api_docs`), `.pubignore` (excluding `docs/history/`), and `BSD-3-Clause` `LICENSE`.
- Created `docs/history/HISTORY.md`, `docs/TECHNICAL_MANUAL.md`, and GitHub Actions CI workflow (`.github/workflows/ci.yml`).
- Passed all verification gates (`dart format`, `dart analyze --fatal-infos`, `dart test`, `dart doc`).
