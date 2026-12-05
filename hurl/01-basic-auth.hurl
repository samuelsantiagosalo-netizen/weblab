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