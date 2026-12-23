# Native Windows port

This document tracks the native Windows 11 host port. Firmware parsing, ARM64/Mach-O analysis, patch resolution, and guarded patch application should remain shared wherever their dependencies support Windows.

## Porting principles

- Keep the existing Swift core as the source of truth for firmware analysis and patching.
- Put operating-system-specific behavior behind host abstractions; do not scatter platform checks through resolvers.
- Keep firmware identity checks, guarded writes, and patch evidence mandatory.
- Do not run restore, boot, or other device-mutating workflows until Windows host tooling has passed independent validation.
- Never report an unsupported workflow stage as available merely because its CLI command can be compiled.

## Milestones

### 1. Windows build and host abstraction

- [x] Make host tool discovery use the Windows PATH separator and `.exe` naming convention.
- [x] Make managed Python virtual-environment paths use the Windows `Scripts/python.exe` layout.
- [x] Isolate POSIX process-group supervision from Windows compilation.
- [x] Add a Windows x64 GitHub Actions build/test job.
- [ ] Confirm Swift compiler and dependency support on Windows x64.
- [ ] Resolve remaining Windows-only compile errors and add host abstraction tests.

### 2. Firmware preparation

- [ ] Provide Windows IPSW extraction and filesystem/container inspection.
- [ ] Replace host-specific image mounting/decryption dependencies with explicitly supported Windows implementations.
- [ ] Validate firmware extraction and artifact generation against known fixtures.

### 3. Device transport and restore

- [ ] Port device discovery and USB transport using a supported Windows backend.
- [ ] Validate driver requirements and device state transitions.
- [ ] Port restore/boot orchestration only after the above prerequisites pass.

## Initial blockers identified

The current source declares a macOS 14 package platform. Host discovery originally assumed POSIX PATH separators and Homebrew directories. Python venv paths originally assumed `bin/python3`. The current preflight references macOS-provided tools such as `aea`, and bundled binaries include macOS-specific executables. The Makefile, setup script, and integration tests also assume Unix shells and utilities.

The Windows process implementation currently waits for its direct child through Foundation. It does not yet provide POSIX-style process-group cancellation; a Windows Job Object implementation is required before long-running restore workflows are enabled.

These are host integration concerns; they should not be fixed by changing firmware patching logic or weakening validation.