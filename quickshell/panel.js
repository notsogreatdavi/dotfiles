// Cálculos compartilhados pela barra.
// Carregado pelo QML e pelo node (tests/panel.test.js): sem dependências de nenhum dos dois.

// passo de 5% que não passa de 100% nem derruba um volume já acima disso
function volumeStep(volume, direction) {
    return Math.max(0, Math.min(Math.max(1, volume), volume + direction * 0.05))
}

// glifo da bateria: carregando, ou em degraus de 10%
function batteryIcon(percent, charging) {
    var step = Math.floor(percent / 10)
    if (charging) return 0xF0084
    return step >= 10 ? 0xF0079 : step < 1 ? 0xF008E : 0xF0079 + step
}

if (typeof module !== "undefined") module.exports = { volumeStep, batteryIcon }
