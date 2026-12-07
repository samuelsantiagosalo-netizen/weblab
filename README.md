# Web Lab 4 - Apache Monitoring Tests

In this lab, we add monitoring tools and checks to our Apache web server (`mercurio.olimpo.test`). This branch (`web-lab-4`) starts from the HTTPS configuration created in `web-lab-3` for `apolo.olimpo.test` and `atenea.olimpo.test`.

The main goals of this practice are to enable the `mod_status` module, automate the installation of monitoring tools in `apache2-provision.sh`, inspect key server metrics and log files, and verify everything automatically with **Hurl**.

---

## 1. Environment and Project Structure

The environment runs on Vagrant with two Debian Bookworm virtual machines inside the private network `192.168.57.0/24`:

- **DNS Server (`ns1.olimpo.test` — `192.168.57.10`):** Resolves `olimpo.test`, `mercurio.olimpo.test`, and the CNAME aliases `apolo.olimpo.test` and `atenea.olimpo.test`.
- **Web Server (`mercurio.olimpo.test` — `192.168.57.11`):** Runs Apache2 with UFW enabled, HTTPS (self-signed SAN certificate), and automatic HTTP-to-HTTPS redirection.

Repository layout:

```
.
├── Vagrantfile
├── apache2-provision.sh
├── dns-provision.sh
├── files/
│   ├── apolo.olimpo.test/        # Apolo web content and 404 page
│   ├── atenea.olimpo.test/       # Atenea web content and 404 page
│   ├── mercurio.olimpo.test/     # Apache VirtualHosts (.conf and .ssl.conf), olimpo.cnf, resolv.conf
│   └── ns1.olimpo.test/          # BIND9 configuration and DNS zones
├── hurl/
│   ├── apolo.hurl                # Automated tests for Apolo (including /server-status)
│   └── atenea.hurl               # Automated tests for Atenea
├── img/                          # Evidence screenshots for Web Lab 4
└── README.md
```

---

## 2. Initial Configuration: Enabling `mod_status` and Automation

### Configuring `/server-status` in the HTTPS VirtualHost

In this project, `apolo.olimpo.test.conf` (port `80`) only redirects all HTTP requests to HTTPS, while the real site configuration and logs are inside `files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf` (port `443`). Because of this, we add the `<Location "/server-status">` block inside the `<VirtualHost *:443>` section of `apolo.olimpo.test.ssl.conf`:

```
<Location "/server-status">
    SetHandler server-status
    Require local
    Require ip 192.168.57.0/24
</Location>
```

Using `Require local` and `Require ip 192.168.57.0/24` protects the status page so only the server itself and machines on our private network can access it.

### Updating `apache2-provision.sh`

To keep the setup fully automated, we updated `apache2-provision.sh` to install `apachetop`, enable the `status` module, check the Apache syntax, and restart the service:

```
# Install firewall, SSL packages, curl, and apachetop
DEBIAN_FRONTEND=noninteractive apt-get install -y ufw ssl-cert openssl curl apachetop

# Enable SSL and status modules
a2enmod ssl
a2enmod status

# Check syntax and restart Apache
apache2ctl configtest
systemctl restart apache2
```

### Checking `mod_status` with `curl` and a Web Browser

From `mercurio.olimpo.test`, we verify the machine-readable status endpoint over HTTPS using `curl -k` (to accept the self-signed certificate):

```
curl -k [https://apolo.olimpo.test/server-status?auto](https://apolo.olimpo.test/server-status?auto)
```

Because the output is long, it is captured across two screenshots showing metrics such as `Total Accesses`, `Total kBytes`, `ServerUptimeSeconds`, `BusyWorkers`, and `IdleWorkers`:

![mod_status output with curl - part 1](img/01-mod-status-curl.png)

![mod_status output with curl - part 2](img/02-mod-status-curl.png)

We also check the human-readable status page directly in the web browser at `https://apolo.olimpo.test/server-status`:

![Apache server-status page in the browser](img/03-mod-status-navegador.png)

---

## 3. Key Apache Monitoring Metrics

Before checking the metrics, we generate some sample traffic on `apolo.olimpo.test` (valid `200` requests, `404` errors, and requests using bot User-Agents) so the logs contain real data:

```
for i in {1..10}; do curl -ks [https://apolo.olimpo.test/apolo.html](https://apolo.olimpo.test/apolo.html) > /dev/null; done
for i in {1..3}; do curl -ks [https://apolo.olimpo.test/noexiste.html](https://apolo.olimpo.test/noexiste.html) > /dev/null; done
curl -ks -A "Googlebot/2.1 (+[http://www.google.com/bot.html](http://www.google.com/bot.html))" [https://apolo.olimpo.test/apolo.html](https://apolo.olimpo.test/apolo.html) > /dev/null
curl -ks -A "Bingbot/2.0" [https://apolo.olimpo.test/apolo1.txt](https://apolo.olimpo.test/apolo1.txt) > /dev/null
```

### Request Performance, Active Connections, and Error Rates

We run the following commands inside `mercurio.olimpo.test` to check HTTP status codes, active TCP connections on ports `80` and `443`, and `5xx`/`4xx` error counts:

```
# Most common HTTP status codes
sudo awk '{print $9}' /var/log/apache2/apolo.olimpo.test.access.log | sort | uniq -c | sort -nr | head -10

# Active connections on ports 80 and 443
ss -tan state established '( sport = :80 or dport = :80 or sport = :443 or dport = :443 )' | tail -n +2 | wc -l

# Count 5xx (server) and 4xx (client) errors
sudo grep " 5[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log | wc -l
sudo grep " 4[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log | wc -l
```

![Request status codes, active connections, and error counts](img/04-metricas-solicitudes-conexiones-errores.png)

### CPU and Memory Usage

To monitor the CPU and memory usage of Apache processes in real time, we filter `top` by the `www-data` user:

```
top -u www-data
```

![CPU and memory usage for www-data processes](img/05-top-www-data.png)

### Traffic Spikes and Real-Time Requests

We use `apachetop` on `apolo.olimpo.test.access.log` to watch incoming requests, response codes, and traffic patterns live:

```
sudo apachetop -f /var/log/apache2/apolo.olimpo.test.access.log
```

![Real-time traffic monitoring with apachetop](img/06-apachetop.png)

---

## 4. Supervising Apache Logs

Apache stores access events in `/var/log/apache2/apolo.olimpo.test.access.log` and server problems in `/var/log/apache2/apolo.olimpo.test.error.log`. We use `grep` to look for `5xx` errors or bot traffic, and `tail` to inspect recent entries (or `-f` for live monitoring):

```
# Search for 5xx server errors and bot traffic
sudo grep " 5[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log
sudo grep -i "bot" /var/log/apache2/apolo.olimpo.test.access.log

# Inspect recent entries in access.log and error.log
sudo tail -n 10 /var/log/apache2/apolo.olimpo.test.access.log
sudo tail -n 10 /var/log/apache2/apolo.olimpo.test.error.log
```

![Log supervision using grep and tail](img/07-registros-grep-tail.png..png)

---

## 5. Reproducibility and Automated Testing with Hurl

To make sure the monitoring endpoint works automatically after every rebuild, we added a fifth test case to `hurl/apolo.hurl`:

```
# 5. Server status page (mod_status) over HTTPS on Apolo
GET [https://apolo.olimpo.test/server-status?auto](https://apolo.olimpo.test/server-status?auto)
[Options]
insecure: true
resolve: apolo.olimpo.test:443:192.168.57.11
HTTP 200
[Asserts]
body contains "Total Accesses"
body contains "BusyWorkers"
body contains "IdleWorkers"
```

Finally, we destroyed and rebuilt both virtual machines from scratch to confirm complete reproducibility, and executed the full Hurl test suite (9 total requests across `apolo.hurl` and `atenea.hurl`):

```
vagrant destroy -f
vagrant up dns
vagrant up web
hurl --test hurl/*.hurl
```

All 9 requests passed (`100%` success):

![Automated Hurl test suite results](img/08-hurl-test.png)