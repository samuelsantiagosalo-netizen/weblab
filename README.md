# Web Lab 2 - Apache Authentication and Access Control  
**Branch:** `web-lab-2`

In this lab I continue from Web Lab 1 and add access control and authentication rules to the `apolo.olimpo.test` virtual host in Apache. The main goals are to configure Basic Authentication with `.htaccess`, block access by IP address, block access by domain name, automate the Apache setup with Vagrant, and verify everything using `curl` and Hurl.

## 1. Lab environment and project structure

The lab runs on two Debian 12 virtual machines managed with Vagrant inside the private network `192.168.57.0/24`, plus the host machine:

| Machine | Hostname | IP Address | Role |
|---|---|---|---|
| `dns` | `ns1.olimpo.test` | `192.168.57.10` | DNS server (BIND9) and internal client |
| `web` | `mercurio.olimpo.test` | `192.168.57.11` | Apache web server (`apolo` and `atenea`) |
| `host` | Local PC | `192.168.57.1` | External client (outside `olimpo.test`) |

In the `Vagrantfile`, the local website directories `files/apolo.olimpo.test` and `files/atenea.olimpo.test` are mounted directly to `/var/www/apolo.olimpo.test` and `/var/www/atenea.olimpo.test` using `synced_folder`.

The main files used in this lab are:

- `Vagrantfile`: defines the `dns` and `web` machines, private IPs, synced folders, and provisioners.
- `apache2-provision.sh`: automates the Apache configuration, password file creation, and service restart.
- `files/mercurio.olimpo.test/apolo.olimpo.test.conf`: VirtualHost configuration with the new security rules.
- `files/apolo.olimpo.test/privado/.htaccess`: Basic Authentication rules for the private folder.
- `hurl/`: contains the three automated Hurl test files (`01-basic-auth.hurl`, `02-ip-restriction.hurl`, `03-domain-restriction.hurl`).

## 2. Starting checks

Before making any changes, I started both virtual machines with:

```
vagrant up
```

Then I checked that DNS resolution from Web Lab 1 was still working properly for both domains:

```
dig apolo.olimpo.test +short
dig atenea.olimpo.test +short
```

Both `apolo.olimpo.test` and `atenea.olimpo.test` resolved to `mercurio.olimpo.test` (`192.168.57.11`).

![Initial DNS check](img/11-ambos-dig-inicio-.png)

## 3. Basic Authentication with .htaccess

The first task was to protect a private directory on the Apolo website so only authenticated users can see its content.

### Directory and VirtualHost configuration

I created the folder `files/apolo.olimpo.test/privado` and added an `index.html` file inside it with the text:

```html
Contenido privado de Apolo
```

Next, I edited `files/mercurio.olimpo.test/apolo.olimpo.test.conf` to allow `.htaccess` authentication rules inside `/var/www/apolo.olimpo.test/privado`:

```apache
<Directory /var/www/apolo.olimpo.test/privado>
    AllowOverride AuthConfig
    Require all granted
</Directory>
```

I used `AllowOverride AuthConfig` so Apache only allows authentication directives in `.htaccess` and not every possible Apache setting.

### Creating the password file and .htaccess

Inside the `web` machine, I created the password file `/etc/apache2/.htpasswd-apolo` for the user `alumno` using bcrypt encryption (`-B`). I saved it inside `/etc/apache2/` instead of `/var/www/` so nobody can download it from the browser:

```
sudo htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno Usuario1.
sudo chown root:www-data /etc/apache2/.htpasswd-apolo
sudo chmod 640 /etc/apache2/.htpasswd-apolo
```

With `root:www-data` and `640`, Apache can read the file, `root` can edit it, and other users have no access.

Then I created `files/apolo.olimpo.test/privado/.htaccess` with these lines:

```apache
AuthType Basic
AuthName "Acceso privado de Apolo"
AuthUserFile /etc/apache2/.htpasswd-apolo
Require valid-user
```

Finally, I copied the updated site configuration to `/etc/apache2/sites-available/`, checked the syntax with `apache2ctl configtest`, and reloaded Apache.

### Testing Basic Authentication

First, I tested the private URL without sending any username or password:

```
curl -i http://apolo.olimpo.test/privado/
```

Apache returned `401 Unauthorized` along with the `WWW-Authenticate: Basic` header.

![Basic auth check without credentials](img/12-comprobacion1.png)

Next, I tested with the user `alumno`:

```
curl -i -u alumno http://apolo.olimpo.test/privado/
```

With the correct password, Apache returned `200 OK` and showed `Contenido privado de Apolo`. With an incorrect password, it returned `401 Unauthorized`.

![Basic auth check with credentials](img/13-comprobacion2.png)

## 4. Blocking access by IP address

The second task was to create a folder called `solo-ip` where the host machine (`192.168.57.1`) is blocked, while other machines like the DNS server (`192.168.57.10`) can still enter.

I created `files/apolo.olimpo.test/solo-ip/index.html` with the text `Acceso permitido desde esta IP` and added this block to `files/mercurio.olimpo.test/apolo.olimpo.test.conf`:

```apache
<Directory /var/www/apolo.olimpo.test/solo-ip>
    <RequireAll>
        Require all granted
        Require not ip 192.168.57.1
    </RequireAll>
</Directory>
```

I also kept the custom 403 error message in the VirtualHost:

```apache
ErrorDocument 403 "You do not have permission to access apolo.olimpo.test"
```

### Testing IP restriction

From the host machine (`192.168.57.1`), I sent a request directly to the web server IP using the `Host` header so Apache selects the `apolo.olimpo.test` VirtualHost:

```
curl -i -H "Host: apolo.olimpo.test" http://192.168.57.11/solo-ip/
```

Apache blocked the request and returned `403 Forbidden` with the custom message.

![IP restriction test from host](img/14-comprobar-acceso-host.png)

Then I ran the test from the DNS virtual machine (`192.168.57.10`):

```
curl -i http://apolo.olimpo.test/solo-ip/
```

Because its IP is not `192.168.57.1`, Apache returned `200 OK` and showed the page content.

![IP restriction test from DNS VM](img/15-comprobacion-desde-dns.png)

## 5. Blocking access by domain name

The third task was to create a folder called `solo-dominio` and block any client that belongs to the `olimpo.test` domain, while allowing external clients like the host machine.

I created `files/apolo.olimpo.test/solo-dominio/index.html` with the text:

```
Acceso permitido
```

### Checking reverse and forward DNS

For `Require not host` to work in Apache, the web server must be able to resolve the client IP to a hostname (reverse DNS / PTR) and then resolve that hostname back to the same IP (forward DNS / A). I checked this from the `web` machine for `192.168.57.10`:

```
dig -x 192.168.57.10 +short
dig ns1.olimpo.test +short
```

The reverse lookup returned `ns1.olimpo.test.` and the forward lookup returned `192.168.57.10`.

![Reverse and forward DNS check from web VM](img/16-resolucion-inversa-directa-web.png)

### Configuring and testing domain restriction

I added the following block to `files/mercurio.olimpo.test/apolo.olimpo.test.conf`:

```apache
<Directory /var/www/apolo.olimpo.test/solo-dominio>
    <RequireAll>
        Require all granted
        Require not host olimpo.test
    </RequireAll>
</Directory>
```

From the DNS machine (`ns1.olimpo.test`), Apache identified the client as part of `olimpo.test` and returned `403 Forbidden`:

```
curl -i http://apolo.olimpo.test/solo-dominio/
```

![Domain restriction test from DNS VM](img/17-acceso-solo-dominio-dns-403-forbidden.png)

From the host machine (which does not belong to `olimpo.test`), Apache returned `200 OK` and displayed `Acceso permitido`:

```
curl -i -H "Host: apolo.olimpo.test" http://192.168.57.11/solo-dominio/
```

![Domain restriction test from host](img/18-acceso-solo-dominio-host-200-ok.png)

## 6. Automation with Vagrant

To make sure the whole configuration is applied automatically without manual steps, I updated `apache2-provision.sh`.

Since `files/apolo.olimpo.test` and `files/atenea.olimpo.test` are already mounted via `synced_folder` in the `Vagrantfile`, the script does not need to copy the HTML or `.htaccess` files manually. It copies both VirtualHost configs from `files/mercurio.olimpo.test/`, enables `auth_basic`, generates `.htpasswd-apolo` with bcrypt, sets the permissions, enables both sites, checks the syntax, and restarts Apache:

```
#!/bin/
set -e

# Copiar configuraciones de Apolo y Atenea
cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf
cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/atenea.olimpo.test.conf

# Asegurar módulo y crear fichero de contraseñas con Bcrypt (-B)
a2enmod auth_basic
htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno Usuario1.
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

# Activar ambos sitios, comprobar sintaxis y reiniciar Apache
a2ensite apolo.olimpo.test.conf
a2ensite atenea.olimpo.test.conf
apache2ctl configtest
systemctl restart apache2
```

I tested the full provisioning from scratch with:

```
vagrant destroy -f
vagrant up
```

Apache reported `Syntax OK` and both sites loaded cleanly.

## 7. Automated tests with Hurl

To test the three security rules automatically from the host machine, I created three `.hurl` files inside the `hurl/` directory.

### `hurl/01-basic-auth.hurl`

```
# 1. Sin credenciales debe devolver 401 Unauthorized
GET http://192.168.57.11/privado/
Host: apolo.olimpo.test
HTTP 401

# 2. Con usuario alumno y contraseña debe devolver 200 OK y el contenido esperado
GET http://192.168.57.11/privado/
Host: apolo.olimpo.test
[BasicAuth]
alumno:Usuario1.
HTTP 200
[Asserts]
body contains "Contenido privado de Apolo"
```

### `hurl/02-ip-restriction.hurl`

```
# Desde el host (192.168.57.1), la petición por IP con Host apolo.olimpo.test debe dar 403 Forbidden
GET http://192.168.57.11/solo-ip/
Host: apolo.olimpo.test
HTTP 403
```

### `hurl/03-domain-restriction.hurl`

```
# Desde el host (fuera de olimpo.test), el acceso debe ser 200 OK
GET http://192.168.57.11/solo-dominio/
Host: apolo.olimpo.test
HTTP 200
[Asserts]
body contains "Acceso permitido"
```

### Running the Hurl test suite

I ran all three test files together from the project folder:

```
hurl --test hurl/01-basic-auth.hurl hurl/02-ip-restriction.hurl hurl/03-domain-restriction.hurl
```

First test execution:

![Hurl test run](img/19-hurls.png)

After cleaning up `apache2-provision.sh` and rebuilding the machines, I ran the full Hurl test suite again. All 3 files (4 requests in total) passed with `100.0%` success and `0` failures:

![Final Hurl verification](img/20-comprobacion-final-hurl-.png)
