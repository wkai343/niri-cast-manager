# Local release checklist

Run these checks from a source checkout on Linux. Use Python 3.10+, Node.js 20+, niri 26.04 and DMS 2.2. The offscreen test also needs the `qs` command with PipeWire support and a DMS QML tree containing DCommon. Jinja2 is needed only for the registry validator.

## Test and build

1. Review the source, [manifest](../plugin.json), license, version, changelog and installation commands. Confirm the repository owner and intended branch. Keep `plugin.json` at the root.
2. Run the model tests and UI fixture. With DMS running, the fixture can discover its QML tree. For a source build, add `--dms /path/to/dux-shell/quickshell`. The fixture uses synthetic titles, a fake niri service and a temporary configuration directory. Its screenshots are safe examples for the documentation.
3. Review each screenshot in `docs/`. Check that both languages fit, with no warnings from the plugin or private desktop content.
4. Build the ZIP and registry JSON. The optional `--registry` argument points to a trusted local checkout of [Dux Plugin Registry](https://github.com/duxlabs-dev/dux-plugin-registry). The script runs its validator in a temporary copy. Omit that argument to build without the registry check.

```sh
node --test tests/model.test.cjs
python3 tests/ui.py --pictures docs
python3 tools/release.py --registry "$HOME/.cache/dms/registries/official"
(cd dist && sha256sum -c SHA256SUMS)
```

The ZIP contains the runtime files, documentation, examples and license under a single `niriCastManager/` directory. The program compares the archived bytes against the source files. Regenerate the ZIP and checksums if anything changes. Build outputs stay under `dist/` and are ignored by Git.

## Test a fresh installation before publishing

Start a test capture with non-sensitive windows. Check the resulting video in the receiving application.

- Confirm that the widget is hidden without sessions and appears when sharing begins.
- Try a fixed window, a fixed monitor and a dynamic target. Check titles, hover, vertical and horizontal bars, screens with different scales and the list of workspaces.
- Start with a blank dynamic target. Select a window, move focus, switch screens, clear and reselect. Check the receiver's view. With two dynamic streams, verify that both change together. Stop one PipeWire session and verify the other session remains.
- Upgrade a test profile with the 1.0.0 outline enabled. Confirm the old generated rule is gone and `niri validate` succeeds. On a clean profile no KDL file should be created.
- Hover a running app in the bar and check that its preview does not trigger an outline. While sharing one window, preview another with the same app ID and title. Only the shared window should have an outline. Check that it follows dynamic target changes and hides on pause, clear, stop, overview and inactive workspaces.
- Change the outline thickness and color. Reopen settings, reload the plugin and check persistence. Disable the plugin and confirm the overlay is gone.
- Review the user journal for errors and check the manual upgrade and removal steps.

## Distribution

The local build does not upload files, create tags or contact a registry. When ready, publish the reviewed source on the configured repository's `main` branch and attach the versioned ZIP and `SHA256SUMS` to the matching release.

For the optional DMS listing, copy the file from `dist/registry/plugins/` to the registry's `plugins/` folder. Verify the publicly accessible repository, manifest and screenshot URLs. Follow the current [contribution rules](https://github.com/duxlabs-dev/dux-plugin-registry/blob/master/CONTRIBUTING.md), including the check for similar plugins. Run `python3 .github/generate.py --validate` and `python3 .github/validate_links.py` from the registry checkout. The link check needs the public files and Python Requests.

The submitter must personally read, test and be able to explain the code. Disclose substantial AI assistance in the submission. Write all PR descriptions, issues and comments yourself.
