# FluorineOS documentation

This directory describes FluorineOS as it exists in this tree. It is not a
roadmap: a feature that is not in the shipped configuration is not described as
if it were.

Two labels appear throughout, and they mean what they say:

| Label | Meaning |
| --- | --- |
| Static | Proven by reading the shipped configuration, package lists, or upstream package contents |
| Not validated | Written from the configuration, but never executed on hardware, in a VM, or through an installer run |

`docs/INSTALLER.md` uses a third label, Fixture, for behaviour proven by running
the installer's own helpers against temporary directory trees.

## Where to start

| Reader | Documents |
| --- | --- |
| New user | [Installation](INSTALL.md), then [Default applications](DESKTOP.md) |
| User after installation | [Maintenance, updates and recovery](MAINTENANCE.md), [Troubleshooting](TROUBLESHOOTING.md) |
| User choosing hardware | [Hardware support](HARDWARE.md), [Compatibility matrix](HARDWARE_COMPATIBILITY.md), [Known issues](KNOWN_ISSUES.md) |
| User concerned about data | [Security baseline](SECURITY.md), [Privacy](PRIVACY.md) |
| Contributor | [Contributing](CONTRIBUTING.md), [Build system](BUILD.md) |
| Installer or release engineer | [Installer contracts](INSTALLER.md), [Versioning](VERSIONING.md), [Release artifacts](RELEASE_ARTIFACTS.md) |
| QA | [Test plan](../TEST_PLAN.md), [QA matrix](QA_MATRIX.md), [VM validation](VM_VALIDATION.md), [Live boot validation](LIVE_BOOT_VALIDATION.md), [Installer validation](INSTALLER_VALIDATION.md), [Pre-validation audit](VALIDATION_AUDIT.md), [Build readiness](BUILD_READINESS.md) |

## All documents

| Document | Covers |
| --- | --- |
| [INSTALL.md](INSTALL.md) | Download, verify, write media, installation walkthrough, encryption and Secure Boot limits, first boot |
| [DESKTOP.md](DESKTOP.md) | One application per role, MIME defaults, first login, deliberate omissions |
| [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) | Colour, type, icon, spacing, state and window contracts for the desktop |
| [DESKTOP_VISUAL_VALIDATION.md](DESKTOP_VISUAL_VALIDATION.md) | Booted-image evidence for the launcher, GTK3/Thunar and icon-family fixes, with remaining defects |
| [../SOURCE_OF_TRUTH/EXPERIENCE_AUDIT.md](../SOURCE_OF_TRUTH/EXPERIENCE_AUDIT.md) | Product-experience audit: findings, root causes, fixes and remaining debt |
| [../SOURCE_OF_TRUTH/MOTION_AND_INTERACTION.md](../SOURCE_OF_TRUTH/MOTION_AND_INTERACTION.md) | Motion scale, easing, reduced-motion contract and interaction states |
| [../SOURCE_OF_TRUTH/APPLICATION_INTEGRATION.md](../SOURCE_OF_TRUTH/APPLICATION_INTEGRATION.md) | GTK/Qt integration, the token loader, icons, windows and a new-app checklist |
| [../SOURCE_OF_TRUTH/DESKTOP_UX_STANDARDS.md](../SOURCE_OF_TRUTH/DESKTOP_UX_STANDARDS.md) | Shell, launcher, windows, notifications, settings, onboarding and accessibility behaviour |
| [../SOURCE_OF_TRUTH/VISUAL_REGRESSION_PLAN.md](../SOURCE_OF_TRUTH/VISUAL_REGRESSION_PLAN.md) | Screenshot matrix, build/boot gates, pass criteria and evidence rules |
| [../SOURCE_OF_TRUTH/UI_CHANGE_CHECKLIST.md](../SOURCE_OF_TRUTH/UI_CHANGE_CHECKLIST.md) | Mandatory pre-merge checklist for a new desktop surface or application |
| [../SOURCE_OF_TRUTH/PHASE2_REFINEMENT.md](../SOURCE_OF_TRUTH/PHASE2_REFINEMENT.md) | Phase 2 defect register, verification evidence and remaining quality debt |
| [SETTINGS.md](SETTINGS.md) | Every configuration surface, the component behind it, and what it cannot do |
| [CUSTOMIZATION.md](CUSTOMIZATION.md) | Default, user, generated, and system files; the override layer; upgrade and merge workflow |
| [UPGRADES.md](UPGRADES.md) | Upgrade ownership, configuration validation, compatibility boundaries, and release migration rules |
| [ACCESSIBILITY.md](ACCESSIBILITY.md) | Keyboard paths, contrast measurements, screen reader status, scaling, reduced motion, and untested areas |
| [OFFLINE.md](OFFLINE.md) | What works without a network, how the installer stays offline, and how package tools fail when disconnected |
| [LIVE.md](LIVE.md) | Live boot and autologin, installer entry points, installed-system differences, persistence, and cleanup |
| [VM_VALIDATION.md](VM_VALIDATION.md) | QEMU validation workflow: profiles, live versus installer runs, disk boundary, snapshots, evidence, cleanup, and failure recovery |
| [LIVE_BOOT_VALIDATION.md](LIVE_BOOT_VALIDATION.md) | Live ISO boot validation matrix: bootloader, kernel, desktop, hardware, live environment, and failure scenarios |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Diagnosis with `flr-doctor`, subsystem failures, evidence for a bug report |
| [HARDWARE.md](HARDWARE.md) | Firmware, drivers, device classes, what is not installed, what is unverified |
| [HARDWARE_COMPATIBILITY.md](HARDWARE_COMPATIBILITY.md) | Compatibility matrix by device class, five evidence classes, limitations, recommended test hardware |
| [MAINTENANCE.md](MAINTENANCE.md) | File ownership, APT sources, the upgrade path, snapshots, recovery runbook |
| [SECURITY.md](SECURITY.md) | Threat model, default services, firewall, privilege boundaries, encryption |
| [DEPENDENCIES.md](DEPENDENCIES.md) | Package manifests, APT sources, archive signing key, staged packages, CI actions, licensing, residual supply-chain risks |
| [PRIVACY.md](PRIVACY.md) | What is collected (nothing), what talks to the network, what is redacted |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | Every known limitation in one place, with its consequence |
| [INSTALLER.md](INSTALLER.md) | Calamares module sequence, partitioning, LUKS1, dual boot, Snapper, logging |
| [INSTALLER_VALIDATION.md](INSTALLER_VALIDATION.md) | Installer validation report and runtime matrix: installation, EFI, Btrfs, encryption, swap, Snapper, cleanup, logs, failure recovery |
| [BUILD.md](BUILD.md) | Build architecture, dependencies, host requirements, nondeterminism, validation |
| [BUILD_READINESS.md](BUILD_READINESS.md) | Build readiness audit: host, dependencies, procedure, artifacts, failure points, remaining blockers |
| [CI.md](CI.md) | The validation and build workflows |
| [VERSIONING.md](VERSIONING.md) | Where a version comes from, what is generated, what is manual |
| [RELEASE_ARTIFACTS.md](RELEASE_ARTIFACTS.md) | Artifact naming, checksum verification, checksum versus signature |
| [PERFORMANCE.md](PERFORMANCE.md) | Boot path, services, memory, power policy, measurement method |
| [QA_MATRIX.md](QA_MATRIX.md) | Generated coverage of every test in the plan |
| [VALIDATION_AUDIT.md](VALIDATION_AUDIT.md) | Pre-validation findings, static suite results, and the release checklist |
| [AUDIT_REPORT.md](AUDIT_REPORT.md) | Final independent cross-repository audit report and finding classifications |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Repository map, code standards, tests, commit format, review expectations |

## Keeping documentation true

- A document that states a behaviour names the file that implements it.
- A behaviour that has not been executed is labelled, not described as working.
- A check that would prove a claim is listed with the claim it would prove.
- Release notes live on GitHub releases; this directory does not restate them.
