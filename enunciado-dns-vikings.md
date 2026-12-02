# Exame de DNS con BIND e Docker — Kattegat

## Descrición

Queremos configurar un servizo DNS empregando **BIND** dentro de contedores **Docker**.

O dominio principal será `kattegat.<teu_nome>`, onde `<teu_nome>` debe substituírse polo teu nome de pila (por exemplo: `kattegat.ana`).

O obxectivo é construír un sistema con varios servidores DNS que inclúan **zonas principais, secundarias, subdominios e delegacións**, así como a capacidade de **actualización dinámica** de rexistros.

---

## Material de partida e entrega

Entrégase un **ficheiro ZIP co escenario completo**: o `compose.yml`, as carpetas de cada contedor (`athelstan`, `ragnar`, `lagertha`, `bjorn`, `ivar`), os ficheiros `named.conf.local` e `named.conf.options` e unha carpeta `axuda` con zonas de exemplo (`db.empty`, `db.127`).

No `compose.yml` o alumno debe substituír `XX` polo número do seu grupo e completar as rutas dos volumes. A entrega farase tamén nun **ZIP co escenario completo** (configuración, zonas, scripts e evidencias).

---

## Estrutura xeral e localización dos ficheiros

| Contido | Ruta no contedor |
|---|---|
| Configuración de BIND | `/etc/bind` |
| Ficheiros das zonas | `/var/cache/bind/zonas` |
| Rexistros (logs) das consultas | `/logs` (mapeado desde o equipo anfitrión) |
| Scripts e ficheiros de proba | `/dns` |

- O directorio `/logs` debe ter permisos `777` e conter un ficheiro chamado `consultas.log` coas mesmas condicións de permisos, de modo que o usuario que execute BIND poida escribir nel sen problemas.
- Todos os directorios anteriores deben estar mapeados como volumes desde o equipo anfitrión para conservar os datos.

---

## Equipos e funcións

| Equipo | Función | Enderezo IP |
|---|---|---|
| `athelstan` | Servidor DNS **caché**, con reenviador `10.0.4.1` | `192.168.X.21` |
| `ragnar` | Servidor DNS **primario** (zona directa e zona inversa) | `192.168.X.22` |
| `lagertha` | Servidor DNS **secundario** (respaldo) | `192.168.X.23` |
| `bjorn` | Servidor **delegado** do subdominio `uppsala` | `192.168.X.24` |
| `ivar` | **Cliente**: probas, configuración de `rndc` e actualizacións con `nsupdate` | `192.168.X.30` |
O enderezo `192.168.X.20` queda reservado para o servidor DHCP (que se emprega noutro exame) e os servidores DNS ocupan os enderezos `.21` en diante.

O valor **X** corresponde ao número asignado ao teu grupo ou rede. Debes empregar o **mesmo valor** en todos os enderezos que o conteñan.

O cliente `ivar` debe empregar `ragnar` como servidor DNS (`/etc/resolv.conf`) e ter como dominio de busca `kattegat.<teu_nome>`, de modo que funcionen as consultas con nome curto (non FQDN).

---

## Zona principal do dominio

A zona principal será `kattegat.<teu_nome>` e definirá todos os rexistros necesarios para o correcto funcionamento do dominio.

Debe conter un rexistro **SOA**, os **NS** que apunten a `ragnar` e `lagertha`, e os seguintes rexistros:

| Tipo | Nome | Valor |
|---|---|---|
| A | `ragnar` | `192.168.X.22` |
| A | `lagertha` | `192.168.X.23` |
| A | `bjorn` | `192.168.X.24` |
| A | `harald` | `192.168.X.54` |
| A | `kalf` | `192.168.X.154` |
| A | `drakkar` | `192.168.X.60` e `192.168.X.61` (dous rexistros A co mesmo nome) |
| CNAME | `mjolnir` | `kalf` |
| MX | (a zona) | prioridade `10`, apuntando a `harald.kattegat.<teu_nome>.` |
| TXT | `info` | `"Till Valhalla!"` |

---

## Subdominios e delegacións

### Subdominio `wessex`

Dentro do dominio principal definirase o subdominio `wessex.kattegat.<teu_nome>`.
Estará configurado **no servidor primario `ragnar`** (na mesma zona ou nunha zona propia) e conterá dous rexistros A:

| Nome | IP |
|---|---|
| `ecbert` | `192.168.X.40` |
| `aethelwulf` | `192.168.X.41` |

### Delegación de `uppsala`

Crearase unha delegación para o subdominio `uppsala.kattegat.<teu_nome>`, que será xestionado polo servidor `bjorn` (`192.168.X.24`).

- No servidor primario `ragnar` engadiranse o rexistro **NS** correspondente á delegación e o rexistro **glue** (A) do servidor delegado.
- No servidor delegado `bjorn` definirase a súa propia zona con estes rexistros A:

| Nome | IP |
|---|---|
| `floki` | `192.168.X.51` |
| `helga` | `192.168.X.52` |

---

## Zona inversa

Crearase **unha única zona inversa**, correspondente á rede `192.168.X.0/24`. O alumno debe determinar o nome que lle corresponde.

Cada enderezo IP da rede `192.168.X.0/24` empregado na zona principal `kattegat.<teu_nome>` e nos subdominios `wessex` e `uppsala` (servidores, `harald`, `kalf`, os dous de `drakkar`, `ecbert`, `aethelwulf`, `floki` e `helga`) debe ter o seu rexistro **PTR** correspondente.

Non se crean PTR para os rexistros das zonas dinámicas `valhalla.<teu_nome>` e `asgard.<teu_nome>`.

---

## Transferencias e seguranza

O servidor `lagertha` actuará como DNS secundario e recibirá as transferencias das zonas directa e inversa desde o primario `ragnar`. Estas transferencias realizaranse mediante **chave TSIG**.

- A chave chamarase `kattegat-<teu_nome>` (exemplo: `kattegat-ana`).
- Debe declararse no **mesmo ficheiro de configuración das zonas** tanto en `ragnar` coma en `lagertha`.
- O primario debe permitir a transferencia de zona **só ao secundario**, configurando `allow-transfer` e asociando a chave TSIG.
- O secundario definirá as zonas de tipo `secondary`, indicando `ragnar` como mestre e gardando os ficheiros en `/var/cache/bind/zonas`.
- O primario debe notificar os cambios ao secundario (`notify`).

> Se non es quen de facelo con chaves, podes restrinxir a transferencia por **enderezo IP** (`allow-transfer` co enderezo de `lagertha`). Nese caso valorarase o uso dunha **ACL** (`acl`) para definir ese enderezo, e a puntuación do apartado será menor que coa solución con chaves.

---

## Rexistro de consultas

O servizo BIND en `athelstan` debe rexistrar as consultas da categoría **`resolver`** no ficheiro `/logs/consultas.log`.

Antes de iniciar o servizo, comproba que:

1. O directorio `/logs` existe, está mapeado desde o equipo anfitrión e ten permisos `777`.
2. O ficheiro `consultas.log` existe e o usuario que executa o servizo (`bind`) ten permisos de escritura sobre el.

---

## Configuración dinámica e actualizacións

### rndc

En `ivar` configurarase a ferramenta `rndc` mediante o ficheiro `/etc/bind/rndc.conf`, para administrar o servidor primario `ragnar` (será necesario configurar o `controls` e a chave correspondente en `ragnar`).

A través de `rndc` engadirase en tempo de execución unha **zona dinámica** chamada `valhalla.<teu_nome>` cos seguintes rexistros:

| Tipo | Nome | IP |
|---|---|---|
| A | `rollo` | `192.168.X.70` |
| A | `torvi` | `192.168.X.71` |

### nsupdate

Para que os ficheiros de diario (`.jnl`) non contaminen a zona principal `kattegat.<teu_nome>`, **non se actualizará dinamicamente esta zona**. No seu lugar, crearase en `ragnar` unha **zona adicional**, `asgard.<teu_nome>`, que será a única que reciba actualizacións dinámicas, tanto de `nsupdate` como do servidor DHCP (`aslaug`) do exame de DHCP.

Desde `ivar`, empregarase `nsupdate` para engadir a esa zona o rexistro:

| Tipo | Nome | IP |
|---|---|---|
| A | `ubbe.asgard.<teu_nome>` | `192.168.X.81` |

> A zona `asgard.<teu_nome>` só debe poder actualizarse dinamicamente por parte do cliente `ivar` e do servidor DHCP `aslaug`, e o método esperado é mediante **chaves** (TSIG, `allow-update` / `update-policy` asociados á chave).
>
> Se non es quen de facelo con chaves, podes restrinxir a actualización por **enderezo IP** (`allow-update` cos enderezos de `ivar` e `aslaug`). Nese caso valorarase o uso dunha **ACL** (`acl`) para agrupar eses enderezos, e a puntuación do apartado será menor que coa solución con chaves.

Os comandos empregados con `rndc` e `nsupdate` deben gardarse en scripts dentro do cartafol `/dns`.

---

## Scripts e probas

En `ivar` deberás crear tres scripts, todos **executables** e con **comentarios explicativos** sobre o seu contido e función:

### `/dns/consultas.sh`

Executa unha serie de probas para comprobar o correcto funcionamento do sistema:

**Coa utilidade `host`:**

1. Resolver o nome curto (non FQDN) de `lagertha`.
2. Resolver o nome completo de `bjorn.kattegat.<teu_nome>`.
3. Comprobar o alias `mjolnir` (CNAME).

**Coa utilidade `nslookup`:**

4. Resolver o nome curto de `ragnar`.
5. Resolver o nome completo de `kalf.kattegat.<teu_nome>`.
6. Resolver o nome completo de `ecbert.wessex.kattegat.<teu_nome>`.

**Coa utilidade `dig`:**

7. Consultar o rexistro TXT `info.kattegat.<teu_nome>`.
8. Consultar os rexistros NS e SOA da zona principal.
9. Consultar o rexistro de `floki.uppsala.kattegat.<teu_nome>`.
10. Consultar o rexistro de `rollo.valhalla.<teu_nome>`.

**Resolución inversa:**

11. Con `dig -x`, resolver a IP `192.168.X.24` (debe devolver `bjorn`).
12. Con `host`, resolver a IP `192.168.X.54` (debe devolver `harald`).

**Resolución de nomes externos (con `host`, contra o servidor caché `athelstan`):**

13. Resolver `www.iessanclemente.net` indicando expresamente o servidor `athelstan` (`192.168.X.21`).
14. Resolver `www.debian.org` indicando expresamente o servidor `athelstan` (`192.168.X.21`).

> Estas consultas obrigan a `athelstan` a reenviar a resolución a `10.0.4.1`, e deben aparecer en `/logs/consultas.log`.

### `/dns/rndc.sh`

Contén as ordes executadas mediante `rndc` (incluíndo a recarga das zonas e a adición da zona `valhalla.<teu_nome>`).

### `/dns/nsupdate.sh`

Contén os comandos empregados con `nsupdate` para engadir o rexistro `ubbe` á zona `asgard.<teu_nome>`.

---

## Evidencias e entrega

Deberán presentarse capturas ou saídas que demostren o correcto funcionamento do sistema:

1. Logs de `ragnar` e `lagertha` durante a **primeira transferencia da zona inversa**.
2. Logs dos dous servidores cando se **incrementa o número de serie** da zona directa no primario e os cambios son notificados ao secundario.
3. Saída do comando `rndc reload` executado en `ivar`, mostrando a recarga das zonas.
4. Saída de `rndc` cando **engade a zona `valhalla.<teu_nome>`** e a consulta do nome `torvi`.
5. Saída da execución de `nsupdate` engadindo o rexistro `ubbe.asgard.<teu_nome>` e a súa posterior consulta.
6. Execución completa do script `/dns/consultas.sh` con resolucións correctas.
7. Extracto do ficheiro `/logs/consultas.log` amosando consultas reais rexistradas.
8. Un **ZIP co escenario completo** (`compose.yml`, `named.conf*`, zonas, scripts e evidencias).

---

## Orientación de tempo

| Parte | Tempo estimado |
|---|---|
| Configuración do servidor primario e zonas | 30 min |
| Configuración do servidor secundario | 10 min |
| Creación do subdominio e delegación | 20 min |
| Configuración de `rndc` e zona dinámica | 10 min |
| Configuración de `nsupdate` | 5 min |
| Configuración de logs | 5 min |
| Configuración do cliente e execución de probas | 10 min |
| Capturas e documentación final | 30 min |

---

## Recomendacións

- Antes de reiniciar ou recargar o servizo BIND, comproba a sintaxe con `named-checkconf` e revisa as zonas con `named-checkzone`.
- Incrementa **sempre** o número de serie das zonas cada vez que fagas un cambio.
- Cada vez que modifiques a zona principal, executa un `rndc reload` no servidor primario (`ragnar`) e verifica nos logs de `lagertha` que se produce a transferencia de zona.
- Verifica que o usuario do servizo (`bind`) ten permisos adecuados sobre `/var/cache/bind/zonas` e `/logs`.
- Mapea correctamente os volumes `/etc/bind`, `/var/cache/bind/zonas`, `/logs` e `/dns` para conservar os datos.
- Comproba que o servizo DNS escoita nos portos **TCP e UDP 53** (`ss -tulpn`).
