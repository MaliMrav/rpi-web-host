# 3. First boot and base operating-system setup

The following commands are run on the Raspberry Pi over SSH.

## 3.1 Confirm the OS and architecture

```bash
cat /etc/os-release
uname -m
dpkg --print-architecture
```

For this guide, the important values are:

- A supported 64-bit Raspberry Pi OS release.
- `aarch64` from `uname -m`.
- `arm64` from `dpkg --print-architecture`.

If the machine reports `armhf` or `armv7l`, stop and install the 64-bit OS image instead.

## 3.2 Update the operating system

```bash
sudo apt update
sudo apt full-upgrade -y
sudo apt autoremove -y
sudo reboot
```

Reconnect over SSH after the Raspberry Pi has restarted.

Keep the base OS updated. Review major distribution upgrades deliberately rather than changing Debian releases as part of an ordinary package update.

## 3.3 Install basic administration tools

```bash
sudo apt install -y \
    ca-certificates \
    curl \
    openssl \
    git \
    tree
```

The Docker repository setup also requires `ca-certificates` and `curl`; installing them here makes the next step explicit.

## 3.4 Confirm the network configuration

```bash
ip -br addr
ip route
```

Confirm that:

- The intended Ethernet interface is up.
- The host has the expected DHCP-reserved IPv4 address.
- The default route points to the LAN gateway.
- The address is on the intended server or trusted LAN.

Do not copy example addresses from this repository into a different network. Use addresses reserved in your own router.

## 3.5 Keep administration separate from Docker privilege

Use a normal unprivileged Linux account for administration and file editing. Use `sudo` for operations that require root privileges.

This guide deliberately does not add the administrator to the `docker` group. Membership in that group provides effectively root-level control of the host because Docker can start privileged containers and mount host paths.

Use:

```bash
sudo docker ...
sudo docker compose ...
```

This is slightly more typing, but it keeps the privilege boundary visible.

## 3.6 Optional: inspect memory cgroup support

Docker can run without every optional resource controller being enabled. If Docker later warns that memory limits are unsupported, or if you intend to enforce container memory limits, inspect the cgroup controllers:

```bash
cat /sys/fs/cgroup/cgroup.controllers
```

The output should include `memory`.

On some Raspberry Pi firmware/kernel combinations, the boot command line may include a memory-controller setting that prevents the controller from being available. Inspect the actual command line:

```bash
cat /proc/cmdline
```

Do not edit the boot command line unless the controller is missing and you understand the implications. On the Raspberry Pi OS layout used in the original installation, the file is:

```text
/boot/firmware/cmdline.txt
```

It must remain a single line. A platform-specific corrective setting may be `cgroup_enable=memory`; append it to the existing line rather than replacing the line. Reboot and re-check the controllers.

Treat this as a troubleshooting step, not a mandatory setting for every Pi.
