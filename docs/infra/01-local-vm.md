# Dilki: local VM for backend development

| Field | Value |
|---|---|
| Status | v0.2, 19 Nov 2026. **Run end to end on one Apple Silicon Mac** (M5, 16 GB, macOS 27): every step in sections 4 to 8 was executed and checked, including a reboot, a restore from the checkpoint and a RAM resize. Not yet run on another laptop |
| Purpose | A local Ubuntu 24.04 VM that mirrors the Oracle box, so the backend can be built and tested before it moves to the cloud |
| Source | Q1 MVP Architecture v1.0 (4 Nov 2026): §3 diagram, §4 components, §5 deployment, §9 failure modes, §14 delivery plan. The plan itself is not in this repo yet |
| Older docs | [`architecture.md`](../architecture/architecture.md), [`env_setup.md`](../engineering/env_setup.md) and [`infra_cost_plan.md`](../planning/infra_cost_plan.md) predate the Q1 plan. They still describe Cloud Run or GCE with Cloud SQL, LiveKit Cloud, and local development as Docker Compose on the Mac. For the local backend, follow this folder |
| This folder | `docs/infra/` holds the runbooks. This is document 01. Its VM definition is [`infra/local/dilki-dev.yaml`](../../infra/local/dilki-dev.yaml). Read [`backend-and-portability.md`](../architecture/backend-and-portability.md) first for the rules and the stack. [`02-base-stack.md`](./02-base-stack.md) runs the database on this VM. The other documents (section 14) are added as services are built |

---

## 1. What this VM is for

- **A copy of the Oracle box.** Same OS (Ubuntu 24.04, arm64), same runtime (Docker Compose), same services, smaller memory limits. Oracle's free VM is ARM and an Apple Silicon Mac is arm64, so an image built here is the image that ships.
- **Use it for** building and testing services, rehearsing deploys (CI builds an image, pushes it to GHCR, then SSH and Compose pull it), backup and restore drills, LiveKit call plumbing, and the "rebuild from scratch in under 2 hours" check (plan §9).
- **Do not use it for** load tests, TURN or real mobile-network behaviour, Cloudflare WAF behaviour, or real money. Those need Oracle or GCP staging.
- **Rules.** Dev-only secrets. No live Razorpay or RazorpayX keys, no real user data, no real KYC documents. Use the dev Firebase project only (its name is in [`env_setup.md`](../engineering/env_setup.md) §1.3). Never commit `.env` files.

## 2. Decisions

| Item | Choice | Why |
|---|---|---|
| VM tool | [Lima](https://lima-vm.io/) 2.x with the Apple Virtualization driver (`vmType: vz`) | It runs as your user, with no root daemon and no network shared with other VM tools. A Mac that already runs another project's VM from a different tool is left alone. The VM is defined in a file in this repo, so a teammate starts the same VM with one command. Limits: macOS and Linux only, and no snapshots on `vz` (section 7.7 uses a clone) |
| Name | `dilki-dev` | One VM per laptop. The name is only a label |
| Image | Ubuntu 24.04 LTS cloud image, arm64 | Same OS as the Oracle VM |
| CPU | 2 vCPU | Enough for Postgres, Redis, Caddy and LiveKit at test load |
| RAM | 3 GiB ceiling | Measured at the base state: 1.4 GB resident on the Mac, 0.35 GB used inside. Raise it later without a rebuild (section 10) |
| Disk | 25 GiB ceiling | A ceiling, not a reservation. The disk file on the Mac grows as the VM writes (3 GB right after setup). It can be grown later and never shrunk |
| Network | Lima's private user-mode network. Ports published inside the VM appear on the Mac's `127.0.0.1` only | Nothing is reachable from the Wi-Fi or from other VMs (tested, section 11). Phones need an extra step (section 11) |
| Mounts | None | The stock Ubuntu template mounts your whole home folder into the VM. This VM must not see the Mac's files, keys or other projects |
| Login user | Your Mac login name | Lima copies it. The checks in this doc use whatever `whoami` prints in the VM |
| Hostnames | `api.dilki.test`, `admin.dilki.test`, `rtc.dilki.test` | Local names for the VM only. `.test` is reserved, so it never clashes with the real domain `dilki.in` |
| Where services run | PostgreSQL 18 and Valkey 8 (Compose, document 02) in the VM, later Caddy and LiveKit. The NestJS api and worker on the Mac, with hot reload | Keeps the VM small. Running the whole stack inside the VM is for deploy rehearsals |

---

## 3. Before you start

### 3.1 The Mac this was built on (measured 19 Nov 2026)

| | |
|---|---|
| Chip and RAM | Apple M5, 10 cores (4 performance, 6 efficiency), 16 GB |
| Disk | 460 GB, 57 GB free (87% used) after the VM was built |
| Memory | 15 GB in use, about 6 GB of it compressed. Swap: 6.8 of 7.2 GB used, with the VM running |
| Other VM | Another project's VM was already running and stayed untouched while this one was built (0% packet loss to it throughout) |

Check your own numbers: `sysctl -n machdep.cpu.brand_string hw.memsize`, `df -h /System/Volumes/Data` and `top -l 1 -n 0 | grep PhysMem`.

### 3.2 Free disk space first

The VM can grow to 25 GiB. Add a cushion of about 30 GB for macOS itself (swap files, updates, caches), so **start with at least 55 GB free**, plus the room any other VM on the same Mac can still grow into.

```bash
df -h /System/Volumes/Data      # the Avail column
```

If you have less, free space before starting. The usual big items on a dev Mac: macOS aerial wallpaper videos (`~/Library/Application Support/com.apple.wallpaper/aerials`), Android emulator data (`~/.android/avd`), browser caches, the npm cache (`npm cache clean --force`) and the Homebrew cache (`brew cleanup`). Check each with `du -sh <folder>` and delete only what you recognise.

### 3.3 Free RAM first

Quit the apps you are not using. Keep Docker Desktop off, because it runs a Linux VM of its own. Use a real phone instead of the Android emulator where you can: the emulator costs about 3 GB of RAM (estimate).

### 3.4 Laptop and tools

| Laptop | What to do |
|---|---|
| Apple Silicon Mac, 16 GB or more | Follow this document as written |
| Apple Silicon Mac, 8 GB | Too tight for the VM, an editor and an emulator together. Use a shared cloud dev box instead |
| Intel Mac | Lima runs there, but the VM is x86_64, so images built in it are not the arm64 images Oracle runs. Build shipping images in CI. Not tested |
| Linux | Lima runs there with the QEMU driver, but `vz` and the Mac commands in this document do not apply. Not tested |
| Windows | Lima does not run on Windows. Not covered |

```bash
brew install lima            # Homebrew, no sudo. Lima 2.3.0 was used here
limactl --version
ls ~/.ssh/id_ed25519.pub     # optional: only needed if you want plain ssh instead of limactl shell
```

---

## 4. Get the Ubuntu image (optional, saves a download)

The VM definition pins Canonical's dated Ubuntu 24.04 release with its SHA-256, and Lima downloads it by itself on the first start. To avoid the download of about 600 MB, or to resume an interrupted one, fetch it yourself and verify it:

```bash
mkdir -p ~/Library/Caches/dilki-vm && cd ~/Library/Caches/dilki-vm
curl -fL -C - -O https://cloud-images.ubuntu.com/releases/noble/release/ubuntu-24.04-server-cloudimg-arm64.img
curl -fsSL https://cloud-images.ubuntu.com/releases/noble/release/SHA256SUMS \
  | grep 'ubuntu-24.04-server-cloudimg-arm64.img$' | shasum -a 256 -c -
```

The last command must print `ubuntu-24.04-server-cloudimg-arm64.img: OK`. Run the first command again to resume an interrupted download. If the check fails, delete the file and download it again. If you already have this file from another VM project, copy it into this folder (`cp -c` makes an instant copy that uses no extra space) and run only the checksum command. A copy of an older Canonical build fails the check, so download it again.

## 5. Create and start the VM

From the repository root:

```bash
limactl start --tty=false --name dilki-dev infra/local/dilki-dev.yaml
```

To use the image from section 4 and skip the download, add its path. It must be the same build that the pinned digest below names:

```bash
limactl start --tty=false --name dilki-dev \
  --set '.images = [{"location": "'"$HOME"'/Library/Caches/dilki-vm/ubuntu-24.04-server-cloudimg-arm64.img", "arch": "aarch64", "digest": "sha256:50e24e1fb79e89116e939d90aa7738f7af48c442fa1bc2510131e0b39c50348e"}]' \
  infra/local/dilki-dev.yaml
```

Without `--name` Lima names the VM after the file, which is also `dilki-dev`. `--tty=false` skips the interactive editor.

- The first start took 17 seconds with the local image. Without it, add the download.
- `limactl list` shows the VM, its CPU, memory and disk. `limactl shell dilki-dev` opens a shell in it. All later steps run there, as your Mac login name.
- Check that nothing from the Mac is visible inside: `limactl shell dilki-dev -- ls /Users` must say `No such file or directory`.

## 6. Reach the VM from the Mac

```bash
limactl shell dilki-dev                        # a shell in the VM
limactl shell dilki-dev -- docker ps           # one command
ssh -F ~/.lima/dilki-dev/ssh.config lima-dilki-dev     # plain ssh, same VM
```

The VM has no address the Mac can reach directly. Lima forwards SSH to a random port on `127.0.0.1` (shown by `limactl list`) and forwards every port a service opens inside the VM to the same port on the Mac's `127.0.0.1`. That is how Postgres, Redis and Caddy will reach the api that runs on the Mac (documents 02 and 05).

The `*.dilki.test` names are added to the Mac's `/etc/hosts`, pointing at `127.0.0.1`, when Caddy arrives (document 02).

---

## 7. Base setup (run inside the VM)

Run top to bottom inside `limactl shell dilki-dev`. Each step ends with a check. **Keep a shell open** while you change SSH or firewall settings. Lima keeps working through its own channel, but a fresh login test (shown in 7.3 and 7.4) is the proof that you can still get in.

### 7.1 Update

```bash
sudo apt-get update && sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y full-upgrade
```

If `/var/run/reboot-required` exists, restart from the Mac: `limactl restart dilki-dev`. A restart took about 7 seconds.

The time zone is already UTC (the definition sets it), so timestamps match Oracle. Leave the hostname as Lima sets it (`lima-dilki-dev`).

Check: `uname -r` shows the newest installed kernel (`ls /boot/vmlinuz-*`), and `timedatectl` shows `Time zone: Etc/UTC`.

### 7.2 Packages and the clock

```bash
sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y install \
  ca-certificates curl gnupg jq git unzip ufw chrony
sudo sed -i 's/^makestep[[:space:]]\+1[[:space:]]\+3[[:space:]]*$/makestep 1 -1/' /etc/chrony/chrony.conf
sudo systemctl restart chrony
```

Why the `sed`: a VM's clock can fall behind while the Mac sleeps. chrony's default steps the clock only in its first three updates and then corrects slowly, so the VM stays wrong for hours. `makestep 1 -1` steps whenever the offset is over 1 second. Short-lived call tokens and the 60-second billing ticks depend on the clock. Installing chrony removes `systemd-timesyncd`, which is intended.

Check: `grep '^makestep' /etc/chrony/chrony.conf` prints `makestep 1 -1`. `chronyc sources` lists servers, and `timedatectl` shows `System clock synchronized: yes` within about 30 seconds of a start. After the Mac wakes from sleep, run `limactl shell dilki-dev -- sudo chronyc makestep` to fix the clock at once.

### 7.3 SSH hardening

```bash
sudo tee /etc/ssh/sshd_config.d/99-dilki.conf >/dev/null <<EOF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
AllowUsers $(whoami)
MaxAuthTries 3
EOF
sudo sshd -t && sudo systemctl restart ssh
```

The heredoc is unquoted on purpose, so `$(whoami)` becomes your login name. A literal `AllowUsers ubuntu` would lock you out, because Lima's user is not `ubuntu`. When a `deploy` user is added for CI later (document 05), add it to this line.

Check on the Mac, in a new terminal. This opens a fresh connection that does not reuse Lima's open one:

```bash
ssh -F ~/.lima/dilki-dev/ssh.config -o ControlPath=none -o BatchMode=yes lima-dilki-dev 'echo login ok'
ssh -F ~/.lima/dilki-dev/ssh.config -o ControlPath=none -o PreferredAuthentications=password -o PubkeyAuthentication=no -o BatchMode=yes lima-dilki-dev true
# first prints "login ok"; second prints "Permission denied (publickey)"
```

Then inside the VM: `sudo sshd -T | grep -Ei '^(passwordauthentication|permitrootlogin|allowusers|maxauthtries) '` shows `no`, `no`, your login name and `3`.

### 7.4 Firewall

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from 192.168.5.0/24 to any port 22 proto tcp
sudo ufw --force enable
sudo ufw status verbose
```

Lima's connections reach the VM from `192.168.5.2`, inside Lima's `192.168.5.0/24` network, so that rule keeps `limactl` and `ssh` working. Check the source address first with `echo $SSH_CONNECTION` (the first address printed). If yours differs, use its network in the rule.

Only SSH is open for now. Each later document opens the ports of the service it adds (80 and 443 for Caddy; 7881/tcp, 7882/udp and 3478/udp for LiveKit), so the rule list always matches what runs. On Oracle, the same ports are also opened in Oracle's network security list (plan §5).

**UFW does not filter ports that Docker publishes.** Docker adds its own rules ahead of UFW's, so a Compose `ports: "5432:5432"` is reachable even when UFW has no rule for it ([Docker docs](https://docs.docker.com/engine/network/packet-filtering-firewalls/)). The rule for every Compose file in this folder: publish only what must be public, and bind everything else to loopback, for example `"127.0.0.1:5432:5432"`. On this VM, a published port is forwarded to the Mac's `127.0.0.1` only, so the Wi-Fi never sees it (section 11). On Oracle there is no such forwarding, so the rule matters there.

Check: `sudo ufw status verbose` shows `Default: deny (incoming), allow (outgoing)` and the SSH rule, and the fresh-login command from 7.3 still prints `login ok`.

### 7.5 Swap

```bash
swapon --show                      # no output expected
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-dilki.conf && sudo sysctl --system
```

Swap is a safety net for build spikes, not capacity. If `free -h` shows swap in steady use, raise the VM's RAM (section 10).

Check: `free -h` shows `Swap: 2.0Gi`, and `swapon --show` lists `/swapfile`.

### 7.6 Docker Engine and Compose

Install from Docker's apt repository ([Docker docs](https://docs.docker.com/engine/install/ubuntu/)), not the Ubuntu `docker.io` package:

```bash
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt-get update
sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y install \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

This installed Docker Engine 29.10 and Compose 5.8 in about 20 seconds. Then limit the logs and the build cache. A rebuild loop fills a 25 GB disk quickly (on a similar VM the build cache alone reached 15 GB):

```bash
sudo tee /etc/docker/daemon.json >/dev/null <<'EOF'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "5" },
  "live-restore": true,
  "builder": { "gc": { "enabled": true, "defaultKeepStorage": "4GB" } }
}
EOF
sudo systemctl restart docker && sudo systemctl enable docker
sudo usermod -aG docker "$(whoami)"     # the docker group is root-equivalent; acceptable on a local VM
```

**Restart the VM from the Mac** so the group applies: `limactl restart dilki-dev`. Logging out is not enough here, because Lima reuses one SSH connection, which keeps the old groups. Without this, `docker` answers "permission denied".

- Each container keeps at most 5 log files of 10 MB.
- `live-restore` keeps containers running while the Docker daemon restarts.
- `defaultKeepStorage` caps the build cache at 4 GB ([Docker docs](https://docs.docker.com/build/cache/garbage-collection/)).

Check:

```bash
docker run --rm hello-world       # prints "Hello from Docker!"
docker compose version
docker info --format '{{.LoggingDriver}} live-restore={{.LiveRestoreEnabled}}'     # json-file live-restore=true
```

### 7.7 Checkpoint (optional)

Lima has no snapshots for `vz` (`limactl snapshot` answers "unimplemented"), so the checkpoint is a stopped clone. On an APFS disk the clone takes a fraction of a second and uses no extra space at first. Run these on the Mac:

```bash
limactl stop dilki-dev
limactl clone --tty=false dilki-dev dilki-dev-base
limactl start --tty=false dilki-dev
```

To go back to this point, delete the working VM and clone the checkpoint over it. Nothing in `dilki-dev` is kept:

```bash
limactl delete --tty=false dilki-dev          # asks no question, so check the name first
limactl clone --tty=false dilki-dev-base dilki-dev
limactl start --tty=false dilki-dev
```

A clone started on its own booted in 7 seconds with the firewall, swap, Docker and the clock fix in place. The checkpoint grows as you use `dilki-dev` (APFS keeps both copies of every changed block), so delete it when it stops being useful: `limactl delete --tty=false dilki-dev-base`.

---

## 8. Done when

- [ ] `limactl list` shows `dilki-dev` Running, with 2 CPUs, 3GiB and 25GiB
- [ ] `limactl shell dilki-dev -- ls /Users` says `No such file or directory` (nothing from the Mac is visible)
- [ ] The two `ssh` commands in 7.3 print `login ok` and `Permission denied (publickey)`
- [ ] `timedatectl` shows `Etc/UTC` and `System clock synchronized: yes`, and `grep '^makestep' /etc/chrony/chrony.conf` shows `makestep 1 -1`
- [ ] `sudo ufw status verbose` shows only SSH, from `192.168.5.0/24`
- [ ] `free -h` shows 2 GB of swap
- [ ] `docker run --rm hello-world` works without `sudo`
- [ ] After `limactl restart dilki-dev`, every check above still passes with no hand work
- [ ] Resident memory recorded with the VM idle (section 9)

## 9. Watching the Mac

The VM, your tools and any other VM on the Mac share 16 GB. Record a baseline with the VM idle, then again during a normal working session.

```bash
top -l 1 -n 0 | grep PhysMem
sysctl vm.swapusage
ps -Ao rss=,command= | awk '/Virtualization.VirtualMachine/ {printf "%6.0f MB  Lima VM\n", $1/1024}'
du -sh ~/.lima/dilki-dev
```

The third command prints the memory the VM holds on the Mac (1.4 GB right after setup, with 0.35 GB used inside it). The last prints its disk file. If swap keeps climbing through a session, or the editor stalls, work down this list:

1. Close apps, starting with browser tabs and extra editors.
2. Use a real phone instead of the Android emulator.
3. Stop this VM while you work only on the UI against the mock API: `limactl stop dilki-dev`.
4. Move the services to the Oracle VM that the plan creates in weeks 1 and 2 (plan §14), and use it as the shared dev box. The Mac then only runs code.

## 10. Daily use

```bash
limactl stop dilki-dev                   # frees its RAM
limactl start --tty=false dilki-dev      # about 10 seconds
limactl shell dilki-dev                  # a shell in the VM
limactl shell dilki-dev -- sudo chronyc makestep    # after the Mac wakes from sleep
caffeinate -i                            # in a spare terminal during call tests, so the Mac does not sleep
```

Resize while the VM is stopped. Raising memory to 4 GiB made the VM see 3905 MB, and setting it back to 3 GiB returned it to 2899 MB:

```bash
limactl stop dilki-dev
limactl edit --tty=false dilki-dev --memory 4      # also --cpus; --disk can only grow, for example 35
limactl start --tty=false dilki-dev
```

`limactl edit` changes the VM's own copy of the definition, not `infra/local/dilki-dev.yaml`. If a change should be permanent for everyone, edit the file in the repo as well, in the same PR.

Rebuild from scratch. The VM is disposable, and anything in it is test data:

```bash
limactl stop dilki-dev && limactl delete --tty=false dilki-dev
# then repeat sections 5 to 7
```

Time the first rebuild. The plan's target is under 2 hours.

Free disk inside the VM when it gets tight: `docker builder prune -f && docker image prune -f`.

## 11. Phones, emulator and webhooks

What was tested on the Mac this was built on:

- A listener inside the VM, whether it binds `0.0.0.0` or `127.0.0.1`, appears on the Mac's `127.0.0.1` at the same port. A container started with `-p 127.0.0.1:PORT:80` also does (HTTP 200 from the Mac).
- None of them were reachable at the Mac's Wi-Fi address or at another VM's address. So other devices on the Wi-Fi cannot see the VM's services, and a service forwarded to `127.0.0.1` cannot be reached by a phone.

What follows from that:

- **Api and worker on the Mac.** They reach PostgreSQL and Valkey at `127.0.0.1` (document 02) and later Caddy. This is the default (document 05).
- **Android emulator.** It reaches the Mac at `10.0.2.2`, which is the Mac's `127.0.0.1` side, so it reaches the forwarded ports too.
- **Phone on Wi-Fi.** It cannot reach `127.0.0.1` on the Mac, so it needs a path to the VM. Lima can add a second network interface with its own address that the Mac can reach (`--network vzNAT`). It uses macOS's shared network, which other VM tools on the same Mac also use, so test it before relying on it. Document 04 decides this during the call test.
- **Razorpay test webhooks and other HTTPS callbacks.** Use a Cloudflare quick tunnel. Its address changes on every restart, so the webhook URL in the Razorpay test dashboard has to be updated each time, until the domain exists and a named tunnel replaces it (document 06).
- **LiveKit media (UDP).** It cannot go through a Cloudflare tunnel, so phones need a direct path to the VM (plan §3). Document 04 covers this.

## 12. Open decisions

| # | Decision | Default for now | Decide before |
|---|---|---|---|
| 1 | ~~Postgres in a container or installed directly on the VM~~ | **Closed: a container.** One pinned image on every host, so a physical restore never meets a different libc. See [`backend-and-portability.md`](../architecture/backend-and-portability.md) and [`02-base-stack.md`](./02-base-stack.md) | Done |
| 2 | How real phones reach the VM (`vzNAT`, or wait for Oracle) | Not enabled | Document 04 |
| 3 | A stable address for webhooks | Cloudflare quick tunnel. A named tunnel needs the domain | Document 06 |
| 4 | Api and worker on the Mac (hot reload) or inside the VM | On the Mac. Run them in the VM for deploy rehearsals | Document 05 |

## 13. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `docker: permission denied while trying to connect to the docker API` | The `docker` group is not applied to your session. Restart the VM from the Mac: `limactl restart dilki-dev` (section 7.6) |
| `limactl start` says the instance is already running | Use `limactl shell dilki-dev`. `limactl list` shows the state |
| `System clock synchronized: no` right after a start | chrony needs up to about 30 seconds. Poll `timedatectl show -p NTPSynchronized --value` until it says `yes` |
| Logins, tokens or certificates fail right after the Mac wakes | The VM clock is behind: `limactl shell dilki-dev -- sudo chronyc makestep` |
| Locked out after the firewall or SSH step | Lima's source address did not match the UFW rule (7.4), or `AllowUsers` has the wrong name (7.3). Restore the checkpoint (section 7.7) or rebuild. Both are quick because nothing is in the VM yet |
| The disk inside the VM is full | `docker builder prune -f && docker image prune -f` |
| `limactl` cannot find a command or template | Update Lima (`brew upgrade lima`), then check `minimumLimaVersion` in `infra/local/dilki-dev.yaml` |

## 14. What gets added to this folder next

These are written when the work starts, not before. The file names are a plan and may change. The Compose files, the Caddyfile and the scripts that a document describes live under [`infra/`](../../infra/), not here.

| Document | Content | Status |
|---|---|---|
| [`backend-and-portability.md`](../architecture/backend-and-portability.md) (in `docs/architecture/`) | The rules and the stack every API is built against, and how a build moves to Oracle | **Written** (proposed) |
| [`02-base-stack.md`](./02-base-stack.md) | PostgreSQL 18 and Valkey 8 on the VM, deploy to any host, moving data with `db.sh` | **Written** |

Still to write:

| Document | Content | Starts when |
|---|---|---|
| `03-database-and-backups.md` | Backups with point-in-time restore, a nightly dump, and the restore drill. Alerts at 70% of Valkey memory | Before any real money |
| `04-livekit-and-call-spike.md` | LiveKit with TURN, firewall ports, joining a room from a Mac browser, the emulator and a phone | A one-day spike before the call work (weeks 7 to 8) |
| `05-api-worker-and-deploy.md` | NestJS api and worker images, GitHub Actions to GHCR, deploy over SSH with Compose, the `deploy` user | The first deployable service |
| `06-tunnel-and-webhooks.md` | Cloudflare tunnel and Razorpay test webhooks | Top-ups (weeks 3 to 4) |
| `07-oracle-and-staging.md` | What differs on the Oracle VM and on GCP staging: the security list and iptables, `compose.oracle.yaml`, Caddy and Cloudflare, the reclaim risk | Weeks 1 to 2 of the plan |
