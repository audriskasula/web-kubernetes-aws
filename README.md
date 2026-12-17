# Deployment Web Kubernetes di AWS EC2

## 1. Deskripsi Proyek

Proyek ini merupakan implementasi deployment aplikasi web sederhana
menggunakan Kubernetes (Minikube) pada AWS EC2.

Aplikasi dijalankan menggunakan Docker image yang disimpan pada Docker Hub.
Kubernetes digunakan untuk mengatur Deployment, Pod, Service, dan Ingress.

HTTPS dikonfigurasi menggunakan Cert-Manager dan Let's Encrypt.

## 2. Teknologi yang Digunakan

- AWS EC2
- Amazon Linux 2023
- Docker
- Docker Hub
- Kubernetes
- Minikube
- kubectl
- NGINX Ingress Controller
- Cert-Manager
- Let's Encrypt
- GitHub

## 3. Docker Image

Repository Docker Hub:

https://hub.docker.com/r/audriskasula/web-kubernetes

Image:
audriskasula/web-kubernetes:1.0

## 4. Domain Website

https://audris.fti.ukdw.ac.id

## 5. Struktur Repository

```text
web-kubernetes-aws/
├── README.md
├── deployment.yaml
├── service.yaml
├── ingress.yaml
├── clusterissuer-staging.yaml
├── clusterissuer-prod.yaml
└── scripts/
    ├── install-cert-manager.sh
    ├── setup-ec2.sh
    └── user-data.sh
```

## 6. Proses Deployment

### A. Instalasi

Instalasi Docker, kubectl, dan Minikube dilakukan
pada AWS EC2.

### B. Menjalankan Kubernetes

```bash
minikube start --driver=docker
```

### C. Mengaktifkan Ingress

```bash
minikube addons enable ingress
```

### D. Instalasi Cert-Manager

```bash
bash scripts/install-cert-manager.sh
```

### E. Menerapkan YAML

```bash
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f clusterissuer-prod.yaml
kubectl apply -f ingress.yaml
```

### F. Memeriksa Deployment

```bash
kubectl get nodes
kubectl get pods
kubectl get deployments
kubectl get services
kubectl get ingress
kubectl get certificates
```

## 7. Otomatisasi

File `scripts/setup-ec2.sh` digunakan untuk membantu
instalasi dan deployment pada EC2.

File `scripts/user-data.sh` digunakan sebagai
AWS EC2 User Data untuk menjalankan proses setup
ketika instance pertama kali dibuat.

## 8. Konfigurasi HTTPS

HTTPS menggunakan Cert-Manager dan Let's Encrypt.

ClusterIssuer:
- letsencrypt-staging
- letsencrypt-prod

Sertifikat digunakan oleh Ingress melalui Secret
bernama `audris-tls`.

## 9. Hasil

Aplikasi berhasil dijalankan menggunakan Kubernetes
pada AWS EC2 dan dapat diakses melalui domain HTTPS.

## 10. Repository

GitHub:
https://github.com/audriskasula/web-kubernetes-aws

Docker Hub:
https://hub.docker.com/r/audriskasula/web-kubernetes
```
