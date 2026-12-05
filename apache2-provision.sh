#!/bin/bash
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


