import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const source = process.argv[2] ? pathToFileURL(process.argv[2]) : new URL("../quickshell/services/CaptureGraph.mjs", import.meta.url)
const fixture = process.argv[3] ?? new URL("fixtures/capture-graph.json", import.meta.url)
const { captureGraph } = await import(source)
const [initial, cameraRemoved, screenRestored] = JSON.parse(readFileSync(fixture, "utf8"))
const graph = captureGraph(id => id === "org.example.Call" ? "Call" : "",
    executable => executable === "recorder" ? "Recorder" : "", 4242)

assert.equal(graph.update(initial), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: ["Camera app"], screen: [] })
assert.equal(graph.update(cameraRemoved), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: [], screen: [] })
assert.equal(graph.update(screenRestored), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: [], screen: ["Recorder"] })
assert.equal(graph.update([{ id: 24, info: null }]), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: [], screen: [] })
assert.deepEqual(graph.reset(), { microphone: [], camera: [], screen: [] })
assert.equal(graph.update([{ id: 200, info: null }]), false)
