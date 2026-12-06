# 1. Redireccion de HTTP a HTTPS en atenea.olimpo.test
GET http://atenea.olimpo.test/
[Options]
resolve: atenea.olimpo.test:80:192.168.57.11
HTTP 302
[Asserts]
header "Location" == "https://atenea.olimpo.test/"

# 2. Acceso HTTPS a la pagina principal de Atenea
GET https://atenea.olimpo.test/atenea.html
[Options]
insecure: true
resolve: atenea.olimpo.test:443:192.168.57.11
HTTP 200
[Asserts]
body contains "Atenea site"

# 3. Listado de directorio bloqueado (Options -Indexes) por HTTPS en Atenea
GET https://atenea.olimpo.test/
[Options]
insecure: true
resolve: atenea.olimpo.test:443:192.168.57.11
HTTP 403
[Asserts]
body contains "You do not have permission to access atenea.olimpo.test"

# 4. Pagina de error 404 personalizada por HTTPS en Atenea
GET https://atenea.olimpo.test/noexiste.html
[Options]
insecure: true
resolve: atenea.olimpo.test:443:192.168.57.11
HTTP 404
[Asserts]
body contains "Resource not found on atenea.olimpo.test"