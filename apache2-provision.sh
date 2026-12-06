#!/bin/bash
set -e

cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/

a2ensite apolo.olimpo.test.conf
a2ensite atenea.olimpo.test.conf

apache2ctl configtest
systemctl restart apache2
