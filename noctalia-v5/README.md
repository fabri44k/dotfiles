# Noctalia v5

Config per Noctalia v5 (C++ nativo, niente più Quickshell), convertita dalla vecchia config v4 in [../noctalia/](../noctalia/).

La v4 (`noctalia-shell` + `noctalia-qs`, config JSON) è fuori manutenzione. La v5 è un pacchetto separato (`noctalia`): non sostituisce la v4 da solo e la v5 ignora i JSON della v4.

## Installazione (Fedora)

```sh
sudo dnf install noctalia            # stabile (repo updates); noctalia-nightly sta su terra
mkdir -p ~/.config/noctalia/palettes
cp config.toml ~/.config/noctalia/config.toml
cp palettes/*.json ~/.config/noctalia/palettes/
noctalia config validate ~/.config/noctalia/config.toml
```

Se un valore di `config.toml` sembra ignorato, guarda `~/.local/state/noctalia/settings.toml`: lì finiscono le modifiche fatte dalla GUI, e vincono su questo file.

Plugin: `rylos/usb-manager` viene dalla sorgente `community`. Se non parte da solo, installalo da Settings → Plugins → Plugin Store.

## Modifiche a niri (`niri/config.kdl`)

Da fare solo quando passi alla v5: con la v4 queste righe non funzionano.

```kdl
// avvio
spawn-at-startup "noctalia"              // era: "qs" "-c" "noctalia-shell"

// binds
Ctrl+Alt+End    hotkey-overlay-title="Session Menu" { spawn-sh "noctalia msg panel-toggle session"; }
Ctrl+Alt+Delete hotkey-overlay-title="Lock the Screen (Noctalia)" { spawn-sh "noctalia msg session lock"; }

// sfondo sfocato nell'overview (serve [backdrop] enabled = true in config.toml)
layer-rule {
  match namespace="^noctalia-backdrop"
  place-within-backdrop true
}

// blur senza xray: i namespace della v5 sono cambiati, questo sostituisce
// la regola "^noctalia-(background|launcher-overlay|dock)-.*$" della v4
layer-rule {
  match namespace="^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd)$"
  background-effect {
    xray false
  }
}

// finestra Settings di Noctalia flottante
window-rule {
  match app-id="dev.noctalia.Noctalia"
  open-floating true
}
```

## Cose della v4 non riportate

- Plugin `timer` nella barra: in v5 `noctalia/timer` esiste solo come widget desktop.
- Scorciatoie del Control Center: al massimo 6, quindi mancano NightLight e NoctaliaPerformance (quest'ultima non esiste in v5).
- Il comando terminale del launcher (`alacritty -e`) non c'è più: per le app da terminale la v5 usa `$TERMINAL`, oppure cerca kitty o alacritty da sola.
- Durate delle notifiche per urgenza e soglie del monitor di sistema: lasciati i default v5.
