#!/bin/bash
set -e

# 1. Instalar cortafuegos, paquete ssl-cert, openssl, curl y apachetop
DEBIAN_FRONTEND=noninteractive apt-get install -y ufw ssl-cert openssl curl apachetop

# 2. Configurar y activar el cortafuegos UFW (SSH + HTTP/HTTPS)
ufw allow ssh
ufw allow "WWW Full"
ufw --force enable

# 3. Habilitar los módulos SSL y status en Apache
a2enmod ssl
a2enmod status

# 4. Generar clave privada y certificado autofirmado con SAN
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/olimpo.test.key \
  -out /etc/ssl/certs/olimpo.test.crt \
  -config /vagrant/files/mercurio.olimpo.test/olimpo.cnf

# 5. Asegurar permisos de la clave privada y del certificado
chown root:ssl-cert /etc/ssl/private/olimpo.test.key
chmod 640 /etc/ssl/private/olimpo.test.key
chown root:root /etc/ssl/certs/olimpo.test.crt
chmod 644 /etc/ssl/certs/olimpo.test.crt

# 6. Copiar VirtualHosts HTTP y HTTPS desde el repositorio a Apache
cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf /etc/apache2/sites-available/
cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/
cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.ssl.conf /etc/apache2/sites-available/

# 7. Habilitar todos los sitios virtuales (redirección HTTP y sitios HTTPS)
a2ensite apolo.olimpo.test.conf
a2ensite apolo.olimpo.test.ssl.conf
a2ensite atenea.olimpo.test.conf
a2ensite atenea.olimpo.test.ssl.conf

# 8. Validar sintaxis y reiniciar Apache
apache2ctl configtest
systemctl restart apache2
