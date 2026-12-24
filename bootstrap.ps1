<#
=====================================================================
 bootstrap.ps1 -- siapkan device Windows baru untuk kit BuildWRF (WRF-ARW, WRFDA, WRF-Chem, CAMx)
   1. cek WSL  2. pasang Debian 13 (WSL) bernama Debian13-WRF  3. buat user Linux
   4. (opsional) atur RAM WSL  5. di dalam Debian: git + gh + tmux, login GitHub, clone repo PRIVATE kit
   6. jalankan installer -all di tmux (berjam-jam; dibiarkan jalan)
 Pakai (PowerShell biasa):
   irm https://raw.githubusercontent.com/bungakertas-py/wrf-bootstrap/main/bootstrap.ps1 | iex
 atau dengan parameter:  .\bootstrap.ps1 -Repo OWNER/BuildWRF -Distro Debian13-WRF -Lokasi C:\WSL\Debian13-WRF
 File ini PUBLIK: tidak berisi token/kunci. Login GitHub dilakukan interaktif (gh auth login).
=====================================================================
#>
param(
  [string]$Repo   = $(if ($env:WRF_REPO) { $env:WRF_REPO } else { "bungakertas-py/BuildWRF" }),
  [string]$Distro = "Debian13-WRF",
  [string]$Lokasi = "C:\WSL\Debian13-WRF",
  [string]$User   = ""
)
$ErrorActionPreference = "Stop"
function Info($m) { Write-Host ">> $m" -ForegroundColor Cyan }
function Henti($m) { Write-Host "!! $m" -ForegroundColor Red; throw "bootstrap berhenti" }   # throw, bukan exit (iex menutup jendela)

if ($Repo -like "GANTI_OWNER*") { $Repo = Read-Host "Repo kit (OWNER/NAMA, mis. budi/BuildWRF)" }

# 1. WSL tersedia?
& wsl.exe --status *> $null
if ($LASTEXITCODE -ne 0) {
  Info "WSL belum terpasang. Jalankan PowerShell 'Run as Administrator': wsl --install --no-distribution"
  Henti "lalu RESTART Windows dan jalankan bootstrap ini lagi."
}
$ver = (& wsl.exe --version | Out-String) -replace "`0", ""
Info "WSL: $(($ver -split "`n")[0].Trim())"

# 2. Debian 13 sebagai distro bernama $Distro
$ada = ((& wsl.exe -l -q | Out-String) -replace "`0", "") -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -eq $Distro }
if (-not $ada) {
  Info "Memasang Debian -> $Distro di $Lokasi (unduh dari internet) ..."
  New-Item -ItemType Directory -Force -Path $Lokasi | Out-Null
  & wsl.exe --install Debian --name $Distro --location $Lokasi --web-download --no-launch
  if ($LASTEXITCODE -ne 0) { Henti "wsl --install gagal (WSL perlu versi baru: jalankan 'wsl --update' lalu ulangi)." }
} else { Info "$Distro sudah ada -> dipakai." }
$os = (& wsl.exe -d $Distro -u root -- bash -c "grep PRETTY_NAME /etc/os-release" | Out-String).Trim()
Info "OS: $os"
if ($os -notmatch "13|trixie") { Write-Host "   PERINGATAN: kit diuji di Debian 13 (trixie)." -ForegroundColor Yellow }

# 3. user Linux (default user distro)
$cur = (& wsl.exe -d $Distro -u root -- bash -c "getent passwd 1000 | cut -d: -f1" | Out-String).Trim()
if (-not $cur) {
  if (-not $User) { $User = Read-Host "Nama user Linux baru (huruf kecil, mis. wrf)" }
  Info "Membuat user $User (akan diminta password baru) ..."
  & wsl.exe -d $Distro -u root -- bash -c "useradd -m -s /bin/bash -G sudo $User && passwd $User && printf '[user]\ndefault=$User\n' >> /etc/wsl.conf"
  & wsl.exe --terminate $Distro
  $cur = $User
}
Info "User Linux: $cur"

# 4. RAM WSL (.wslconfig) -- opsional; berlaku setelah WSL di-restart
$cfg = Join-Path $env:USERPROFILE ".wslconfig"
if (-not (Test-Path $cfg)) {
  $ram = [math]::Floor((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB * 0.8)
  if ((Read-Host "Buat $cfg dengan memory=${ram}GB, swap=16GB? (y/n)") -eq "y") {
    "[wsl2]`nmemory=${ram}GB`nswap=16GB`n" | Set-Content -Encoding ascii $cfg
    Info "Tersimpan. Berlaku setelah 'wsl --shutdown' (tutup dulu semua jendela WSL)."
  }
}

# 5-6. di dalam Debian: alat, login GitHub, clone, installer
$sh = @"
set -e
sudo apt-get update
sudo apt-get install -y git gh tmux curl ca-certificates
gh auth status >/dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
if [ -d ~/BuildWRF/.git ]; then git -C ~/BuildWRF pull --ff-only; else gh repo clone $Repo ~/BuildWRF; fi
if tmux has-session -t build 2>/dev/null; then echo 'sesi tmux build sudah ada'; else
  tmux new -d -s build 'bash ~/BuildWRF/WRF-ALL/BuildWRF4.6.1Gacor.bash -all'
fi
echo
echo '== Installer berjalan di tmux "build" (berjam-jam). Pantau:'
echo '   wsl -d $Distro      lalu      tmux attach -t build      (keluar: Ctrl+b d)'
echo '   Selesai -> cek ringkasan OK/GAGAL di ~/Build_WRF/pasca_install.log'
"@
$tmp = Join-Path $env:TEMP "bootstrap_wrf.sh"
[IO.File]::WriteAllText($tmp, ($sh -replace "`r", ""))
$lin = (& wsl.exe -d $Distro -- wslpath -a ($tmp -replace '\\', '/') | Out-String).Trim()
Info "Menyiapkan di dalam $Distro (sudo akan meminta password; login GitHub lewat browser/kode) ..."
& wsl.exe -d $Distro -- bash $lin
if ($LASTEXITCODE -ne 0) { Henti "langkah di dalam Debian gagal -- baca pesan di atas, lalu jalankan bootstrap ini lagi (aman diulang)." }
Info "Selesai menyiapkan. Installer berjalan di latar (tmux 'build')."
