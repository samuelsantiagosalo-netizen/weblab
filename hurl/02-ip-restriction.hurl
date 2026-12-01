# Desde el host (192.168.57.1), la petición por IP con Host apolo.olimpo.test debe dar 403 Forbidden
GET http://192.168.57.11/solo-ip/
Host: apolo.olimpo.test
HTTP 403