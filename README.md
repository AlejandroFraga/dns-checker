# DNS Checker

Keeps your domain up by watching the server it points to and, if it goes down, pointing the [Cloudflare][cloudflare] DNS record to this server instead

## Table of contents

- [Description](#description)
- [Download and Installation](#download-and-installation)
- [How it works](#how-it-works)
- [Settings](#settings)

## Description

Install it on every server able to serve your domain. Whoever the DNS record points to is the server, and the rest keep checking it.
When the server stops answering, the first checker that notices takes it over by changing the DNS record to its own public IP.
It also works as a dynamic DNS: if the public IP of the server changes, the old IP stops answering and the record is updated.

## Download and Installation

```sh
wget https://raw.githubusercontent.com/AlejandroFraga/dns-checker/main/install.sh -O install.sh
sudo chmod u+x install.sh
./install.sh
```

The installation asks for the domain, the Cloudflare zone id of the domain and a Cloudflare API token with the `Zone - DNS - Edit` permission, and stores them in `.private/data.txt`, only readable by you.
It also adds the checker to `/etc/init.d/start-server.sh`, creating it if no other project did, so it's launched on every server start.

Run `./install.sh` again inside the project folder to change the data (leave a value empty to keep it), and `./uninstall.sh` to remove it.

## How it works

Every check:

1. Gets our public IP. Without it there's no internet connection, so there's nothing to do
2. If the domain already points to us, we are the server and there's nothing to do
3. Checks the server the domain points to through HTTPS. Any answer but a server error (5xx) means it's up
4. After some failed checks in a row, it confirms with the Cloudflare DNS record (free of DNS caches) that the server is really down
5. Takes it over, pointing the DNS record to our IP and waiting for the DNS TTL before checking again

Every take over, or failure to do so, is logged in `logs/`.

The DNS record must be DNS only (not proxied), and there's no automatic failback: whoever holds the record keeps it while it's up.

## Settings

At the top of `checker.sh`:

- `seconds`: Seconds between checks (10)
- `retries`: Failed checks in a row to consider the server down (3)
- `ttl`: Seconds to wait after taking over the server, so the DNS caches are updated (600)


[//]: # (All links)

[cloudflare]: <https://www.cloudflare.com>
