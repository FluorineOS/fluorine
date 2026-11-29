## Summary

<!-- One or two sentences. What is different after this change. -->

## Motivation

<!-- The bug, the gap, or the documented decision this addresses. Link the
     issue if there is one. -->

## Changes

<!-- The files or areas touched, as a short list. One line each. -->

-
-

## Affected components

<!-- Tick what applies. Leave the rest alone. -->

- [ ] Image build (`auto/`, `config/package-lists/`, `config/hooks/`)
- [ ] Installer (`config/includes.chroot/etc/calamares/`)
- [ ] Desktop session or `flr-*` tools (`fluorine-desktop`)
- [ ] Artwork, fonts, or themes (`fluorine-artwork`)
- [ ] Packaging or APT repository
- [ ] Documentation
- [ ] CI or release workflow
- [ ] Tests only

## Validation

<!-- What you ran and what it printed. If something could not be run, say which
     command and why. -->

- [ ] `bash tests/run-all.sh` passes
- [ ] `shellcheck -x -S warning` is clean on every script touched
- [ ] `luac -p` parses every Lua file touched
- [ ] YAML or JSON files touched parse
- [ ] Not run, and here is why:

```text

```

## Potential regressions

<!-- What could break, who would notice, and how it would show. "None" is a
     valid answer only when the change is documentation or tests. -->

## Documentation updates

- [ ] No user-facing behaviour changed
- [ ] `docs/` updated in this pull request, or a reason it is not needed
- [ ] `README.md` updated if download, installation, or version information changed

## Checklist

- [ ] No emoji or decorative glyph in code, comments, commits, or documentation
- [ ] No ISO, staged `.deb`, log, or other generated artifact included
- [ ] No unrelated change bundled into this pull request
