# Script otomatisasi EC2 - Pencatat Keuangan

Ganti script lama di repository dengan file di folder `scripts/` ini.

PENTING:
1. Pastikan repository GitHub sudah berisi `deployment.yaml`, `service.yaml`,
   `ingress.yaml`, `clusterissuer-prod.yaml`, dan folder `scripts/`.
2. Pastikan `deployment.yaml` memakai image `audriskasula/pencatat-keuangan:1.0`
   dan containerPort 3000.
3. Build dan push image ke Docker Hub sebelum meluncurkan EC2 baru.
4. `NEXT_PUBLIC_API_URL` harus disetel ketika image Next.js dibangun. Jangan
   memasukkan file `.env` atau secret ke repository.
5. EC2 User Data hanya mengotomatisasi instalasi dan deployment setelah EC2
   dibuat; pembuatan instance tetap dilakukan melalui AWS Academy/VocLabs.
6. EC2 perlu resource yang cukup untuk Minikube (script meminta 2 CPU dan
   2500 MB RAM) serta Security Group yang mengizinkan TCP 80/443.
7. Domain harus mengarah ke IP publik EC2 agar akses HTTPS dan validasi
   Let's Encrypt dari internet dapat berhasil.
