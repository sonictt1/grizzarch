# Grizzarch security + automated Archiso pipeline plan

## Problem and approach
The repository already has a working Packer image build and an initial `archiso` profile, but security defaults and automation are not aligned with current best practices, and there is no end-to-end GitHub Actions pipeline producing release-ready ISO artifacts (including a VirtualBox-optimized variant).  

The implementation will:
1. Harden installer/build scripts and installation defaults.
2. Refactor Archiso content into explicit **native** and **virtualbox** install profiles that both install preferred software.
3. Add a reproducible GitHub Actions build chain that validates, builds, verifies, and publishes ISO artifacts + checksums.
4. Update docs so local and CI builds stay aligned and maintainable.

**Chosen baseline**: secure-by-default — no committed/default passwords, SSH password auth disabled by default, and no `/boot` keyfile auto-unlock by default.

## Findings driving this plan
- **No GitHub workflows exist** for lint/security/build/release automation.
- **Hardcoded insecure credentials** are committed in `arch.pkr.hcl` and `archiso/profile/airootfs/root/grizzarch*.json`.
- **Security-weak SSH setup** in `http/setup-arch-user.sh` (+ archiso copy): appends to `/etc/sudoers`, enables password auth, agent forwarding, and X11 forwarding; also sets `DNSSEC=no`.
- **Disk targeting is partially hardcoded** (`/dev/sda2`) despite a `TARGETDEVICE` arg.
- **Script reliability gaps**: inconsistent strict mode/quoting/validation.
- **Archiso post-install config script is not wired into an automated install path** (script exists but no reliable invocation path from current flow).
- **Config drift risk**: duplicated scripts under `http/` and `archiso/.../grizzarch-scripts/`.

## Todo plan

### 1) Security baseline and script hardening
- Enforce secure defaults while keeping explicit opt-in toggles for convenience flows.
- Remove committed real/default credentials from versioned config files; use templates + runtime injection.
- Harden user/SSH setup:
  - use `/etc/sudoers.d/<file>` with `visudo -cf` validation;
  - disable `AllowAgentForwarding` and `X11Forwarding` by default;
  - keep password SSH auth disabled by default (only explicit opt-in for temporary build scenarios);
  - keep DNSSEC enabled by default (only explicit opt-out for broken network environments).
- Make disk logic device-agnostic (`sda`, `nvme`, `vda`) and consistently derived from one variable.
- Add strict bash safety (`set -euo pipefail` where compatible), quoting, and input validation.
- Remove automatic boot keyfile usage in default install path; make keyfile behavior explicit opt-in and document the threat model.

### 2) Archiso profile redesign for native + VirtualBox
- Split profile data/config into two build targets:
  - **native ISO** (hardware-optimized defaults),
  - **virtualbox ISO** (includes guest additions + VirtualBox-friendly desktop defaults).
- Ensure both install targets include preferred software package set.
- Add a deterministic install entrypoint (wrapper script) that:
  - validates/collects credentials,
  - runs archinstall with the correct profile,
  - runs grizzarch post-install configuration in target root.
- Keep one source of truth for shared scripts/configs to prevent drift (generate/copy into profile at build time).

### 3) End-to-end GitHub Actions Archiso chain
- Add CI workflows:
  - **lint/security workflow**: shellcheck + shfmt check + policy checks.
  - **archiso build workflow** (matrix: `native`, `virtualbox`):
    - build in Arch Linux environment,
    - produce ISO + SHA256SUMS (and optionally signatures/attestations),
    - upload artifacts.
  - **release workflow** (tag/manual): publish both ISOs + checksums to a GitHub Release.
- Pin third-party actions to commit SHAs and minimize token permissions.
- Add concurrency + cache strategy to reduce build cost and avoid duplicate runs.
- Add sanity verification step for artifacts (checksum verification and basic ISO metadata checks).

### 4) Documentation and operational hardening
- Update root `README.md` and `archiso/README.md` with:
  - secure credential handling flow,
  - native vs virtualbox variant behavior,
  - CI artifact/release usage.
- Add a maintainer doc for profile sync and pipeline expectations.
- Remove or mark stale reports (`AUDIT.md`, `CHANGES.md`) so they don’t conflict with current behavior.

## Notes and considerations
- GitHub-hosted runners cannot reliably validate VirtualBox runtime behavior; the VirtualBox variant should be profile/package/config-optimized and runtime-smoke-tested separately (self-hosted or local).
- Convenience modes remain possible, but must be explicit, non-default, and documented with clear risk warnings.
- Refactoring duplicated script trees should be done early to avoid fixing the same issue twice.
