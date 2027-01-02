// Os quatro layouts de monitor, no painel de controle e no cartão de monitores
Segmented {
    options: Object.keys(Displays.labels).map(id => ({ id: id, label: Displays.labels[id] }))
    value: Displays.mode
    disabled: Object.keys(Displays.labels).filter(id => !Displays.available(id))
}
