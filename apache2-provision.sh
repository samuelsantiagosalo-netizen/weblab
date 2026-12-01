#!/bin/bash
set -ex

# Copiar ficheros de configuración de apache2 que incluyen:
#
# - apache2.conf,(lo ignoramos)
# - apolo.olimpo.test.conf
# - atenea.olimpo.test.conf
#
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
cp /vagrant/files/atenea.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/
#
# Habilitar los servidores virtuales
#
a2ensite apolo.olimpo.test.conf
a2ensite atenea.olimpo.test.conf
#
# Reiniciar el servicio 
#
systemctl restart apache2


#  Crear el directorio privado de Apolo 
mkdir -p /var/www/apolo.olimpo.test/privado

#  Copiar la configuración del sitio, el .htaccess y la página de prueba desde /vagrant/files
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf
cp /vagrant/files/apolo.olimpo.test/privado/.htaccess /var/www/apolo.olimpo.test/privado/.htaccess
cp /vagrant/files/apolo.olimpo.test/privado/index.html /var/www/apolo.olimpo.test/privado/index.html

#  Crear el archivo de contraseñas sin pedir clave interactivamente (-b) usando Bcrypt (-B)
htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno alumno
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

#  Activar el sitio, comprobar sintaxis y recargar Apache
a2ensite apolo.olimpo.test.conf
apache2ctl configtest
systemctl reload apache2

#  Creacion del usuario alumno
htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno Usuario1.
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

# más configuracion de apolo solo ip 
mkdir -p /var/www/apolo.olimpo.test/solo-ip
cp /vagrant/files/apolo.olimpo.test/solo-ip/index.html /var/www/apolo.olimpo.test/solo-ip/index.html
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf
a2ensite apolo.olimpo.test.conf
apache2ctl configtest
systemctl reload apache2

# más configuracion de apolo solo dominio
mkdir -p /var/www/apolo.olimpo.test/solo-dominio
cp /vagrant/files/apolo.olimpo.test/solo-dominio/index.html /var/www/apolo.olimpo.test/solo-dominio/index.html
cp /vagrant/files/apolo.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/apolo.olimpo.test.conf
a2ensite apolo.olimpo.test.conf
apache2ctl configtest
systemctl reload apache2



