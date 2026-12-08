# Notes App: Complete DevOps Guide (what to do and how)

Final pipeline:

    your code -> GitHub -> GitHub Actions (test, SonarCloud, Trivy, build)
              -> Docker Hub -> server (Terraform + Ansible) -> Grafana monitoring

Do the phases IN ORDER. Move on only when the current phase works.

## Tools to install first
| Tool | Used for | Check |
|---|---|---|
| Git | version control | `git --version` |
| Node 22 | run app/tests locally | `node -v` |
| Docker Desktop | containers | `docker --version` |
| AWS CLI | talk to AWS (Phase 4) | `aws --version` |
| Terraform | create server (Phase 4) | `terraform -v` |
| Ansible | configure server (Phase 4) | `ansible --version` (on Windows use WSL) |

Accounts (all free): GitHub, Docker Hub, SonarCloud, AWS.

## What each folder/file does
| Path | Purpose |
|---|---|
| `backend/Dockerfile`, `frontend/Dockerfile` | build container images |
| `frontend/nginx.conf` | serves React and forwards /api and /socket.io to backend |
| `docker-compose.yml` | run app + MongoDB on your PC |
| `docker-compose.prod.yml` | run from Docker Hub images on the server |
| `.github/workflows/ci.yml` | the CI pipeline |
| `sonar-project.properties` | SonarCloud settings |
| `terraform/` | creates the AWS server |
| `ansible/` | installs Docker + deploys app on the server |
| `monitoring/` | Prometheus, Grafana, Loki, alerts |
| `k8s/`, `argocd/` | optional Kubernetes deploy (Phase 7) |

---

## PHASE 1: Run locally with Docker  (stage: build)
1. Unzip the project, open a terminal inside the folder.
2. Create the settings file:
       cp .env.example .env        (Windows: copy .env.example .env)
3. Edit `.env`: copy values from your old backend `.env` (JWT_SECRET, Cloudinary, email, Google).
   Set `FRONTEND_ORIGINS=http://localhost` and `FRONTEND_URL=http://localhost`.
4. Run: `docker compose up --build`
5. Open http://localhost. Register, create a note. Works = Phase 1 done.
   Stop with Ctrl+C, then `docker compose down`.

## PHASE 2: Push to GitHub  (stage: source control)
1. On github.com create an EMPTY repo (no README).
2. In the project folder:
       git init
       git add .
       git commit -m "Add DevOps setup"
       git branch -M main
       git remote add origin https://github.com/YOURUSER/YOURREPO.git
       git push -u origin main
       git checkout -b develop && git push -u origin develop
3. Check on GitHub that `.env` is NOT there (it is git-ignored). If it is, delete it and rotate your secrets.
4. From now on: work on a branch, open a Pull Request into `develop`, merge, then `develop` into `main`.

## PHASE 3: CI pipeline  (stages: test, quality, security, package)
### 3a. Docker Hub
1. hub.docker.com > Account Settings > Security > New Access Token (Read & Write). Copy it.
### 3b. SonarCloud
1. sonarcloud.io > Log in with GitHub > + > Analyze new project > pick your repo.
2. Choose "With GitHub Actions". Note: organization key, project key, token.
3. Edit `sonar-project.properties`:
       sonar.organization=YOUR_SONARCLOUD_ORG_KEY
       sonar.projectKey=YOUR_SONARCLOUD_PROJECT_KEY
4. SonarCloud > project > Administration > Analysis Method > turn OFF "Automatic Analysis".
### 3c. GitHub secrets
Repo > Settings > Secrets and variables > Actions > New repository secret. Add:
- `DOCKERHUB_USERNAME`  your Docker Hub username
- `DOCKERHUB_TOKEN`     the token from 3a
- `SONAR_TOKEN`         the token from 3b
### 3d. Run it
1. `git add . && git commit -m "Configure sonar" && git push`
2. Repo > Actions tab. Jobs: backend, frontend, sonarqube, security-scan, docker.
3. Green = tests passed, code scanned, images pushed. Check hub.docker.com for `notes-backend` and `notes-frontend`.
4. If a job fails, open it, read the red step, fix, push again.
   Common: missing secret name typo; Sonar "Automatic Analysis" still on; a failing test.

## PHASE 4: Create a server  (stage: infrastructure as code)
1. `aws configure` (enter access key, secret, region e.g. ap-south-1). Create keys in AWS Console > IAM > your user > Security credentials.
2. Make an SSH key if you have none: `ssh-keygen` (press Enter for defaults).
3. Find your public IP (search "what is my IP").
4. Run:
       cd terraform
       terraform init
       terraform apply -var my_ip_cidr=YOUR.IP.HERE/32
   Type `yes`. Copy the printed `public_ip`.
   (Instance type t3.small may cost a little. Use `terraform destroy` when finished.)

## PHASE 5: Deploy to the server  (stages: configuration management, deploy)
1. Edit `ansible/inventory.ini`, add one line:
       THE.PUBLIC.IP ansible_user=ubuntu
2. From the project root (use WSL on Windows):
       export DOCKERHUB_USER=yourdockerhubname
       ansible-playbook -i ansible/inventory.ini ansible/playbook.yml
3. IMPORTANT: on the server `.env` must have `FRONTEND_ORIGINS=http://THE.PUBLIC.IP` and
   `FRONTEND_URL=http://THE.PUBLIC.IP`. Edit your local `.env` to that BEFORE running Ansible
   (Ansible copies it to the server).
4. Open http://THE.PUBLIC.IP. Your app is live.
5. To release a new version: push to `main` (CI builds new images), then re-run the playbook.

## PHASE 6: Monitoring, logs, alerts  (stages: monitor)
Already started by Ansible in Phase 5.
1. Open http://THE.PUBLIC.IP:3000 (login admin / admin, change password).
2. Dashboards > New > Import > ID `11159` > pick Prometheus. You see CPU, memory, requests.
3. Explore > choose Loki > query `{container=~".*backend.*"}` to see app logs.
4. Alerts are in `monitoring/alerts.yml` (BackendDown, HighErrorRate). Test: `docker stop` the backend container on the server and watch Prometheus (port 9090 is internal; use Grafana Explore).

## PHASE 7 (optional): Kubernetes + Argo CD  (stage: GitOps CD)
1. Install kind + kubectl: `kind create cluster`
2. Install Argo CD:
       kubectl create namespace argocd
       kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
3. In `k8s/backend.yaml` and `k8s/frontend.yaml` replace `YOURDOCKERHUB`. In `argocd/application.yaml` replace the repo URL.
4. Create the secret: `kubectl create namespace notes && kubectl -n notes create secret generic notes-secrets --from-env-file=.env`
5. `kubectl apply -f argocd/application.yaml`
6. Open the app: `kubectl -n notes port-forward svc/frontend 8080:80` then http://localhost:8080
   (Set FRONTEND_ORIGINS to http://localhost:8080 in the secret.)
7. After this, every push to `main` updates the image tag in `k8s/` and Argo CD redeploys.
   Note: the `update-manifests` job only works once step 3 is done.

## Clean up (avoid AWS bills)
    cd terraform && terraform destroy -var my_ip_cidr=YOUR.IP/32

## Code I changed in your app
Added `prom-client`, `backend/src/config/metrics.js`, and 2 lines in `backend/app.js` (`/metrics`). nginx does not expose it.

## Stage summary (for your report/presentation)
1 Source control: Git, GitHub | 2 Build: Docker | 3 Test: Mocha, Jest | 4 Quality: SonarCloud |
5 Security: Trivy | 6 CI: GitHub Actions | 7 Registry: Docker Hub | 8 IaC: Terraform |
9 Config: Ansible | 10 CD: Argo CD / Kubernetes | 11 Monitoring: Prometheus, Grafana | 12 Logging: Loki
