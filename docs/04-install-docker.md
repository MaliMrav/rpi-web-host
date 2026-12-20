# 4. Install Docker Engine and Docker Compose

Install Docker from its official Debian APT repository. Do not use the convenience installation script for this reproducible server setup.

Official instructions:

https://docs.docker.com/engine/install/debian/

## 4.1 Add Docker's official signing key

```bash
sudo apt update
sudo apt install -y ca-certificates curl

sudo install -m 0755 -d /etc/apt/keyrings

sudo curl -fsSL \
    https://download.docker.com/linux/debian/gpg \
    -o /etc/apt/keyrings/docker.asc

sudo chmod a+r /etc/apt/keyrings/docker.asc
```

## 4.2 Add Docker's APT repository

The following uses the OS codename and CPU architecture detected by Debian:

```bash
sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

Update the package index:

```bash
sudo apt update
```

Check that the repository is available:

```bash
apt-cache policy docker-ce
```

## 4.3 Install Docker Engine and plugins

```bash
sudo apt install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin
```

The installation includes:

- Docker Engine (`dockerd`).
- Docker command-line client.
- `containerd`.
- Docker Buildx plugin.
- Docker Compose plugin.

## 4.4 Enable and verify Docker

```bash
sudo systemctl enable --now docker

sudo systemctl status docker --no-pager
```

Check the versions:

```bash
sudo docker version
sudo docker compose version
sudo docker buildx version
```

Run the official test image:

```bash
sudo docker run hello-world
```

A successful run prints a message explaining that Docker has installed and is working.

## 4.5 Do not add the administrator to the docker group

Docker's documentation describes the security implications of the `docker` group. A user who can control the Docker daemon can generally obtain root-equivalent access to the host.

For this guide, keep using `sudo docker` and `sudo docker compose`.

## 4.6 Check the Docker storage location

```bash
sudo docker info --format '{{.DockerRootDir}}'
```

The normal result is:

```text
/var/lib/docker
```

Leave Docker's internal data root in its default location for the initial installation. The application data and Compose configuration will live under `/srv/docker`; this does not require relocating `/var/lib/docker`.

## 4.7 Minimum Compose feature level

The example Compose file uses `gw_priority` to select the preferred default gateway for a container attached to more than one network. This feature requires Docker Engine 28.0 or later and Docker Compose 2.33.1 or later.

Check the installed versions:

```bash
sudo docker compose version
```

If the installed Compose plugin is older, update it through the Docker APT repository before using the supplied Compose file.
