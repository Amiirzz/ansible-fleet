# Ansible Fleet

Un petit projet DevOps pour apprendre à créer, configurer et tester des serveurs
automatiquement, avec **Terraform**, **Ansible**, **Docker** et **GitHub Actions**.

- **Terraform** crée les machines, le réseau et les clés partagées.
- **Ansible** les configure en SSH : outils de base, nginx, site web.
- **GitHub Actions** vérifie et redéploie tout à chaque push.

Je ne touche jamais aux serveurs à la main. Les machines sont des conteneurs
Docker, donc tout tourne gratuitement sur mon PC Windows.

```
                       http://localhost:8080
                                 │
                                 ▼
 control  ── SSH ──►  lb (load balancer nginx)
 (Ansible)                 │            │
    │                      ▼            ▼
    └────── SSH ──►      web1         web2
                    localhost:8081  localhost:8082
```

## Le lancer

Il faut **Docker Desktop** et **Terraform** (`winget install Hashicorp.Terraform`).
Dans PowerShell, à la racine du projet :

```powershell
# 1. Créer les machines
terraform -chdir=terraform init
terraform -chdir=terraform apply

# 2. Les configurer
docker exec control ansible-playbook site.yml
```

Ensuite, j'ouvre http://localhost:8080 et je recharge la page : le nom du serveur change.

Pour tout supprimer : `terraform -chdir=terraform destroy`

## Le tester

```powershell
docker exec control sh /tests/run_tests.sh
```

Le script vérifie 5 choses :

1. les fichiers Ansible n'ont pas d'erreur de syntaxe ;
2. Ansible arrive à joindre tous les serveurs ;
3. la configuration passe sans erreur ;
4. si je la relance, **rien ne change** (c'est l'idempotence) ;
5. les sites répondent et le load balancer utilise tous les serveurs web.

## Deux démonstrations

**Une panne.** J'arrête web1, le site répond toujours grâce à web2 :

```powershell
docker stop web1      # http://localhost:8080 marche encore
docker start web1
```

**Un serveur de plus.** Terraform crée web3 et l'ajoute à l'inventaire, puis Ansible
l'installe et l'ajoute au load balancer :

```powershell
terraform -chdir=terraform apply -var "web_count=3"
docker exec control ansible-playbook site.yml
```

## Mes choix

- **L'inventaire Ansible est généré par Terraform.** Les adresses ne sont écrites
  qu'à un seul endroit.
- **La clé SSH privée reste sur `control`.** Les serveurs ne reçoivent que la clé
  publique. Les connexions par mot de passe et en root sont interdites.
- **Les ports sont ouverts sur `127.0.0.1` seulement**, pas sur le réseau Wi-Fi.
- **`nginx -t` est lancé à chaque passage.** Une configuration cassée est donc
  toujours signalée, et nginx n'est rechargé que si elle est valide.
- **Les images sont construites avec `docker build`**, parce que le provider Docker
  de Terraform ne sait pas le faire avec le stockage containerd de Docker.

## Organisation

```
terraform/           création des machines et de l'inventaire
ansible/             playbooks et rôles (common, web, nginx)
control/, node/      images Docker
tests/               tests de bout en bout
.github/workflows/   vérifications automatiques
```

## Images

![Page de web1](captures/03_web1.png)
![Page de web2](captures/04_web2.png)

## Limites

C'est un projet d'apprentissage, pas une installation de production :

- je ne vérifie pas l'identité des serveurs SSH, parce que les conteneurs sont
  recréés souvent ;
- nginx est lancé avec la commande `service`, car les conteneurs n'ont pas de
  `systemd` ;
- l'état de Terraform reste sur mon PC. En équipe, il serait partagé et verrouillé ;
- il n'y a pas de HTTPS.
