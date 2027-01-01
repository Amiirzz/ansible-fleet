#!/bin/sh
set -e
echo "En attente de la clé publique du contrôleur..."
while [ ! -s /keys-public/id_ed25519.pub ]; do sleep 1; done
install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
install -m 600 -o ansible -g ansible /keys-public/id_ed25519.pub /home/ansible/.ssh/authorized_keys

if command -v nginx > /dev/null; then
  service nginx start || echo "nginx n'a pas démarré : relancer le playbook"
fi

mkdir -p /run/sshd
exec /usr/sbin/sshd -D -e
