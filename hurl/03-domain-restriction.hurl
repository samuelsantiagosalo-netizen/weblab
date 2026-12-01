# Desde el host (fuera de olimpo.test), el acceso debe ser 200 OK
GET http://192.168.57.11/solo-dominio/
Host: apolo.olimpo.test
HTTP 200
[Asserts]
body contains "Acceso permitido"