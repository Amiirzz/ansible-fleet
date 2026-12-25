#!/bin/sh
set -e
cd /ansible

echo "== 1/5 Vérification de la syntaxe des playbooks"
ansible-playbook --syntax-check site.yml check.yml

echo "== 2/5 Connexion SSH à toutes les machines (ping Ansible)"
i=1
until ansible all -m ping; do
  if [ "$i" -ge 10 ]; then
    echo "ÉCHEC : serveurs injoignables en SSH"; exit 1
  fi
  echo "Serveurs pas encore prêts, nouvel essai dans 3 s ($i/10)..."
  i=$((i + 1)); sleep 3
done

echo "== 3/5 Premier déploiement"
ansible-playbook site.yml

echo "== 4/5 Idempotence : un 2e passage ne doit rien changer"
if ! ansible-playbook site.yml > /tmp/run2.log 2>&1; then
  cat /tmp/run2.log; echo "ÉCHEC : le 2e passage a planté"; exit 1
fi
cat /tmp/run2.log
if grep -Eq "changed=[1-9]|failed=[1-9]|unreachable=[1-9]" /tmp/run2.log; then
  echo "ÉCHEC : le 2e passage a modifié quelque chose"; exit 1
fi
echo "OK : changed=0 sur toutes les machines"

echo "== 5/5 Les sites et le load balancer répondent"
ansible-playbook check.yml

echo "TOUS LES TESTS SONT OK"
