## Datos

https://datosabiertos.metropol.gov.co/node/99

### IDEAM

- [Precipitacion](https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Precipitaci-n/s54a-sgyg/explore/query/SELECT%20%60fechaobservacion%60%2C%20%60valorobservado%60%0AWHERE%0A%20%20caseless_one_of%28%60municipio%60%2C%20%22MEDELL%C3%8DN%22%29%0A%20%20AND%20%60fechaobservacion%60%0A%20%20%20%20%20%20%20%20BETWEEN%20%222021-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp%0A%20%20%20%20%20%20%20%20AND%20%222022-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp/page/column_manager), https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Precipitaci-n/s54a-sgyg/about_data

- [Presion Atmosferica](https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Presi-n-Atmosf-rica/62tk-nxj5/explore/query/SELECT%20%60fechaobservacion%60%2C%20%60valorobservado%60%0AWHERE%0A%20%20caseless_one_of%28%60municipio%60%2C%20%22MEDELL%C3%8DN%22%29%0A%20%20AND%20%60fechaobservacion%60%0A%20%20%20%20%20%20%20%20BETWEEN%20%222021-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp%0A%20%20%20%20%20%20%20%20AND%20%222022-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp/page/column_manager), https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Presi-n-Atmosf-rica/62tk-nxj5/about_data

- [Temperatura](https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Temperatura-Ambiente-del-Aire/sbwg-7ju4/explore/query/SELECT%20%60fechaobservacion%60%2C%20%60valorobservado%60%0AWHERE%0A%20%20caseless_one_of%28%60municipio%60%2C%20%22MEDELL%C3%8DN%22%29%0A%20%20AND%20%60fechaobservacion%60%0A%20%20%20%20%20%20%20%20BETWEEN%20%222021-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp%0A%20%20%20%20%20%20%20%20AND%20%222022-10-12T04%3A00%3A00%22%20%3A%3A%20floating_timestamp/page/column_manager), https://www.datos.gov.co/Ambiente-y-Desarrollo-Sostenible/Temperatura-Ambiente-del-Aire/sbwg-7ju4/about_data

## Ambiente

```bash
sudo apt-get update && sudo apt-get install -y --no-install-recommends   build-essential cmake pkg-config git   libgdal-dev libgeos-dev libproj-dev libudunits2-dev   libgsl-dev libprotobuf-dev protobuf-compiler   libxml2-dev libcurl4-openssl-dev libssl-dev   graphviz
```