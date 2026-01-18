#!/bin/bash

# --- KONFIGURATION ---
REPO_URL="https://github.com/diggerwf/installer.git"
BRANCH="beta-1"
START_FILE="start.sh"
# ---------------------

echo "==========================================="
echo "      Projekt-Installer (Unix)"
echo "==========================================="

# [1/4] Ordner-Auswahl
echo "[1/4] Ordner-Auswahl..."

if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS Dialog
    TARGET_DIR=$(osascript -e 'POSIX path of (choose folder with prompt "Zielordner wählen")' 2>/dev/null)
else
    # Linux Dialoge
    if command -v zenity >/dev/null; then
        TARGET_DIR=$(zenity --file-selection --directory --title="Zielordner wählen oder erstellen")
    elif command -v kdialog >/dev/null; then
        TARGET_DIR=$(kdialog --getexistingdirectory)
    else
        echo "Kein grafischer Dialog verfügbar."
        read -p "Bitte Pfad manuell eingeben: " TARGET_DIR
    fi
fi

# Abbruch falls leer
if [ -z "$TARGET_DIR" ]; then
    echo "[!] Abbruch: Kein Ordner gewählt."
    exit 1
fi

# Ordner erstellen falls er nicht existiert
if [ ! -d "$TARGET_DIR" ]; then
    echo "[+] Erstelle Verzeichnis: $TARGET_DIR"
    mkdir -p "$TARGET_DIR"
fi

echo "[+] Wechsel in: $TARGET_DIR"
cd "$TARGET_DIR" || { echo "[!] FEHLER: Wechsel fehlgeschlagen."; exit 1; }

# [2/4] Prüfe Git
echo "[2/4] Prüfe Git-Status..."
if ! command -v git &> /dev/null; then
    echo "[!] Git nicht gefunden."
    echo "[i] Bitte Git installieren (z.B. sudo apt install git oder brew install git)."
    exit 1
fi

# [3/4] Projekt-Verarbeitung
echo "[3/4] Projekt-Verarbeitung..."

if [ -d ".git" ]; then
    echo "[+] Update-Modus: Synchronisiere..."
    git remote set-url origin "$REPO_URL"
    git fetch origin "$BRANCH"
    
    LOCAL_HASH=$(git rev-parse HEAD)
    REMOTE_HASH=$(git rev-parse "origin/$BRANCH")
    
    if [ "$LOCAL_HASH" == "$REMOTE_HASH" ]; then
        echo "[+] Status: Alles aktuell."
    else
        echo "[+] Status: Update wird heruntergeladen..."
        git pull origin "$BRANCH"
    fi
else
    echo "[+] Installations-Modus..."
    if [ "$(ls -A)" ]; then
        DIR_NAME=$(basename "$REPO_URL" .git)
        echo "[!] Ordner nicht leer. Klone in: $DIR_NAME"
        git clone -b "$BRANCH" "$REPO_URL" "$DIR_NAME"
        cd "$DIR_NAME" || exit 1
    else
        echo "[+] Klone direkt in Zielverzeichnis..."
        git clone -b "$BRANCH" "$REPO_URL" .
    fi
fi

# [4/4] Start-Check
echo "[4/4] Start-Check..."
if [ -f "$START_FILE" ]; then
    echo "[+] Starte $START_FILE..."
    chmod +x "$START_FILE"
    echo "-------------------------------------------"
    ./"$START_FILE"
    echo "-------------------------------------------"
    echo "Programm beendet."
else
    echo -e "\n[!] FEHLER: '$START_FILE' nicht gefunden."
    ls -F
    read -p "Drücke Enter zum Beenden..."
    exit 1
fi
