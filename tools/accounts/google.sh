# The window to sign in to Google (googlesignin.py), and the buttons of Mail and Calendar for online accounts.
# For tools/accounts-test.sh: the browser is a script that says yes at the pretend Google.
bad=0
ok() { echo "ok   $1"; }
no() { echo "FAIL $1: $2"; bad=1; }
mkdir -p ~/.local/share/applications ~/.config
cat > /tmp/browser <<'B'
#!/bin/sh
echo "$1" >> /tmp/asked
xdg-open "$(python3 -c 'import sys, urllib.request; print(urllib.request.urlopen(sys.argv[1]).read().decode())' "$1")"
B
chmod +x /tmp/browser
printf '[Desktop Entry]\nType=Application\nName=Pretend browser\nExec=/tmp/browser %%u\nMimeType=x-scheme-handler/https;\n' > ~/.local/share/applications/pretend.desktop
printf '[Default Applications]\nx-scheme-handler/https=pretend.desktop\n' > ~/.config/mimeapps.list
sign_in() {   # sign_in <keys> [account]: the window, and these keys in it
    timeout 40 python3 /src/apps/settings/googlesignin.py $2 > /tmp/said 2>/tmp/window & window=$!
    while sleep 2; kill -0 $window 2>/dev/null; do [ -z "$SHOT" ] || grim "$SHOT/google.png"; wtype -k "$1"; done      # as soon as it is there
    wait $window; code=$?
}
sign_in Escape
[ $code = 3 ] && ok "closing the window is no mistake" || no "closing the window" "$code $(cat /tmp/said /tmp/window)"
sign_in Return
path=$(cat /tmp/said)
[ $code = 0 ] && case "$path" in /org/gnome/OnlineAccounts/Accounts/*) true ;; *) false ;; esac && ok "signed in through the browser" || no "signing in" "$code $path $(tail -5 /tmp/window)"
grep -q "code_challenge" /tmp/asked && ok "only this program can use Google's answer (PKCE)" || no "PKCE" "$(cat /tmp/asked)"
of() { gdbus call --session -d org.gnome.OnlineAccounts -o "$path" -m "$@" 2>&1; }
case "$(of org.freedesktop.DBus.Properties.GetAll org.gnome.OnlineAccounts.Mail)" in *imap.gmail.com*) ok "it has mail" ;; *) no "mail" "$(of org.freedesktop.DBus.Properties.GetAll org.gnome.OnlineAccounts.Mail)" ;; esac
case "$(of org.freedesktop.DBus.Properties.GetAll org.gnome.OnlineAccounts.Calendar)" in *Uri*google*) ok "… and a calendar" ;; *) no "calendar" "$(of org.freedesktop.DBus.Properties.GetAll org.gnome.OnlineAccounts.Calendar)" ;; esac
sign_in Return "$(basename "$path")"
[ $code = 0 ] && ok "signed in again" || no "signing in again" "$code $(cat /tmp/said) $(tail -5 /tmp/window)"
python3 - <<'P' && ok "Settings: only its mail and calendar are used" || no "files and contacts" ""
import sys
sys.path[:0] = ["/src/apps/settings", "/src/apps/common"]
from PySide6.QtCore import QCoreApplication
app = QCoreApplication([])
import accounts
a = accounts.Accounts(); a.refresh()
g = a._list[0]; assert g["kind"] == "google" and g["mail"] and g["calendar"] and g["service"] == "Google", g
a._only_mail_and_calendar(g["parts"][0]["path"])
have = a._call("/org/gnome/OnlineAccounts", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects")[0][g["parts"][0]["path"]]["org.gnome.OnlineAccounts.Account"]
assert have["FilesDisabled"] and have["ContactsDisabled"] and not have["MailDisabled"], have
P
grep -rq pretend-token ~/ 2>/dev/null && no "the token" "is in a file" || ok "the tokens are only in the keyring"

python3 /src/session/lychee-gnome-settings --register
opened() { for _ in $(seq 40); do pgrep -f "settings.py$1" >/dev/null && { pkill -f settings.py; sleep 1; return 0; }; sleep 0.2; done; return 1; }
gdbus call --session -d org.gnome.Settings -o /org/gnome/Settings -m org.gtk.Actions.Activate launch-panel "[<('online-accounts', [<'add'>, <'google'>])>]" "{}" >/dev/null
opened " --accounts" && ok "the button in Mail opens the page" || no "the button in Mail" "$(cat /tmp/errors)"
gdbus call --session -d org.gnome.Settings -o /org/gnome/Settings -m org.freedesktop.Application.ActivateAction launch-panel "[<('online-accounts', @av [])>]" "{}" >/dev/null
opened " --accounts" && ok "so does the notice that an account wants a password" || no "the notice" ""
gdbus call --session -d org.gnome.Settings -o /org/gnome/Settings -m org.gtk.Actions.Activate launch-panel "[<('; rm -rf', [<''>])>]" "{}" >/dev/null
opened "$" && ok "an unknown page opens Settings" || no "an unknown page" ""
sleep 6; pgrep -f lychee-gnome-settings >/dev/null && no "it stops again" "still there" || ok "and the program in between stops again"
exit $bad
