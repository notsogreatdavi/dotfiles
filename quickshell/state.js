// Deriva do get_tree do i3 o que cada barra mostra e onde há tela cheia.
// Carregado pelo QML e pelo node (tests/state.test.js): sem dependências de nenhum dos dois.

// Workspaces sempre visíveis, mesmo sem existir
var PERSISTENT = 5
// título das janelas transparentes que seguram o painel aberto, uma por monitor
var OVERLAY = "stratus-panel "

function children(node) {
    return (node.nodes || []).concat(node.floating_nodes || [])
}

// as janelas do próprio shell não contam como janela nem dão título à barra
function isOverlay(node) {
    if ((node.name || "").indexOf(OVERLAY) === 0) return true
    return node.type === "floating_con" && children(node).length > 0 && children(node).every(isOverlay)
}

function windows(node) {
    return children(node).filter(function (child) { return !isOverlay(child) })
}

function hasFocus(node) {
    return node.focused === true || children(node).some(hasFocus)
}

// o array "focus" de cada nó lista os filhos do mais recente para o mais antigo
function focusedLeaf(node) {
    var shown = windows(node)
    var next = (node.focus || [])
        .map(function (id) { return shown.find(function (child) { return child.id === id }) })
        .find(Boolean)
    return next ? focusedLeaf(next) : node
}

// o workspace também tem fullscreen_mode: só contam os containers dentro dele
function fullscreenIn(node) {
    var found = null
    windows(node).some(function (child) {
        found = child.fullscreen_mode ? { id: child.id, global: child.fullscreen_mode === 2 } : fullscreenIn(child)
        return !!found
    })
    return found
}

function workspaceState(workspace, visible) {
    if (hasFocus(workspace)) return "ativo"
    if (workspace.urgent) return "urgente"
    if (visible) return "visivel"
    return windows(workspace).length > 0 ? "ocupado" : "vazio"
}

// monitores que o i3 usa: em espelho ele descarta o clone, que o Qt continua listando
function outputNames(tree) {
    return tree.nodes.map(function (output) { return output.name }).filter(function (name) { return name !== "__i3" })
}

// Os vazios não têm dono no i3: ficam no mesmo monitor que a polybar escolhia
function primaryOutput(names) {
    return names.find(function (name) { return name.indexOf("HDMI") === 0 })
        || names.find(function (name) { return name.indexOf("eDP") === 0 })
        || names[0] || ""
}

// workspaces sem número (num -1) vão para o fim
function order(workspace) {
    return workspace.num < 0 ? Infinity : workspace.num
}

function derive(tree, primary) {
    var outputs = {}
    var existing = []

    tree.nodes.filter(function (output) { return output.name !== "__i3" }).forEach(function (output) {
        var content = output.nodes.find(function (node) { return node.type === "con" && node.name === "content" })
        var entry = { workspaces: [], title: "", visible: "", fullscreen: null, focused: hasFocus(output) }

        content.nodes.forEach(function (workspace) {
            var visible = workspace.id === content.focus[0]
            existing.push(workspace.num)
            entry.workspaces.push({ num: workspace.num, name: workspace.name, state: workspaceState(workspace, visible) })
            if (!visible) return
            var leaf = focusedLeaf(workspace)
            entry.title = leaf.window ? leaf.name || "" : ""
            entry.visible = workspace.name
            entry.fullscreen = fullscreenIn(workspace)
        })
        outputs[output.name] = entry
    })

    // a tela cheia global cobre todos os monitores
    var global = Object.keys(outputs)
        .map(function (name) { return outputs[name].fullscreen })
        .find(function (full) { return full && full.global })
    if (global) Object.keys(outputs).forEach(function (name) { outputs[name].fullscreen = global })

    if (outputs[primary]) {
        for (var num = 1; num <= PERSISTENT; num++) {
            if (existing.indexOf(num) < 0)
                outputs[primary].workspaces.push({ num: num, name: String(num), state: "vazio" })
        }
    }
    Object.keys(outputs).forEach(function (name) {
        outputs[name].workspaces.sort(function (a, b) { return order(a) - order(b) })
    })
    return outputs
}

// "focus output" faz um workspace vazio nascer no monitor da barra clicada
function switchCommand(output, workspace) {
    var target = workspace.num < 0 ? '"' + workspace.name + '"' : "number " + workspace.num
    return "focus output " + output + "; workspace --no-auto-back-and-forth " + target
}

if (typeof module !== "undefined") module.exports = { derive, outputNames, primaryOutput, switchCommand }
