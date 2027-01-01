// Uso: node --test quickshell/tests/
const test = require("node:test")
const assert = require("node:assert")
const { volumeStep, batteryIcon } = require("../panel.js")

test("passo de volume para em 0 e em 100%, sem derrubar o que já passou", () => {
    assert.strictEqual(volumeStep(0.98, 1), 1)
    assert.strictEqual(volumeStep(0.02, -1), 0)
    assert.strictEqual(volumeStep(1.3, 1), 1.3)
    assert.strictEqual(volumeStep(1.3, -1).toFixed(2), "1.25")
})

test("ícone da bateria por nível", () => {
    assert.strictEqual(batteryIcon(100, false), 0xF0079)
    assert.strictEqual(batteryIcon(84, false), 0xF0081)
    assert.strictEqual(batteryIcon(9, false), 0xF008E)
    assert.strictEqual(batteryIcon(40, true), 0xF0084)
})
