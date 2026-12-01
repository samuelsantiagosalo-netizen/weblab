# 1. Sin credenciales debe devolver 401 Unauthorized
GET http://apolo.olimpo.test/privado/
HTTP 401

# 2. Con usuario alumno y contraseña debe devolver 200 OK y el contenido esperado
GET http://apolo.olimpo.test/privado/
[BasicAuth]
alumno:tu_contraseña_aqui
HTTP 200
[Asserts]
body contains "Contenido privado de Apolo"