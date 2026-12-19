# linux

Follow the [shared installation guide](../../README.md) with `HOST=linux`
and Home Manager profile `joonas@linux`. This machine uses the AMD GPU module
and mounts disks labelled `DATA` and `Barracuda`. Check these settings before
reusing the configuration on different hardware.

## Audio

See the [desktop audio module](../modules/desktop-audio/README.md) for
Genelec and SteelSeries setup, output selection, EQ shortcuts and vinyl.

## GNOME desktop

The `linux` host uses GNOME on Wayland with GDM and automatic login. Its Home
Manager profile configures an Ubuntu-inspired dark desktop with Yaru themes,
icons and cursors, Ubuntu fonts, a purple wallpaper, the GNOME top bar, and an
always-visible left dock (Dash to Dock). It includes tray icons (including
Nextcloud) and **Ctrl+Alt+T** for GNOME Console. New terminals use Zsh with
Oh My Zsh, Powerlevel10k, suggestions, syntax highlighting, and history search
with the arrow keys.

When changing desktop environments, run the following from the repository root,
then reboot when ready:

```bash
sudo nixos-rebuild boot --flake path:.#linux
task home HOST=linux
```

## SSH and keyring

GNOME uses the GCR SSH agent and GNOME Keyring. The agent socket is
`$XDG_RUNTIME_DIR/gcr/ssh`; inherited SSH-forwarded sockets are preserved.
The `linux` Home Manager profile selects the existing `.sshkey` identity and
links its public key under the matching `.sshkey.pub` name so GCR can discover
it automatically. Private keys remain in `~/.ssh`, outside the Nix store.

Automatic login cannot unlock a password-protected login keyring by itself.
Unlock it when prompted on first use; SSH key passphrases can be remembered in
the keyring. **Passwords and Keys** (Seahorse) manages the keyring.

After logging into GNOME, check `echo "$SSH_AUTH_SOCK"`, `ssh-add -l`, and
`systemctl --user status gcr-ssh-agent.socket gcr-ssh-agent.service`.
