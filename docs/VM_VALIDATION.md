# VM validation infrastructure

This document defines how FluorineOS is booted and installed in QEMU for
validation. It describes the existing launchers and the shared library, the
fixed VM profile, the disk safety boundary, snapshot and rollback procedure,
evidence files, and failure recovery.

Nothing in this document was executed for this pass: no VM was launched, no ISO
was built, and no installation ran. The static suites in `tests/validation/`
exercise the launchers with fake QEMU processes only.

## Tool map

| Path | Role |
| --- | --- |
| `scripts/lib/qemu-common.sh` | ISO and checksum resolution, OVMF discovery, KVM/TCG selection, evidence paths, disk validation, shared machine and network arguments, QEMU process tracking, logs, artifact marker |
| `scripts/lib/qemu-manifest.sh` | JSON run manifest with per-stage status, source and artifact identity, and redacted options |
| `scripts/run-qemu-live.sh` | Interactive live-medium boot; no writable disk |
| `scripts/run-qemu-install.sh` | Calamares install onto a new QCOW2 disk, or boot of an installed disk |
| `scripts/qemu-boot-gate.sh` | Headless automated gates: OVMF firmware handoff and direct-kernel boot to `graphical.target` |
| `scripts/validation/live-boot-evidence.sh` | Read-only collector run inside the live session |
| `tests/validation/phase2-test.sh` | Launcher, manifest, and disk-boundary tests with a fake QEMU |
| `tests/validation/phase3-test.sh` | Boot-gate assertions, timeouts, and cleanup with a fake QEMU |
| `TEST_PLAN.md` | Canonical test IDs and procedures |

The boot gate remains the only implementation of the automated boot checks.
Do not add a second copy of those checks to a workflow or launcher.

## Fixed VM profile

All paths use `q35`, UEFI through OVMF pflash (non-Secure Boot), KVM when
available and TCG otherwise, and `-no-user-config` so a per-user QEMU
configuration cannot change the machine. System-wide QEMU configuration is
still read.

| Run | Memory | vCPUs | Storage | Network | Display |
| --- | --- | --- | --- | --- | --- |
| Live launcher | 4096 MiB | 4 | ISO as read-only CD-ROM; no writable disk | user-mode NAT, virtio NIC | GTK with virtio-vga and no 3D by default, or VNC on loopback |
| Install launcher | 4096 MiB | 4 | one QCOW2 disk, 25 GiB by default, virtio-blk | user-mode NAT, virtio NIC | same as live |
| Boot gate, firmware | 2048 MiB | 2 | ISO as read-only CD-ROM | none | headless `virtio-vga` |
| Boot gate, live | 2048 MiB | 2 | ISO as read-only CD-ROM; direct kernel and initrd | none | headless `virtio-vga` |

Override the launcher resources with `--memory MB` and `--cpus N` or
`FLUORINEOS_VM_MEMORY` and `FLUORINEOS_VM_CPUS`. The gate has its own
`--memory` and `--cpus`. The disk size comes from `--disk-size` or
`FLUORINEOS_DISK_SIZE` and accepts an integer with a `K`, `M`, `G`, `T`, or `P`
suffix.

GTK OpenGL is an explicit opt-in via `FLUORINEOS_QEMU_GL=1` on a native Linux
host that supports it. The launchers refuse that option under WSLg or with
VNC; the default remains non-GL.

Under KVM the CPU model is `host`, so two hosts with different CPUs are not
bit-identical environments and must be recorded separately. Under TCG the run
is classified `E2-TCG`, not `E2`; the launchers and gate warn about this.

There are no host port forwards, bridges, tap devices, USB passthrough, PCI
passthrough, shared folders, or additional block devices. The guest can reach
the internet through user-mode NAT; it cannot reach a host service by address.

## Live boot workflow

```sh
mkdir -p /var/tmp/fluorine-vm
bash scripts/run-qemu-live.sh \
  --iso /path/to/FluorineOS-<version>-amd64.iso \
  --sha256-file /path/to/FluorineOS-<version>-amd64.iso.sha256 \
  --evidence-dir /var/tmp/fluorine-vm/live-<run-id>
```

The live path attaches no writable disk. OVMF variables are copied to a
temporary file and deleted on exit, so the host firmware state and the next run
are unaffected. Use `--dry-run` to print the resolved plan without creating an
evidence directory or starting QEMU.

The live desktop is the interactive environment for the test cases in
`docs/LIVE_BOOT_VALIDATION.md`. The headless equivalent is the boot gate:

```sh
bash scripts/qemu-boot-gate.sh --mode live \
  --iso /path/to/FluorineOS-<version>-amd64.iso \
  --evidence-dir /var/tmp/fluorine-vm/gate-live
```

## Installer workflow

```sh
bash scripts/run-qemu-install.sh \
  --iso /path/to/FluorineOS-<version>-amd64.iso \
  --sha256-file /path/to/FluorineOS-<version>-amd64.iso.sha256 \
  --evidence-dir /var/tmp/fluorine-vm/install-<run-id> \
  --disk disk.qcow2 \
  --disk-size 25G
```

The first run creates `<evidence>/disk.qcow2` and
`<evidence>/disk-vars.fd`. Both stay in the evidence directory after exit so the
installed result can be inspected. The disk is not a release artifact and the
evidence directory is outside the repository by construction.

Boot the installed disk with the same evidence directory:

```sh
bash scripts/run-qemu-install.sh \
  --evidence-dir /var/tmp/fluorine-vm/install-<run-id> \
  --disk disk.qcow2 --reuse-disk --boot-disk
```

Booting the installed disk without its saved `disk-vars.fd` produces a warning:
a new variable store has no NVRAM boot entry, and the firmware may fall back to
the removable path or fail the boot entry.

## Disk safety boundary

The following are refused before QEMU starts:

| Input | Refusal |
| --- | --- |
| ISO that is a block device, device path, symlink target outside a regular file, empty file, or not readable | `flr_resolve_iso` |
| Evidence directory inside the source repository, `/`, `/dev`, `/proc`, `/sys`, or containing a comma | `flr_resolve_evidence_dir` |
| Disk path outside the evidence directory, `/dev/*`, a symlink, or not ending in `.qcow2` | `flr_resolve_disk` |
| Existing disk without `--reuse-disk` | `flr_resolve_disk` |
| Reuse of a disk that does not exist | `flr_resolve_disk` |
| QCOW2 image with a backing file | `flr_validate_qcow2` |
| UEFI variable store outside the evidence directory or not ending in `.fd` | `flr_resolve_vars` |
| Serial socket inside the repository or already existing | `flr_validate_socket_path` |
| Invalid memory, CPU, or disk-size value | launcher and `flr_validate_vm_resources` |

The install launcher never uses `-hda`, `-hdb`, `-drive file=/dev/...`, a raw
disk, or a second writable disk. The only writable block device is the
validated QCOW2 path inside the evidence directory. A Calamares run therefore
cannot see a host disk even if the user passes a device path, because the path
is rejected before the disk is opened.

The scripts never partition, format, mount, or modify host storage. The live
gate mounts the ISO read-only with `sudo` to extract the kernel and initrd, and
unmounts it in cleanup; pass `--kernel` and `--initrd` to avoid that path in
automation.

## Snapshots and rollback

Snapshots are QCOW2 internal snapshots, taken with the VM stopped. They are a
convenience for repeating an installer run, not a backup and not release
evidence.

```sh
# After a successful install, with no VM using the disk:
qemu-img snapshot -c installed-clean /var/tmp/fluorine-vm/install-<run-id>/disk.qcow2
qemu-img snapshot -l /var/tmp/fluorine-vm/install-<run-id>/disk.qcow2

# Return to that state before another test:
qemu-img snapshot -a installed-clean /var/tmp/fluorine-vm/install-<run-id>/disk.qcow2

# Remove a snapshot when it is no longer needed:
qemu-img snapshot -d installed-clean /var/tmp/fluorine-vm/install-<run-id>/disk.qcow2
```

A snapshot does not include the OVMF variable store. To roll back a complete
firmware-plus-disk state, keep a copy of `disk-vars.fd` beside the disk and
restore both while QEMU is stopped:

```sh
cp -p disk-vars.fd disk-vars.fd.before-test
cp -p disk-vars.fd.before-test disk-vars.fd
```

Take the snapshot after the installer has finished and the VM has exited. A
QCOW2 snapshot taken while QEMU is running, or while the image is mounted, can
corrupt the image. If a run is interrupted, do not snapshot or roll back until
`qemu-img check` reports no errors.

For a repeatable installer matrix, the recommended sequence is:

1. Fresh disk, install, exit QEMU.
2. Record `disk-info.json`, `serial.log`, and the manifest.
3. Create the `installed-clean` snapshot and copy the variable store.
4. Boot `--boot-disk --reuse-disk` for installed-system tests.
5. Roll back to `installed-clean` before each destructive installed-system
   test.

## Evidence

Every non-dry launcher run writes into the evidence directory. The boot gate
writes `gate.txt`, its serial log, `<mode>.qemu.log`, the command record, and
the marker.

| File | Contents |
| --- | --- |
| `manifest.json` | Run id, launcher, redacted options, ISO identity, source commit and dirty state, VM resources, disk state, per-stage status, final status |
| `artifact.txt` | Resolved ISO path, size, SHA-256, checksum status, disk and variable-store paths |
| `environment.txt` | Host, kernel, KVM/TCG, QEMU and firmware, display, memory, CPUs, serial and QEMU log paths |
| `TEST-ARTIFACT.txt` | Explicit statement that the directory is disposable test state, not a release output |
| `qemu-command.txt` | The exact QEMU argument vector, shell-quoted |
| `qemu.log` | QEMU stdout and stderr for the launcher run (the boot gate uses `<mode>.qemu.log`) |
| `serial.log` | Guest serial console |
| `disk-info.txt`, `disk-info.json` | `qemu-img info` for the install disk |
| `gate.txt` | Boot-gate status, exit code, markers, and settings (gate runs) |

Every launcher manifest marks the run `artifact_class: "test"` and
`release_eligible: false`. The evidence directory is outside the repository, so
it cannot be staged by accident. The marker is a second guard for anyone who
copies the directory elsewhere: it says not to publish, sign, upload, or attach
it as a FluorineOS artifact.

`serial.log` is raw console output. The launchers do not add timestamps to it
because kernel and systemd timestamps are already present; QEMU's own messages
go to `qemu.log`.

## Exit and cleanup

The launchers start QEMU as a tracked child. On normal exit, `SIGINT`, or
`SIGTERM`, cleanup sends `SIGTERM` to that PID, waits up to five seconds, and
sends `SIGKILL` only if it is still alive. Only the recorded child is signalled;
the scripts never kill by process name.

- Live: the temporary OVMF variable copy is removed. The evidence directory,
  serial log, QEMU log, and manifest remain.
- Install: the disk and variable store are retained on purpose. The evidence
  directory and logs remain.
- Boot gate: QEMU, the temporary variable store, and the mount or copied kernel
  and initrd are removed; `gate.txt` and logs remain.
- The manifest is finalized on every exit path, including interruption, with
  status `completed`, `failed`, or `aborted`.

## Failure recovery

| Symptom | Meaning | Recovery |
| --- | --- | --- |
| `error: refusing block or device path` | A device path was passed as a disk or ISO | Use a QCOW2 file inside the evidence directory, never `/dev/*` |
| `error: disk image must be inside the evidence directory` | The disk path escaped the test boundary | Use the default `<evidence>/disk.qcow2` or an absolute path inside it |
| `error: disk already exists` | A previous run left a disk | Add `--reuse-disk` deliberately, or use a new evidence directory |
| `error: refusing qcow2 image with a backing file` | The image depends on another file | Create a self-contained disk with `qemu-img create -f qcow2` |
| `warning: booting the installed disk with a new UEFI variable store` | `disk-vars.fd` is absent | Restore the saved variable store, or accept that NVRAM entries are lost |
| QEMU exits nonzero before the guest starts | Host display, firmware, or acceleration problem | Read `qemu.log`; retry with `--accel tcg` or VNC |
| Gate exits 3 | Preflight: ISO, checksum, firmware, or tool missing | Fix the named input and rerun; do not treat it as a boot result |
| Gate exits 4 | QEMU failed before the marker | Read `serial.log` and the gate QEMU log |
| Gate exits 5 | Timeout | Check the last serial line; increase `--timeout` only with a reason |
| Gate exits 6 | Required marker missing or forbidden marker present | Read `gate.txt` and `serial.log`; this is a boot failure, not a timeout |
| Installer interrupted mid-write | Disk state is unknown | Keep the evidence, run `qemu-img check` on the disk, then discard and recreate rather than reuse |
| Stale evidence directory | Manifest archive name already exists | Use a new timestamped directory; the launcher refuses to overwrite the archive |

To discard a failed install safely, remove the evidence directory you created
for that run. Do not remove the repository, a build tree, or any path you did
not create for this test.

## Static test boundary

`tests/validation/phase2-test.sh` and `phase3-test.sh` use fake
`qemu-system-x86_64` binaries. They assert argument vectors, refusals, manifest
fields, evidence files, and cleanup without opening a disk, starting a VM, or
requiring root. Adding a real QEMU launch to either suite would break that
boundary.

The remaining runtime results are `TBD` in `TEST_PLAN.md` and
`docs/LIVE_BOOT_VALIDATION.md`; this infrastructure does not claim that any VM
boot or installation has passed.

## Related documents

- `TEST_PLAN.md` - canonical test IDs, gate exit codes, and result recording.
- `docs/LIVE_BOOT_VALIDATION.md` - live-medium execution sheet.
- `docs/INSTALLER_VALIDATION.md` - installer matrix.
- `docs/BUILD.md` - build and gate sequence.
- `docs/BUILD_READINESS.md` - host tools and QEMU gate prerequisites.
