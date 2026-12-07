# 1. Redireccion de HTTP a HTTPS en apolo.olimpo.test
GET http://apolo.olimpo.test/
[Options]
resolve: apolo.olimpo.test:80:192.168.57.11
HTTP 302
[Asserts]
header "Location" == "https://apolo.olimpo.test/"

# 2. Acceso HTTPS a la pagina principal de Apolo
GET https://apolo.olimpo.test/apolo.html
[Options]
insecure: true
resolve: apolo.olimpo.test:443:192.168.57.11
HTTP 200
[Asserts]
body contains "Apolo site"

# 3. Listado de directorio permitido por HTTPS en Apolo
GET https://apolo.olimpo.test/
[Options]
insecure: true
resolve: apolo.olimpo.test:443:192.168.57.11
HTTP 200
[Asserts]
body contains "Index of /"
body contains "apolo.html"

# 4. Pagina de error 404 personalizada por HTTPS en Apolo
GET https://apolo.olimpo.test/noexiste.html
[Options]
insecure: true
resolve: apolo.olimpo.test:443:192.168.57.11
HTTP 404
[Asserts]
body contains "Resource not found on apolo.olimpo.test"

# 5. Pagina de estado del servidor (mod_status) por HTTPS en Apolo
GET https://apolo.olimpo.test/server-status?auto
[Options]
insecure: true
resolve: apolo.olimpo.test:443:192.168.57.11
HTTP 200
[Asserts]
body contains "Total Accesses"
body contains "BusyWorkers"
body contains "IdleWorkers"