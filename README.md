# Chaîne CI/CD : Git → Jenkins → Docker → Kubernetes, avec Prometheus et Grafana

## Comment ça marche (à expliquer au prof)

1. Tu modifies le code et tu fais `git push`.
2. Jenkins interroge GitHub toutes les 2 minutes et voit le changement.
3. Il lance les tests, construit l'image Docker et l'envoie dans un registre local.
4. Il déploie la nouvelle image dans Kubernetes (k3s), puis vérifie que l'application répond.
5. Prometheus collecte les métriques (VM, conteneurs, application, Jenkins) et Grafana les affiche.

| Fichier | Rôle |
|---|---|
| `Vagrantfile` | La VM Ubuntu (6 Go de RAM, IP 192.168.56.20) |
| `scripts/provision.sh` | Installe tout dans la VM |
| `app/` | Application todo-list Node.js (d'après dockersamples), avec `/health` et `/metrics` |
| `Jenkinsfile` | Les étapes du pipeline |
| `jenkins/Dockerfile` | Jenkins avec docker, kubectl et les plugins |
| `k8s/app.yaml` | Déploiement de l'application |
| `monitoring/` | Prometheus, node-exporter, Grafana et le tableau de bord |

Kubernetes est ici **k3s**, une distribution légère. Si ton prof impose Minikube, il faut adapter.

## Étape 1 : démarrer la VM (PowerShell)

Il faut VirtualBox, Vagrant et Git (`git --version` pour vérifier).

```powershell
cd C:\Users\user\vagrant-test01
vagrant halt                 # arrête l'ancienne VM pour libérer la mémoire
cd jenkins-k8s
vagrant up                   # long la première fois (téléchargements)
```

À la fin, le script affiche le **mot de passe initial Jenkins** : copie-le.
Si une erreur de réseau ou de délai apparaît, relance avec `vagrant provision`.

## Étape 2 : envoyer le code sur GitHub

Sur github.com, crée un dépôt **public et vide** nommé `todo-cicd`. Puis, dans `jenkins-k8s` :

```powershell
git init
git add .
git commit -m "Chaine CI/CD Jenkins, Kubernetes, Prometheus, Grafana"
git branch -M main
git remote add origin https://github.com/TON_COMPTE/todo-cicd.git
git push -u origin main
```

Si Git demande qui tu es : `git config --global user.name "Ton nom"` et `git config --global user.email "ton@email"`.

## Étape 3 : configurer Jenkins (une seule fois)

1. Ouvre http://192.168.56.20:8080 et colle le mot de passe.
2. Choisis **Install suggested plugins**, puis crée ton compte administrateur.
3. **New Item** → nom `todo-app` → type **Pipeline** → OK.
4. Section Pipeline → Definition : **Pipeline script from SCM** → SCM : **Git**.
5. Repository URL : l'adresse de ton dépôt. Branch : `*/main`. Script Path : `Jenkinsfile`.
6. **Save**, puis **Build Now**. Ce premier lancement manuel active la surveillance automatique de Git.

L'application est ensuite sur http://192.168.56.20:30080.

## Étape 4 : démontrer la mise à jour automatique

Dans `app/src/static/js/app.js`, remplace le texte `Add Item` par `Ajouter`, puis :

```powershell
git add .
git commit -m "Bouton en francais"
git push
```

Sans toucher à Jenkins, un build démarre dans les 2 minutes. Recharge la page avec **Ctrl+F5**.

## Étape 5 : l'observabilité

- Prometheus : http://192.168.56.20:30090/targets → les cibles doivent être **UP**.
- Grafana : http://192.168.56.20:30030 (`admin` / `admin`, change le mot de passe) → **Dashboards** → *CI/CD - Infrastructure et application*.

Ajoute quelques tâches dans l'application pour voir les courbes bouger.

## Dépannage

| Problème | Quoi faire |
|---|---|
| Voir l'état de Kubernetes | `vagrant ssh` puis `kubectl get pods -A` |
| Jenkins ne répond pas | `vagrant ssh` puis `docker logs --tail 50 jenkins` |
| Retrouver le mot de passe | `vagrant ssh -c "docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword"` |
| Cible `jenkins` en erreur 403 | Jenkins → Manage Jenkins → System → Prometheus → décocher l'authentification de l'adresse des métriques (acceptable sur cette VM privée seulement) |
| Cible `todo-app` DOWN | Normal tant que le premier pipeline n'a pas réussi |
| Éteindre / rallumer | `vagrant halt` / `vagrant up` |
