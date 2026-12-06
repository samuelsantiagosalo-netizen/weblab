# Web Lab 3 - Acceso web seguro (HTTPS)

En esta práctica se configura el acceso web seguro mediante **HTTPS** en el servidor Apache (`mercurio.olimpo.test`) para los sitios virtuales `apolo.olimpo.test` y `atenea.olimpo.test`. El despliegue incluye la configuración de un cortafuegos con **UFW**, la generación de un certificado autofirmado con extensión **SAN** mediante **OpenSSL**, el aseguramiento de permisos de las claves, la redirección automática de HTTP (`80`) a HTTPS (`443`), la automatización completa en `apache2-provision.sh` y la validación mediante pruebas **Hurl**.

---

## 1. Entorno y estructura del proyecto

Partiendo del entorno base de Vagrant con dos máquinas virtuales Debian Bookworm en la red privada `192.168.57.0/24`:

- **Servidor DNS (`ns1.olimpo.test` — `192.168.57.10`):** Resuelve `olimpo.test`, `mercurio.olimpo.test` y los alias CNAME `apolo.olimpo.test` y `atenea.olimpo.test`.
- **Servidor Web (`mercurio.olimpo.test` — `192.168.57.11`):** Ejecuta Apache2 sirviendo ambos sitios virtuales.

Para mantener una estructura limpia y no exponer ficheros de configuración dentro de los `DocumentRoot`, todos los ficheros de configuración de Apache y OpenSSL se almacenan en `files/mercurio.olimpo.test/`:

- `olimpo.cnf`: plantilla de OpenSSL con extensión SAN.
- `apolo.olimpo.test.conf` y `apolo.olimpo.test.ssl.conf`: redirección HTTP y sitio HTTPS de Apolo.
- `atenea.olimpo.test.conf` y `atenea.olimpo.test.ssl.conf`: redirección HTTP y sitio HTTPS de Atenea.

---

## 2. Pre-requisitos y configuración del cortafuegos (UFW)

Antes de habilitar HTTPS, se verifica la resolución DNS de ambos dominios desde `mercurio` y se instala el cortafuegos **UFW** abriendo únicamente los puertos necesarios (`SSH` y tráfico web HTTP/HTTPS).

En Debian Bookworm, el perfil de UFW para los puertos `80` y `443` se denomina `"WWW Full"` (equivalente a `"Apache Full"` en Ubuntu):

```
sudo apt update
sudo apt install -y ufw
sudo ufw allow ssh
sudo ufw allow "WWW Full"
sudo ufw enable
sudo ufw status
```

![Estado del cortafuegos UFW](img/01-instalar-cortafuegos-abrir-puertos.png)

---

## 3. Habilitación de `mod_ssl` y creación del certificado SSL

Primero se habilita el módulo SSL de Apache y se reinicia el servicio para cargarlo:

```
sudo a2enmod ssl
sudo systemctl restart apache2
```

![Habilitación del módulo mod_ssl](img/02-habilitar-modssl.png)

A continuación se crea el fichero `files/mercurio.olimpo.test/olimpo.cnf` para generar el certificado autofirmado de forma no interactiva (`prompt = no`) e incluir la extensión **Subject Alternative Name (SAN)** con `DNS.1 = *.olimpo.test` y `DNS.2 = olimpo.test`. De este modo un único certificado cubre tanto `apolo.olimpo.test` como `atenea.olimpo.test`:

```
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/olimpo.test.key \
  -out /etc/ssl/certs/olimpo.test.crt \
  -config /vagrant/files/mercurio.olimpo.test/olimpo.cnf
```

Se comprueba que el campo SAN quedó grabado correctamente:

```
openssl x509 -in /etc/ssl/certs/olimpo.test.crt -noout -text | grep -A 2 "Subject Alternative Name"
```

![Creación del certificado SSL y verificación SAN](img/03-creacion-certificado-ssl.png)

### Asegurar los ficheros de claves

Se aplican permisos restrictivos para proteger la clave privada (`640`, propiedad de `root:ssl-cert`) y dejar el certificado público legible (`644`, propiedad de `root:root`):

```
sudo chown root:ssl-cert /etc/ssl/private/olimpo.test.key
sudo chmod 640 /etc/ssl/private/olimpo.test.key
sudo chown root:root /etc/ssl/certs/olimpo.test.crt
sudo chmod 644 /etc/ssl/certs/olimpo.test.crt
```

---

## 4. Configuración HTTPS y redirección en `apolo.olimpo.test`

Se crea el VirtualHost seguro `apolo.olimpo.test.ssl.conf` escuchando en `*:443` con `SSLEngine on`, apuntando a `/etc/ssl/certs/olimpo.test.crt` y `/etc/ssl/private/olimpo.test.key`, y exigiendo cifrado en su directorio mediante `SSLRequireSSL`. También se mantienen sus páginas de error personalizadas (`403` y `404`).

Además, se modifica `apolo.olimpo.test.conf` en el puerto `80` para redirigir automáticamente todo el tráfico HTTP a HTTPS:

```apache
<VirtualHost *:80>
    ServerName apolo.olimpo.test
    Redirect / https://apolo.olimpo.test/
</VirtualHost>
```

Tras copiar los ficheros a `/etc/apache2/sites-available/`, habilitar el sitio SSL con `a2ensite`, validar con `apache2ctl configtest` y recargar Apache, se comprueba el acceso seguro y la redirección automática en el navegador:

![Funcionamiento HTTPS de apolo.olimpo.test](img/04-funcionamiento-apolo-olimpo.png)

---

## 5. Configuración HTTPS y redirección en `atenea.olimpo.test`

Se repite el proceso para `atenea.olimpo.test` reutilizando el mismo certificado wildcard con SAN (`*.olimpo.test`):

- En `atenea.olimpo.test.ssl.conf` (`*:443`) se activa SSL, se exige cifrado con `SSLRequireSSL` y se mantiene `Options -Indexes` para seguir bloqueando el listado de directorios (`403 Forbidden`).
- En `atenea.olimpo.test.conf` (`*:80`) se añade `Redirect / https://atenea.olimpo.test/`.

![Comprobación HTTPS de atenea.olimpo.test](img/05-comprobacion-olimpo-atenea.png)

---

## 6. Automatización y prueba de reproducibilidad

Todos los pasos anteriores (instalación de UFW, `ssl-cert` y OpenSSL, apertura de puertos, activación de `mod_ssl`, generación del certificado con `olimpo.cnf`, permisos, copia de los 4 ficheros `.conf`, habilitación de sitios y reinicio de Apache) se han automatizado en **`apache2-provision.sh`**.

Para verificar que la infraestructura es completamente reproducible desde cero en cualquier equipo, se destruyen y reconstruyen ambas máquinas virtuales:

```
vagrant destroy -f
vagrant up dns
vagrant up web
```

---

## 7. Comprobación automatizada con Hurl

En la carpeta `hurl/` se incluyen dos baterías de pruebas (`hurl/apolo.hurl` y `hurl/atenea.hurl`) configuradas con `resolve:` e `insecure: true` para que puedan ejecutarse directamente desde cualquier anfitrión sin modificar `/etc/hosts` y aceptando el certificado autofirmado.

Las pruebas verifican en ambos sitios:
1. Redirección `302 Found` de `http://` a `https://`.
2. Respuesta `200 OK` por HTTPS en `apolo.html` y `atenea.html`.
3. Listado de directorios permitido (`200 OK`) en Apolo y bloqueado (`403 Forbidden`) en Atenea.
4. Páginas de error `404 Not Found` personalizadas por HTTPS.

Ejecución de las pruebas:

```
hurl --test hurl/*.hurl
```
