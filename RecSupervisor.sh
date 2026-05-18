#!/bin/bash

while true
do
  ./whatson.sh &

  sleep $(( 60 - 10#$(date +%S) ))
done  
