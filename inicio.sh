#!/bin/bash
# inicio - Prepara o escenario do exame.
#   - Pregunta o <nome> (nome de pila) e, se hai nomes repetidos na aula,
#     engade a inicial do primeiro apelido.
#   - Pregunta os valores de XX e YY (número do grupo/rede).
#   - Substitúe os marcadores nos ficheiros do escenario.
# Uso: ./inicio

set -e
cd "$(dirname "$0")"

# Ficheiros nos que se substitúen os marcadores
FICHEIROS="compose.dns.yml compose.dhcp.yml docker/router/entrypoint.sh"

# Quita acentos, pasa a minúsculas e deixa só letras e números
normaliza() {
  echo "$1" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9'
}

# ---- Nome ----
read -rp "Nome de pila: " NOME_RAW
NOME=$(normaliza "$NOME_RAW")
[ -n "$NOME" ] || { echo "O nome non pode estar baleiro."; exit 1; }

read -rp "Hai nomes repetidos na aula? (s/N): " REP
if [[ "$REP" =~ ^[sSyY]$ ]]; then
  read -rp "Primeiro apelido: " APE_RAW
  APE=$(normaliza "$APE_RAW")
  [ -n "$APE" ] || { echo "O apelido non pode estar baleiro."; exit 1; }
  NOME="${NOME}${APE:0:1}"
fi

# ---- XX e YY ----
le_numero() {  # le_numero "pregunta" [valor_por_defecto]
  local v
  while true; do
    read -rp "$1${2:+ [$2]}: " v
    v=${v:-$2}
    if [[ "$v" =~ ^[0-9]+$ ]] && [ "$v" -ge 1 ] && [ "$v" -le 254 ]; then
      echo "$v"; return
    fi
    echo "Valor non válido (debe estar entre 1 e 254)." >&2
  done
}

XX=$(le_numero "Valor de XX (número do teu grupo/rede)")
DEF_YY=$((XX + 100))
[ "$DEF_YY" -le 254 ] || DEF_YY=""
YY=$(le_numero "Valor de YY (segunda subrede do exame de DHCP)" "$DEF_YY")

echo
echo "  nome = $NOME"
echo "  XX   = $XX"
echo "  YY   = $YY"
read -rp "Aplicar estes valores? (S/n): " OK
[[ "$OK" =~ ^[nN]$ ]] && { echo "Cancelado."; exit 0; }

# ---- Substitución ----
for f in $FICHEIROS; do
  [ -f "$f" ] || continue
  sed -i -e "s/\bXX\b/$XX/g" -e "s/\bYY\b/$YY/g" -e "s/kattegat\.nome/kattegat.$NOME/g" "$f"
done

echo "$NOME" > .nome
echo "Feito. Nome gardado en .nome. Lembra completar as rutas dos volumes nos compose."
