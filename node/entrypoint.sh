#!/bin/sh
set -e
echo "En attente de la clé publique du contrôleur..."
while [ ! -f /keys/id_ed25519.pub ]; do sleep 1; done
install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
install -m 600 -o ansible -g ansible /keys/id_ed25519.pub /home/ansible/.ssh/authorized_keys
mkdir -p /run/sshd
exec /usr/sbin/sshd -D -e
