# 2. Prepare the Raspberry Pi with Raspberry Pi Imager

## Choose the operating system

For this guide, use **Raspberry Pi OS Lite (64-bit)**.

Raspberry Pi OS is Debian-based. The Lite edition has no desktop environment and is a good fit for a headless server. Select the 64-bit image so Docker and the application images run as ARM64 containers.

Use the current supported Raspberry Pi OS Lite 64-bit image offered by Raspberry Pi Imager. The original deployment was made with the Debian 13 (Trixie) generation.

Do not select the 32-bit image for this guide.

Official documentation:

- [Raspberry Pi Imager](https://www.raspberrypi.com/documentation/computers/imager.html)
- [Getting started with Raspberry Pi](https://www.raspberrypi.com/documentation/computers/getting-started.html)

## 2.1 Install Raspberry Pi Imager

Download and install Raspberry Pi Imager on your workstation:

https://www.raspberrypi.com/software/

Insert the microSD card or other boot media into your workstation. Make sure you have selected the correct storage device; writing an image erases its contents.

## 2.2 Select the device and OS

1. Start Raspberry Pi Imager.
2. Select the target model: Raspberry Pi 4 or Raspberry Pi 5.
3. Select **Raspberry Pi OS (other)**.
4. Select **Raspberry Pi OS Lite (64-bit)**.
5. Select the storage device.

The wording and menu arrangement can change between Imager releases. Check the selected model and image before writing.

## 2.3 Configure the operating system

Use the OS customisation options before writing the image.

Recommended settings:

| Setting | Recommendation |
|---|---|
| Hostname | A unique name, for example `web-host` |
| Username | A non-default administrative username |
| Password | A strong, unique password |
| Localisation | Select your timezone, locale and keyboard layout |
| Wireless LAN | Configure only if Ethernet will not be used |
| SSH | Enable SSH |
| SSH authentication | Prefer public-key authentication |

For a server, wired Ethernet is recommended where practical.

Do not reuse a password from another system. Do not publish the password or a private SSH key.

Raspberry Pi Imager can preconfigure hostname, user credentials, localisation, Wi-Fi and SSH for a headless installation. It may remember previous customisation values, so review them before writing another device.

## 2.4 Write and verify the media

1. Review the selected OS and storage device.
2. Write the image.
3. Allow Imager to verify the written media.
4. Safely eject the card or drive.

## 2.5 First boot

1. Insert the media into the Raspberry Pi.
2. Connect Ethernet to the intended LAN.
3. Connect the appropriate power supply.
4. Allow the device to complete its first boot.

Find the address assigned by DHCP using the router's client list. Create a DHCP reservation for the Raspberry Pi so its LAN address remains stable.

A DHCP reservation is generally preferable to manually configuring a static address inside the OS for this simple home-server design.

Connect using SSH:

```bash
ssh <username>@<reserved-host-address>
```

Replace the placeholders with the username and address selected for the installation.

## Notes about storage

A good-quality microSD card is sufficient for initial commissioning and experimentation. A CMS database generates ongoing writes, however, so an SSD is recommended for a long-lived installation.

If using an SSD, check that the Raspberry Pi model, firmware, enclosure and power supply support reliable USB or NVMe boot. Storage migration and boot configuration are outside the basic steps in this guide.
