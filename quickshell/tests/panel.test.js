// Uso: node --test quickshell/tests/
const test = require("node:test")
const assert = require("node:assert")
const { ROWS, first, press, hint, volumeStep, batteryIcon, duration } = require("../panel.js")

const walk = (start, keys, disabled = []) =>
    [...keys].reduce((id, key) => press(id, key, disabled).focus ?? id, start)

test("j e k mantêm a coluna, h e l andam na linha sem dar a volta", () => {
    assert.strictEqual(walk("wifi", "l"), "bluetooth")
    assert.strictEqual(walk("bluetooth", "j"), "mic")
    assert.strictEqual(walk("bluetooth", "ll"), "bluetooth")
    assert.strictEqual(walk("wifi", "h"), "wifi")
    assert.strictEqual(walk("wifi", "k"), "wifi")
    assert.strictEqual(walk("wifi", "jjjjjj"), "extend")
    // sem redshift o botão não existe e a navegação passa por cima
    assert.strictEqual(walk("mic", "j", ["night"]), "volume")
    assert.strictEqual(walk("mic", "j"), "night")
    assert.strictEqual(walk("external", "j"), "reboot")
    assert.strictEqual(walk("poweroff", "j"), "poweroff")
})

test("h e l ajustam o slider em vez de mover", () => {
    assert.deepStrictEqual(press("volume", "l", []), { adjust: 1 })
    assert.deepStrictEqual(press("brightness", "h", []), { adjust: -1 })
    assert.strictEqual(press("volume", "x", []), null)
})

test("item desligado é pulado", () => {
    const monitors = ["extend", "mirror", "external", "internal"]
    assert.strictEqual(walk("output", "j", monitors), "lock")
    assert.strictEqual(walk("lock", "k", monitors), "output")
    assert.strictEqual(walk("volume", "j", ["brightness"]), "output")
    assert.strictEqual(walk("wifi", "l", ["bluetooth"]), "wifi")
    assert.strictEqual(first(["wifi", "bluetooth"]), "dnd")
})

test("rodapé descreve o item em foco", () => {
    assert.strictEqual(hint("wifi"), "hjkl mover · Enter ligar · o abrir · Esc fechar")
    assert.strictEqual(hint("mic"), "hjkl mover · Enter ligar · Esc fechar")
    assert.strictEqual(hint("poweroff"), "hjkl mover · Enter desligar · Esc fechar")
    assert.strictEqual(hint("mirror"), "hjkl mover · Enter aplicar · Esc fechar")
    ROWS.flat().forEach(id => assert.ok(hint(id).endsWith("Esc fechar"), id))
})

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

test("tempo de bateria", () => {
    assert.strictEqual(duration(3 * 3600 + 12 * 60), "3 h 12 min")
    assert.strictEqual(duration(16 * 60), "16 min")
    assert.strictEqual(duration(0), "")
})
