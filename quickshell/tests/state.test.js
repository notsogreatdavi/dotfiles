// Uso: node --test quickshell/tests/
const test = require("node:test")
const assert = require("node:assert")
const { derive, outputNames, primaryOutput, switchCommand } = require("../state.js")

let nextId = 1
const node = (props, nodes = [], floating = []) => ({
    id: nextId++,
    nodes,
    floating_nodes: floating,
    focus: [...nodes, ...floating].map(child => child.id),
    focused: false,
    ...props,
})
const win = (name, props = {}) => node({ type: "con", name, window: 100 + nextId, ...props })
const ws = (num, nodes = [], props = {}, floating = []) =>
    node({ type: "workspace", num, name: String(num), urgent: false, ...props }, nodes, floating)
const output = (name, workspaces, visible = 0) => {
    const content = node({ type: "con", name: "content" }, workspaces)
    content.focus = [workspaces[visible].id, ...content.focus.filter(id => id !== workspaces[visible].id)]
    return node({ type: "output", name }, [node({ type: "dockarea", name: "topdock" }), content])
}
const tree = (...outputs) => node({ type: "root", name: "root" }, [
    output("__i3", [ws(-1, [], { name: "__i3_scratch" })]),
    ...outputs,
])
const states = entry => entry.workspaces.map(w => `${w.num}:${w.state}`)

test("cada monitor mostra os próprios e os vazios ficam no principal", () => {
    const result = derive(tree(
        output("eDP-1", [ws(1, [win("a")]), ws(2, [win("b")]), ws(3, [win("c")], { urgent: true })], 1),
        output("HDMI-1", [ws(4, [win("server.go", { focused: true })]), ws(6, [win("d")])]),
    ), "HDMI-1")

    assert.deepStrictEqual(states(result["eDP-1"]), ["1:ocupado", "2:visivel", "3:urgente"])
    assert.deepStrictEqual(states(result["HDMI-1"]), ["4:ativo", "5:vazio", "6:ocupado"])
    assert.strictEqual(result["HDMI-1"].title, "server.go")
    assert.strictEqual(result["eDP-1"].title, "b")
    assert.strictEqual(result.__i3, undefined)
})

test("workspace vazio em foco é ativo e sem título", () => {
    const result = derive(tree(output("eDP-1", [ws(2, [], { focused: true })])), "eDP-1")

    assert.deepStrictEqual(states(result["eDP-1"]), ["1:vazio", "2:ativo", "3:vazio", "4:vazio", "5:vazio"])
    assert.strictEqual(result["eDP-1"].title, "")
})

test("título segue o foco em containers aninhados e janelas flutuantes", () => {
    const split = node({ type: "con", name: "split" }, [win("esquerda"), win("direita")])
    split.focus.reverse()
    const nested = derive(tree(output("eDP-1", [ws(1, [split])])), "eDP-1")
    assert.strictEqual(nested["eDP-1"].title, "direita")

    const floating = node({ type: "floating_con", name: null }, [win("flutuante")])
    const workspace = ws(1, [win("atrás")], {}, [floating])
    workspace.focus.reverse()
    assert.strictEqual(derive(tree(output("eDP-1", [workspace])), "eDP-1")["eDP-1"].title, "flutuante")
})

test("a sobreposição do painel não conta como janela nem dá título", () => {
    const overlay = () => node({ type: "floating_con", name: null }, [win("stratus-panel eDP-1", { focused: true })])
    const empty = derive(tree(output("eDP-1", [ws(1, [], {}, [overlay()]), ws(2, [win("b")])])), "eDP-1")
    assert.strictEqual(empty["eDP-1"].title, "")
    assert.deepStrictEqual(states(empty["eDP-1"]).slice(0, 2), ["1:ativo", "2:ocupado"])

    const above = ws(1, [win("editor")], {}, [overlay()])
    above.focus.reverse()
    assert.strictEqual(derive(tree(output("eDP-1", [above])), "eDP-1")["eDP-1"].title, "editor")

    const behind = derive(tree(output("eDP-1", [ws(1, [win("a")]), ws(2, [], {}, [overlay()])])), "eDP-1")
    assert.deepStrictEqual(states(behind["eDP-1"]).slice(0, 2), ["1:visivel", "2:ativo"])
})

test("tela cheia do workspace visível, sem contar o próprio workspace", () => {
    const video = win("vídeo", { fullscreen_mode: 1 })
    const split = node({ type: "con", name: "split" }, [win("a"), video])
    const result = derive(tree(
        output("eDP-1", [ws(1, [split], { fullscreen_mode: 1 })]),
        output("HDMI-1", [ws(2, [win("b")], { fullscreen_mode: 1 }), ws(3, [win("c", { fullscreen_mode: 1 })])]),
    ), "HDMI-1")

    assert.deepStrictEqual(result["eDP-1"].fullscreen, { id: video.id, global: false })
    assert.strictEqual(result["eDP-1"].visible, "1")
    assert.strictEqual(result["HDMI-1"].fullscreen, null)
})

test("tela cheia global vale para todos os monitores", () => {
    const game = win("jogo", { fullscreen_mode: 2 })
    const result = derive(tree(output("eDP-1", [ws(1, [game])]), output("HDMI-1", [ws(2, [win("b")])])), "HDMI-1")

    assert.deepStrictEqual(result["HDMI-1"].fullscreen, { id: game.id, global: true })
})

test("monitores e foco vêm do i3", () => {
    const outputs = tree(output("eDP-1", [ws(1, [win("a")])]), output("HDMI-1", [ws(2, [win("b", { focused: true })])]))
    assert.deepStrictEqual(outputNames(outputs), ["eDP-1", "HDMI-1"])
    const result = derive(outputs, "HDMI-1")
    assert.strictEqual(result["eDP-1"].focused, false)
    assert.strictEqual(result["HDMI-1"].focused, true)
})

test("principal: HDMI se ligado, senão a tela interna", () => {
    assert.strictEqual(primaryOutput(["eDP-1", "HDMI-1"]), "HDMI-1")
    assert.strictEqual(primaryOutput(["DP-1", "eDP-1"]), "eDP-1")
    assert.strictEqual(primaryOutput(["DP-1"]), "DP-1")
    assert.strictEqual(primaryOutput([]), "")
})

test("clique troca no monitor da barra sem voltar ao anterior", () => {
    assert.strictEqual(switchCommand("eDP-1", { num: 3, name: "3" }),
        "focus output eDP-1; workspace --no-auto-back-and-forth number 3")
    assert.strictEqual(switchCommand("eDP-1", { num: -1, name: "notas" }),
        'focus output eDP-1; workspace --no-auto-back-and-forth "notas"')
})
