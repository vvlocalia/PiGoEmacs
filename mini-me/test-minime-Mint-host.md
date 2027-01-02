# test

<img src="../screenshots/mini-me-prompt.png" alt="premier prompt" width="800">

*premier prompt*

<img src="../screenshots/mini-me-qw4-response.png" alt="réponse avec boutons radio" width="800">

*réponse avec boutons radio*

- créé projet sans sbx : voir ci-dessous, problème install avec repo. N.B. : sbx demande de créer un compte docker.
- Essai avec Qwen4. Attention : llama doit être lancé au préalable et sur son port par défaut, avec un modèle dejà chargé
- Configuration guidée, avec choix des autorisations pour chaque commande passée par l'agent. 
- structure : chaque projet contient son propre dossier ```.mm```

```
~/Projects/minitest1$ tree -a -L 3
.
├── .mm
│   ├── agent.yaml
│   ├── desktop.json
│   ├── memory
│   ├── sessions
│   │   ├── 20270102-103014-5c2107be.json
│   │   └── 20270102-111918-ecb8e03f.json
│   └── traces
│       ├── 20270102-120452.408-minivv-0001.request.json
│       ├── 20270102-120452.408-minivv-0001.response-200.sse
...
├── sbxenv.yaml
└── transfert-vms -> /home/.../Documents/DEV/transfert-vms/
```

- prompt assez complexe, résultat impeccable et non verbeux.
# install

https://mini-me.org/p/20270101-mm-desktop-v1-10-0

# sbx troubleshooting (todo)

- tenté d'installer sbx sans docker engine : https://docs.docker.com/sandboxes-cli/install/

```
$ curl -fsSL https://get.docker.com | sudo REPO_ONLY=1 sh
[sudo] Mot de passe de vvgpadm :          
# Executing docker install script, commit: 8ad27bd3ac871feabe62f1d926c4067800c1732f
+ sh -c apt-get -qq update >/dev/null
+ sh -c DEBIAN_FRONTEND=noninteractive apt-get -y -qq install ca-certificates curl >/dev/null
+ sh -c install -m 0755 -d /etc/apt/keyrings
+ sh -c curl -fsSL "https://download.docker.com/linux/debian/gpg" -o /etc/apt/keyrings/docker.asc
+ sh -c chmod a+r /etc/apt/keyrings/docker.asc
+ sh -c echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable" > /etc/apt/sources.list.d/docker.list
+ sh -c apt-get -qq update >/dev/null

$ sudo apt install docker-sbx
Lecture des listes de paquets... Fait
Construction de l'arbre des dépendances... Fait
Lecture des informations d'état... Fait      
E: Impossible de trouver le paquet docker-sbx
```
