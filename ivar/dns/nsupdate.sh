#!/bin/bash
# Script para actualizar registros en la zona asgard.bruno mediante nsupdate
# Autentica con la chave TSIG kattegat-bruno

nsupdate -k asgard.key  update.txt
