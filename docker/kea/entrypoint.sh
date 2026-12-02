#!/bin/bash

# Iniciar kea-dhcp-ddns en background
kea-dhcp-ddns -c /etc/kea/kea-dhcp-ddns.conf &
DDNS_PID=$!

# Iniciar kea-dhcp4 en foreground
kea-dhcp4 -c /etc/kea/kea-dhcp4.conf

# Si kea-dhcp4 falla, terminar kea-dhcp-ddns
kill $DDNS_PID 2>/dev/null
