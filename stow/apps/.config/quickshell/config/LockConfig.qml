import QtQuick

// Lock screen.
QtObject {
    property bool enabled: true

    // PAM service used to check the password. Empty: the shell's own minimal
    // service in assets/pam/ (pam_unix only). The default uses this machine's
    // /etc/pam.d/swaylock, which NixOS configures with its PAM module paths.
    property string pamService: "swaylock"

    // Lock before the system sleeps (lid close, `systemctl suspend`, ...).
    property bool lockBeforeSleep: true
}
