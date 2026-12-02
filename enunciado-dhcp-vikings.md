# Exame de DHCP con Kea, DNS dinámico e relay — Kattegat

## Contexto

Partes do escenario do exame de DNS: o dominio `asgard.<teu_nome>` (onde `<teu_nome>` é o teu nome de pila), aloxada no servidor primario `ragnar`.

O obxectivo é configurar un servizo **DHCP** con **Kea** que dea enderezos a clientes de dúas subredes, que rexistre nese DNS os nomes dos clientes mediante **DNS dinámico** e que funcione a través dun **DHCP relay** no router.

| Equipo | Función | Enderezo IP |
|---|---|---|
| `aslaug` | Servidor **DHCP** (Kea e `kea-dhcp-ddns`) | `192.168.X.20` |
| `ragnar` | Servidor DNS primario (zona `asgard.<teu_nome>`) | `192.168.X.22` |
| `router` | Router e **DHCP relay** | `192.168.X.254` e `192.168.Y.254` |
| `sigurd`, `halfdan` | Clientes DHCP da subrede 1 | por DHCP |
| `freydis` | Cliente da subrede 1 coa reserva estática (MAC `02:42:ac:11:00:64`) | `192.168.X.50` |
| `hvitserk` | Cliente DHCP da subrede 2 (a través do relay) | por DHCP |

O valor **X** é o número asignado ao teu grupo ou rede, e **Y = X + 100**. Debes empregar o mesmo valor en todos os enderezos que o conteñan.

> A zona `asgard.<teu_nome>` debe existir en `ragnar` e permitir a actualización dinámica a `aslaug`, mediante chave ou ACL, tal como se pide no exame de DNS.

## Material de partida e entrega

Entrégase un **ZIP co escenario** (`compose.yml`, as carpetas `aslaug`, `clientes` e o resto de contedores, e os Dockerfile). Debes substituír `XX` e `YY` polos teus valores e completar as rutas dos volumes do `compose.dns.yml`.

Todos os `Dockerfile` deben ter, despois do `FROM`, esta liña (xa incluída):

```dockerfile
RUN echo 'Acquire::http { Proxy "http://10.0.5.7:8080"; };' >/etc/apt/apt.conf.d/02proxy
```

---

## Parte 1. Opcións globais (`aslaug`)

Configúranse no nivel global de Kea (valen para todas as subredes, salvo que unha subrede, pool ou reserva as substitúa):

- **Interface** de escoita de Kea.
- Os logs de concesións de enderezos gárdanse en `/var/log/kea/<teu_nome>.log`.
- Tempo de concesión por defecto: **6 horas**.
- Servidor NTP para todos os clientes: `10.0.4.1`.
- Servidor DNS para todos os clientes: `ragnar` (`192.168.X.22`).
- Nome de dominio entregado aos clientes: `asgard.<teu_nome>`.
- Parámetros xerais de **DNS dinámico** (ver Parte 4).

## Parte 2. Subrede 1: `192.168.X.0/24`

**Nivel de subrede**

- Enderezo de rede: `192.168.X.0/24`.
- Router por defecto: `192.168.X.254`.
- Tempo de concesión: **12 horas** (substitúe o global).

**Nivel de pool**

- Rango dinámico: `192.168.X.100` – `192.168.X.200`.
- Opción propia do pool: **dominio de busca** (`domain-search`) `asgard.<teu_nome>`.

**Nivel de reserva**

- Reserva para `freydis` (MAC `02:42:ac:11:00:64`): enderezo `192.168.X.50`, nome de equipo `freydis` e router `192.168.X.253` (substitúe o router da subrede).

## Parte 3. Subrede 2: `192.168.Y.0/24`

**Nivel de subrede**

- Enderezo de rede: `192.168.Y.0/24`.
- Router por defecto: `192.168.Y.254`.
- Hereda do nivel global o tempo de concesión, o NTP, o DNS e o nome de dominio.

**Nivel de pool**

- Rango dinámico: `192.168.Y.50` – `192.168.Y.220`.

## Parte 4. DNS dinámico

**Nivel global**

- `aslaug` debe actualizar a zona `asgard.<teu_nome>` de `ragnar` cada vez que conceda un enderezo (activar as actualizacións e indicar o servizo `kea-dhcp-ddns`). Só se actualiza a **zona directa**; non se fan actualizacións inversas.
- A actualización fai co mesmo método (chave TSIG ou, se non, ACL) que `nsupdate` no exame de DNS.
- Se se usa chave, o seu nome será `asgard-<teu_nome>`.

**Servizo `kea-dhcp-ddns`**

- Debe coñecer a zona directa `asgard.<teu_nome>`, o servidor DNS (`ragnar`) e, se se usa chave, a chave TSIG.

## Parte 5. DHCP relay

- O `router` debe executar un proceso de **DHCP relay** (`dhcp-helper`) para que `hvitserk`, na subrede 2, reciba configuración desde `aslaug`.
- Verifica que os clientes de ambas subredes obteñen enderezo.

---

## Avaliación

Valorarase:

- Correcta instalación e funcionamento do servizo DHCP.
- Uso adecuado dos tempos de concesión.
- Configuración correcta da reserva estática.
- Integración correcta co DNS dinámico (chaves, ou ACL como alternativa).
- Funcionamento do relay DHCP.
- Claridade e orde na configuración.

## Entregas

1. O ficheiro `.leases` de cada cliente (`sigurd`, `freydis`, `halfdan`, `hvitserk`).
2. Log de `ragnar` onde se ve que `aslaug` actualiza mediante chave (ou ACL) os rexistros da zona `asgard.<teu_nome>`.
3. `sigurd` resolvendo o nome dos demais clientes (`freydis`, `halfdan` e `hvitserk` en `asgard.<teu_nome>`).
4. Un ZIP con todo o proxecto.

## Recomendacións

- Comproba a sintaxe de Kea antes de iniciar o servizo (`kea-dhcp4 -t`).
- Verifica o relay con `tcpdump -ni eth2 port 67 or port 68` no router.
- Se non arrinca o DDNS, comproba nos logs de `ragnar` se rexeita a actualización por chave ou ACL.
