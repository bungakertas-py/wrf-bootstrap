# wrf-bootstrap

Penyiap device Windows baru untuk kit **BuildWRF** (WRF-ARW, WPS, WRFDA, WRF-Chem, CAMx) — repo kit-nya private.

Jalankan di PowerShell biasa:
```powershell
irm https://raw.githubusercontent.com/bungakertas-py/wrf-bootstrap/main/bootstrap.ps1 | iex
```
Yang dilakukan: cek WSL → pasang Debian 13 (`Debian13-WRF`) → buat user Linux → (opsional) atur RAM WSL →
pasang git/gh/tmux → login GitHub (browser) → clone repo kit private → jalankan installer `-all` di tmux `build`.

Butuh WSL versi baru (`wsl --update`). Bila WSL belum pernah dipasang: PowerShell *Run as Administrator*
`wsl --install --no-distribution`, restart, lalu jalankan perintah di atas lagi. Aman diulang.

File ini publik dan tidak berisi token/kunci; akses ke repo kit lewat login GitHub milik Anda sendiri.
