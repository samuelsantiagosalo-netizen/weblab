#!/bin/bash
set -ex


# Copiar ficheros de configuración de Apache
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf
cp /vagrant/files/atenea.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/atenea.olimpo.test.conf


# Crear directorios de Apolo y copiar sus archivos
mkdir -p /var/www/apolo.olimpo.test/privado
cp /vagrant/files/apolo.olimpo.test/privado/.htaccess /var/www/apolo.olimpo.test/privado/.htaccess
cp /vagrant/files/apolo.olimpo.test/privado/index.html /var/www/apolo.olimpo.test/privado/index.html


mkdir -p /var/www/apolo.olimpo.test/solo-ip
cp /vagrant/files/apolo.olimpo.test/solo-ip/index.html /var/www/apolo.olimpo.test/solo-ip/index.html

mkdir -p /var/www/apolo.olimpo.test/solo-dominio
cp /vagrant/files/apolo.olimpo.test/solo-dominio/index.html /var/www/apolo.olimpo.test/solo-dominio/index.html

# Crear fichero de contraseñas con Bcrypt (-B) sin pedir clave interactivamente (-b)
htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno Usuario1.
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

# Activar sitio, comprobar sintaxis y recargar Apache
a2ensite apolo.olimpo.test.conf
apache2ctl configtest
systemctl reload apache2


