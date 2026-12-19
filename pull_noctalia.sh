#!/bin/bash

rm -rf noctalia
mkdir -p noctalia

cp ~/.config/noctalia/config.toml ./noctalia/
cp -r ~/.config/noctalia/palettes ./noctalia/

# ~/.local/state/noctalia/ (settings.toml della GUI, plugin) non viene copiata:
# è legata alla macchina; le modifiche da tenere vanno riportate in config.toml

# Plugin locali (path source "local"), es. il fork fabri/clock
cp -r ~/.config/noctalia/local-plugins ./noctalia/
