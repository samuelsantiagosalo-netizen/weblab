#!/bin/bash
set -e

# Copiar configuración del sitio de Apolo
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf

# Crear fichero de contraseñas con Bcrypt (-B)
htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno Usuario1.
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

# Activar sitio, comprobar sintaxis y recargar Apache
a2ensite apolo.olimpo.test.conf
apache2ctl configtest
systemctl reload apache2


