# Ansible Fleet

J'ai fait ce projet pour apprendre **Ansible**.

L'idée : une machine « chef » (`control`) configure toute seule deux serveurs
(`web1` et `web2`). Elle s'y connecte en SSH, installe ce qu'il faut, puis met en
ligne un petit site web avec nginx. Je ne touche jamais aux serveurs à la main.

Les trois machines sont des conteneurs Docker. Comme ça, tout tourne sur mon PC
Windows.

```
              SSH
 control  ─────────►  web1  →  http://localhost:8081
 (Ansible) ────────►  web2  →  http://localhost:8082
```

## Ce que fait Ansible

1. Il installe quelques outils de base et crée un utilisateur.
2. Il installe nginx.
3. Il crée une page web différente pour chaque serveur (avec son nom et son IP).
4. Il redémarre nginx seulement si la configuration a changé.

Côté sécurité : la connexion SSH se fait avec une clé, pas avec un mot de passe,
et la connexion en root est interdite.

## Le lancer

Il faut juste **Docker Desktop**. Dans PowerShell :

```powershell
cd ansible-fleet
docker compose up -d --build                           # démarre les 3 machines
docker compose exec control ansible all -m ping        # vérifie la connexion
docker compose exec control ansible-playbook site.yml  # lance la configuration
```

Ensuite, j'ouvre http://localhost:8081 et http://localhost:8082.

Pour tout arrêter : `docker compose down -v`

## Le tester

```powershell
docker compose exec control sh /tests/run_tests.sh
```

Le script vérifie 5 choses :

1. les fichiers Ansible n'ont pas d'erreur de syntaxe ;
2. Ansible arrive à joindre les deux serveurs ;
3. la configuration passe sans erreur ;
4. si je la relance, **rien ne change** (c'est ce qu'on appelle l'idempotence) ;
5. les deux sites répondent bien.

Chez moi : **5 tests sur 5 réussis, en environ 1 minute**.

## En images

Les deux serveurs répondent :

![Ping Ansible](captures/01_ping.png)

La configuration passe sans erreur :

![Résultat du déploiement](captures/02_deploiement_recap.png)

Chaque serveur affiche sa propre page :

![Page de web1](captures/03_web1.png)
![Page de web2](captures/04_web2.png)

## Ce qui reste simple

C'est un projet d'apprentissage, pas une installation de production :

- je ne vérifie pas l'identité des serveurs SSH, parce que les conteneurs sont
  recréés souvent ;
- nginx est lancé avec la commande `service`, car les conteneurs n'ont pas de
  `systemd`.
