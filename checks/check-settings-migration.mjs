import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const source = process.argv[2] ? pathToFileURL(process.argv[2]) : new URL("../quickshell/settings/SettingsMigration.mjs", import.meta.url)
const fixture = process.argv[3] ?? new URL("fixtures/settings-migration.json", import.meta.url)
const { migrateSettings, isSettingsObject, hideModes, stackViews } = await import(source)

for (const { name, shell, dock, expected } of JSON.parse(readFileSync(fixture, "utf8")))
    assert.deepEqual(migrateSettings(shell?.join("\n"), dock?.join("\n")), expected, name)

// An empty, cut-off or non-object file is kept aside, never read as defaults.
assert.ok(isSettingsObject('{"iconSize": 64}'))
for (const broken of ["", "  ", '{"iconSize": 6', "[]", "null", "12"]) assert.ok(!isSettingsObject(broken), JSON.stringify(broken))

// The numbers that dock.ini stored for the enums are the list positions.
assert.deepEqual(hideModes, ["alwaysVisible", "dodgeWindows", "autoHide"])
assert.deepEqual(stackViews, ["automatic", "fan", "grid", "list"])
