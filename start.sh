#!/bin/bash

# Change the working directory to the one storing the file to avoid problems
cd ${0%/*}

# Stop the checker before launching a new one, to never have two of them
./stop.sh

printf "\nLaunching the Checker..."

./checker.sh &

printf "\n\n"
