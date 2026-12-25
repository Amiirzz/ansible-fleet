#!/bin/sh
set -e
if [ ! -f /keys/id_ed25519 ]; then
  ssh-keygen -t ed25519 -N "" -f /keys/id_ed25519 -C "ansible-control"
fi
chmod 600 /keys/id_ed25519
cp /keys/id_ed25519.pub /keys-public/id_ed25519.pub
exec "$@"
