#!/bin/bash

while true; do
    DATE=$(date '+%H:%M:%S.%3N')
    CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 0.4 http://10.20.10.200/)

    echo "$DATE $CODE"
    sleep 0.5
done
