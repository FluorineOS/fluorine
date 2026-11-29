# Security policy

FluorineOS is a desktop Linux distribution: an ISO built by this repository, an
installer configuration, and Debian packages that configure the session. This
page says how to report a security problem in any of them.

`docs/SECURITY.md` describes the shipped security defaults. This document is
only about reporting.

## Do not open a public issue

A public issue shows the problem to everyone before there is a fix. If the report
contains a reproduction, a credential, or a way to bypass a control, keep it out
of the issue tracker.

## Report privately

The intended channel is GitHub's private vulnerability reporting: **Security**
tab, then **Report a vulnerability**. That form is part of GitHub, not a
FluorineOS service, and it notifies the repository maintainer directly.

GitHub only shows that form when the repository setting is enabled. When it is
not shown, do not post the details: open an issue that says you have a security
report and need a private channel, with no reproduction, no affected component,
and no impact, and wait for a reply. The maintainer enabling the setting is
tracked in `docs/CONTRIBUTING.md`.

Do not send a report to an address you found in a commit, a package, or an old
document unless the maintainer has confirmed it in that private thread. This
project does not publish a security email address.

## What to include

| Item | Why |
| --- | --- |
| Affected version | The release tag or `VERSION`; behaviour differs between releases |
| Component | Image, installer, a specific `flr-*` tool, packaging, or the APT repository |
| Reproduction | The shortest sequence that shows the problem |
| Impact | What an attacker gains, and what access they need to start |
| Suggested fix | Optional, but it shortens the discussion |

Redact passphrases, keys, tokens, serial numbers, and the contents of your home
directory before attaching anything. `flr-doctor --export` writes a redacted
report; read it before sending.

## What is in scope

- The build configuration in this repository, including hooks, package lists,
  and the published image those produce.
- The Calamares configuration and every helper it runs.
- The packages published from `fluorine-desktop`, `fluorine-artwork`, and
  `fluorine-keyring`, including their maintainer scripts.
- The APT repository definition and the trust it places in the archive key.
- The release workflow and the artifacts it publishes.

## What is not in scope

- Vulnerabilities in Debian packages. Report those to Debian, or to the upstream
  project; the fix arrives through an update.
- Firmware, kernel drivers, or hardware defects.
- The absence of a feature that is documented as unsupported, such as Secure
  Boot, hibernation, or LUKS2. That is a design decision described in
  `docs/KNOWN_ISSUES.md`, not a vulnerability.
- Findings that require an attacker to already have root, or physical access to
  an unlocked session.

## What happens next

This is a single-maintainer project, so the timelines are best effort, not a
contract. A report is acknowledged, triaged against the supported version, and
either fixed in a patch release or answered with the reason it will not be. There
is no bug bounty and no payment.

Coordinated disclosure is preferred: a fix and a release first, then a public
description. Credit is given in the release notes if you want it.
