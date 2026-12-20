# Raspberry Pi Web Host

**A small computer. A proper website. An architecture you can understand.**

A guided build for turning a Raspberry Pi 4 or Raspberry Pi 5 into a self-hosted, CMS-backed website platform.

---

# Stop

Before you clone this repository, ask yourself a question.

Are you looking for another tutorial that puts WordPress on a Raspberry Pi?

Or are you interested in understanding how the pieces of a real website fit together — and having a working platform at the end of the journey?

There are plenty of guides that will get a web server running. Some provide a one-line installer. Others walk through a collection of commands without explaining why those commands belong together.

This project takes a different approach.

It starts with a practical problem: **sometimes a static website is no longer enough.**

## Why this repository exists

For a long time, a static site was exactly what I needed.

My [MaliMrav Library](https://malimrav.github.io/) is published with MkDocs Material. It is an excellent way to publish structured documentation, engineering notes and project knowledge. The content is version-controlled, the output is fast, and the publishing workflow is straightforward.

But the purpose of a platform can change as the ideas around it grow.

I began wanting to do more than publish technical documentation. I wanted the freedom to host proper websites: family pages, personal sites, blogs, articles, photographs and other content that benefits from a Content Management System.

That introduced a different set of requirements.

A static site generator produces a website from source content. A CMS such as WordPress provides a dynamic application: editorial accounts, an administration interface, a database, media management, themes, plugins and content that can be created and maintained through the website itself.

Neither model is inherently better. They solve different problems.

The Library still has a job, and it does that job well. But I didn't want to force a different kind of website into an architecture that wasn't intended for it.

I had a spare Raspberry Pi 4.

A Raspberry Pi 4 or 5 is a very accessible way to explore self-hosting. It is small, relatively inexpensive, and capable of running a useful web application stack. Rather than rent a hosting service for every small website, it is possible to run the infrastructure yourself and understand what is happening at every layer.

So the question became:

**Could we build a proper CMS-backed hosting platform on a Raspberry Pi, with architecture that is understandable, maintainable and reproducible?**

The answer is yes.

This repository records how.

## Why publish the process?

I have spent a fair amount of time around hosting, networking, ISP operations, routing, security and application architecture. Those experiences make some parts of this installation feel quite natural.

That is not true for everyone.

A Raspberry Pi enthusiast may be perfectly comfortable with Linux, electronics or a little Python, but may never have had to think about DNS delegation, dynamic public addresses, reverse proxies, TLS termination, firewall policy, container boundaries, database persistence or the difference between a service being reachable and being safely exposed.

Those topics are often scattered across different manuals, projects and forum discussions. Each individual step may be straightforward, but joining them into a coherent system takes time — and it is easy to miss a dependency or make a security decision without understanding its consequences.

I don't want the next person to have to rediscover all of that.

This guide brings the decisions together into one installation path. It explains what we are building, why each layer exists, where responsibilities belong, and how to verify that each stage works before moving on.

It is not a claim that the original installation took hundreds of hours. It didn't. But the knowledge needed to make the installation feel straightforward was accumulated over many years.

**The purpose of this repository is to make that knowledge easier to approach and the result easier to reproduce.**

The commands are part of the guide. The reasoning is the point.

# What are we building?

The first deployment is a WordPress website backed by MariaDB, hosted on a Raspberry Pi 4 or Raspberry Pi 5.

It uses:

- Raspberry Pi OS Lite (64-bit), a Debian-based operating system.
- Docker Engine and Docker Compose.
- WordPress running Apache and PHP.
- MariaDB for persistent application data.
- Separate Docker networks for the web application and database.
- Host directories for persistent website and database files.
- An optional, existing Nginx reverse proxy for public HTTPS access.

The result is a real CMS-backed website, not a static demonstration page.

The initial deployment was commissioned on a Raspberry Pi 4 Model B with 8 GB of RAM. The guide is written so that the same installation can be reproduced from a fresh OS image and adapted to a Raspberry Pi 5.

## The architecture

A website is more than the application that renders a page. It is a collection of responsibilities working together.

The design keeps those responsibilities in distinct layers:

```text
                         VISITOR
                            |
                            v
                    Public DNS / Domain
                            |
                            v
                   Router / Firewall
                            |
                            v
                 Reverse Proxy (Nginx)
                 TLS certificate / HTTPS
                            |
                   Private HTTP origin
                            |
                            v
                  Raspberry Pi Host
                 Raspberry Pi OS Lite
                            |
                      Docker Engine
                            |
                    Docker Compose
                            |
                +-----------+-----------+
                |                       |
                v                       v
          WordPress              Persistent storage
          Apache + PHP           on the host
                |
         frontend network
                |
         backend network
                |
                v
             MariaDB
          private database
```

The reverse proxy is the public entry point. It handles HTTPS and forwards requests to the private web origin on the Raspberry Pi.

The Raspberry Pi is not exposed directly to the Internet. Only the required WordPress origin port is published on the host's LAN address, and the firewall should permit that connection only from the reverse proxy (with any temporary administrator test access removed afterwards).

Inside Docker, WordPress belongs to two networks:

- `frontend` receives the published web traffic and provides WordPress with its normal outbound route.
- `backend` is an internal network shared with MariaDB.

MariaDB belongs only to `backend`. Its database port is not published on the Raspberry Pi host.

This is deliberate separation, not decoration. The web application needs to communicate with the database; the database does not need to be directly reachable from the LAN or the Internet.

## The layers have clear responsibilities

| Layer | Responsibility |
|---|---|
| DNS | Maps the public hostname to the current public address. |
| Router and firewall | Controls what can enter the network and where it can go. |
| Reverse proxy | Terminates TLS and routes requests to the correct website origin. |
| Raspberry Pi OS | Provides the host operating system, networking and storage. |
| Docker Engine | Runs and isolates the application containers. |
| Docker Compose | Describes services, networks, secrets and persistent mounts. |
| WordPress | Provides the content-management application. |
| MariaDB | Stores the application's structured content and configuration. |
| Host storage and backups | Preserve the website and database independently of container lifecycles. |

The guide focuses on the Raspberry Pi and the application stack. The public DNS, router and reverse-proxy pieces are explained as integration points, because readers will have different networks and may already have those services.

# What makes this different?

## Architecture before installation

We start by understanding the roles of the components, then install them.

The purpose is not to create the largest possible stack or introduce every available technology. It is to use the smallest coherent set of components that gives us a proper, maintainable website.

## Persistent data belongs outside containers

Containers can be replaced. The website and database must survive that replacement.

WordPress files and MariaDB data therefore live in explicit host directories under `/srv/docker/data`, rather than depending on the writable layer of a container.

## Secrets are not configuration examples

Credentials are supplied through protected files and Docker Compose secrets. Real passwords, private keys and local environment settings do not belong in Git.

## The database is not a public service

MariaDB is not published on a host port. It is reachable by WordPress over the private backend network, using the Compose service name.

## Security is part of the architecture

The reverse proxy is the public edge. The Raspberry Pi is an origin server behind it. The firewall permits only the traffic that the design requires.

A Docker network helps separate application communication, but it is not an absolute security boundary. Host security, firewall policy, updates and backups remain essential.

## The guide explains the why

A command that works is useful.

Knowing why it works — and what would happen if it were changed — is more useful.

Where a decision matters, the guide describes the intent and the trade-off. Where a value depends on the reader's own network, it is identified as a value to choose rather than presented as a universal default.

# Who is this for?

This repository is for curious people who have a Raspberry Pi 4 or 5 and would like to host a real website.

You might be:

- a Raspberry Pi enthusiast ready to move beyond static pages;
- a developer who wants a personal or family website;
- someone interested in WordPress but who would rather understand the hosting beneath it;
- a home-lab owner who wants to add a properly separated web application;
- a learner who wants to understand how DNS, TLS, reverse proxies, containers and databases fit together.

You do not need to be an ISP engineer or an enterprise architect.

You should be comfortable following command-line instructions, using SSH and editing configuration files. The guide explains the purpose of the commands, but networking is part of hosting: you will need to understand or arrange the network services that make your site reachable.

# What this repository is — and is not

**It is:**

- a guided, reproducible installation from a freshly imaged Raspberry Pi;
- a practical example of layered hosting architecture;
- a working WordPress and MariaDB deployment;
- a reference for storage layout, secrets, container networks and reverse-proxy integration;
- a starting point that can be adapted to other CMS-backed websites.

**It is not:**

- a one-click installer that hides every decision;
- a managed hosting service;
- a high-availability cluster or enterprise production platform;
- a complete guide to configuring every router, DNS provider, ISP or reverse proxy;
- a replacement for understanding your own Internet connection and firewall.

A home-hosted website also depends on the capabilities of your Internet connection. Dynamic public addresses can be handled with Dynamic DNS. Carrier-grade NAT (CGNAT), inbound filtering or an ISP policy that blocks hosting may require a different edge design, such as an externally hosted reverse proxy or tunnel. Do not assume that a public hostname alone makes a home server reachable.

# Follow the installation

The guide is designed to be followed in order, starting with an unused microSD card or supported SSD and ending with a working WordPress site.

1. [Project overview and architecture](docs/01-overview-and-architecture.md)
2. [Prepare the Raspberry Pi with Raspberry Pi Imager](docs/02-raspberry-pi-imager.md)
3. [First boot and base operating-system setup](docs/03-first-boot.md)
4. [Install Docker Engine and Compose](docs/04-install-docker.md)
5. [Prepare host directories, storage and secrets](docs/05-host-layout-and-storage.md)
6. [Deploy WordPress and MariaDB](docs/06-deploy-wordpress.md)
7. [Integrate DNS, firewall and an existing reverse proxy](docs/07-reverse-proxy-and-dns.md)
8. [Operations, updates and backups](docs/08-operations-and-backups.md)
9. [Troubleshooting](docs/09-troubleshooting.md)

You can read the architecture chapter before installing anything. It explains the destination so that the steps that follow have context.

# Tested baseline

The first working installation used:

| Component | Tested baseline |
|---|---|
| Hardware | Raspberry Pi 4 Model B, 8 GB |
| Processor architecture | ARM64 (`aarch64`) |
| Operating system | Raspberry Pi OS Lite 64-bit, Debian 13 (Trixie) |
| Docker Engine | 29.10.2 |
| Docker Compose plugin | 5.8.1 |
| WordPress image | `wordpress:7.2.0-php8.5-apache` |
| MariaDB image | `mariadb:11.8.10` |
| Reverse proxy | Nginx on a separate Debian-based Raspberry Pi |

These versions document the original working deployment. They are not a promise that the same tags will remain current indefinitely. Check the upstream documentation before a new installation or upgrade, and keep the versions you deploy explicitly pinned rather than silently following `latest`.

The Raspberry Pi 5 is an intended target, but the initial end-to-end commissioning was performed on a Pi 4. A fresh Pi 5 installation still needs to be tested and recorded.

# Before you begin

You will need:

- A Raspberry Pi 4 or Raspberry Pi 5.
- A suitable, reliable power supply.
- A microSD card for initial commissioning; an SSD is recommended for a long-lived CMS and database.
- A computer with [Raspberry Pi Imager](https://www.raspberrypi.com/software/).
- Wired Ethernet where practical.
- Access to your router to create a DHCP reservation for the Pi.
- An SSH client.
- A domain name and DNS provider if you want public access.
- An existing reverse proxy, or a plan for providing the public HTTPS edge.
- An Internet connection that permits inbound access, or an alternative edge design if it does not.

You do not need to use the same DNS provider, router, subnet, domain or reverse proxy used by the reference installation. Replace example values with values appropriate to your own environment.

# A few principles worth keeping

- Keep the Raspberry Pi origin behind a firewall and reverse proxy where possible.
- Permit only the reverse proxy to reach the published WordPress origin port once commissioning is complete.
- Never publish MariaDB's port.
- Keep secrets and private configuration out of Git.
- Keep persistent application data outside containers.
- Back up both the database and the WordPress files.
- Treat Docker access as privileged: membership of the `docker` group is effectively root-level access. This guide uses `sudo docker ...`.
- Test backups by restoring them. A backup that has never been restored is an assumption, not a recovery plan.

# Repository structure

```text
rpi-web-host/
|-- README.md
|-- LICENSE
|-- .gitignore
|-- .editorconfig
|-- docs/
|   |-- 01-overview-and-architecture.md
|   |-- 02-raspberry-pi-imager.md
|   |-- 03-first-boot.md
|   |-- 04-install-docker.md
|   |-- 05-host-layout-and-storage.md
|   |-- 06-deploy-wordpress.md
|   |-- 07-reverse-proxy-and-dns.md
|   |-- 08-operations-and-backups.md
|   `-- 09-troubleshooting.md
|-- deploy/
|   `-- wordpress/
|       |-- compose.yaml
|       `-- .env.example
`-- scripts/
    `-- backup-wordpress.sh
```

# More than a Raspberry Pi project

This repository sits alongside the other projects in the MaliMrav collection, but it solves a different problem.

- The [MaliMrav Library](https://malimrav.github.io/) is where structured knowledge and project documentation are published.
- [Telemetry](https://github.com/MaliMrav/Telemetry) explores architecture and design reasoning in embedded systems.
- **Raspberry Pi Web Host** explores the architecture of a small, self-hosted application platform.

The technologies are different. The questions are familiar:

- What responsibility belongs in each layer?
- Where should data live?
- Which components need to communicate?
- What should be exposed, and what should remain private?
- How do we make the system understandable to the next person who has to maintain it?

The aim is not simply to make a website appear on the Internet. It is to build a platform whose structure makes sense.

# Why I built this

I wanted more freedom than a static publishing workflow could give me for the websites I had in mind. A spare Raspberry Pi offered an opportunity to build that capability at home, but I didn't want to treat the installation as a collection of unrelated commands.

I wanted to understand the complete path: from a visitor entering a domain name, through DNS and the network edge, across the reverse proxy, into the application, through to the database and the persistent files that make the site its own.

This repository is the record of that journey, turned into a guide that someone else can follow.

If it saves another enthusiast from days of joining together scattered instructions — and helps them understand the architecture while doing it — then publishing it was worthwhile.

> **Good architecture should feel inevitable.**
>
> **Knowledge should awaken curiosity.**

And perhaps, somewhere along the way, the reader will have that same little moment:

**"Ahh… now I understand why."**

---

## Official documentation

- [Raspberry Pi Imager](https://www.raspberrypi.com/documentation/computers/imager.html)
- [Raspberry Pi getting started](https://www.raspberrypi.com/documentation/computers/getting-started.html)
- [Docker Engine on Debian](https://docs.docker.com/engine/install/debian/)
- [Docker Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Docker port publishing](https://docs.docker.com/engine/network/port-publishing/)
- [WordPress official Docker image](https://hub.docker.com/_/wordpress)
- [MariaDB official Docker image](https://hub.docker.com/_/mariadb)
- [Let's Encrypt challenge types](https://letsencrypt.org/docs/challenge-types/)

## Contributing

Corrections, tested variations and improvements are welcome. If you have a different Raspberry Pi model, storage device, reverse proxy or network design, explain the environment and the change you tested.

Please do not include passwords, private keys, public IP addresses, private LAN details, unredacted configuration files or backups containing personal data in issues or pull requests.
