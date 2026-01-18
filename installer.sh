#!/bin/bash

# --- KONFIGURATION ---
REPO_URL="https://github.com/diggerwf/installer.git"
BRANCH="beta-1"
START_FILE="start.sh" # Beachte: Unter Linux/macOS enden Skripte meist auf .sh
# ---------------------

echo "==========================================="
echo "      Projekt-Installer & Updater (Unix)"
echo "==========================================="

# [1/4] Ordner-Auswahl
echo "[1/4] Ordner-Auswahl..."

# Prüfen, ob wir auf macOS (Darwin) oder Linux sind, um den richtigen Dialog zu wählen
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS AppleScript Dialog
    TARGET_DIR=$(osascript -e 'POSIX path of (choose folder with prompt "Zielordner wählen")' 2>/dev/null)
else
    # Linux (versucht zenity, kdialog oder fällt auf Texteingabe zurück)
    if command -v zenity >/dev/null; then
        TARGET_DIR=$(zenity --file-selection --directory --title="Zielordner wählen")
    elif command -v kdialog >/dev/null; then
        TARGET_DIR=$(kdialog --getexistingdirectory)
    else
        echo "Kein grafischer Dialog verfügbar."
        read -p "Bitte Pfad manuell eingeben: " TARGET_DIR
    fi
fi

# Falls abgebrochen wurde
if [ -z "$TARGET_DIR" ]; then
    echo "[!] Abbruch: Kein Ordner gewählt."
    exit 1
fi

echo "[+] Gewählter Pfad: $TARGET_DIR"
cd "$TARGET_DIR" || { echo "[!] FEHLER: Konnte nicht in den Ordner wechseln."; exit 1; }

# [2/4] Prüfe Git-Status
echo "[2/4] Prüfe Git-Status..."
if ! command -v git &> /dev/null; then
    echo "[!] Git nicht gefunden."
    echo "Bitte installiere Git über deinen Paketmanager (z.B. brew install git oder sudo apt install git)."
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
    # Prüfen ob Verzeichnis leer ist
    if [ "$(ls -A)" ]; then
        # Nicht leer
        DIR_NAME=$(basename "$REPO_URL" .git)
        echo "[!] Ordner nicht leer. Klone in: $DIR_NAME"
        git clone -b "$BRANCH" "$REPO_URL" "$DIR_NAME"
        cd "$DIR_NAME" 2>/dev/null || exit
    else
        # Leer
        echo "[+] Klone direkt in Zielverzeichnis..."
        git clone -b "$BRANCH" "$REPO_URL" .
    fi
fi

# [4/4] Start-Check
echo "[4/4] Start-Check..."
echo "[i] Pfad: $(pwd)"

if [ -f "$START_FILE" ]; then
    echo "[+] Starte $START_FILE..."
    echo "-------------------------------------------"
    chmod +x "$START_FILE" # Sicherstellen, dass die Datei ausführbar ist
    ./"$START_FILE"
    echo "-------------------------------------------"
    echo "Programm beendet."
else
    echo -e "\n[!] FEHLER: '$START_FILE' wurde nicht gefunden."
    echo "[i] Inhalt von $(pwd):"
    ls -1
    echo -e "\nDrücke Enter zum Beenden..."
    read
    exit 1
fi
