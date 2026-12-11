#!/bin/bash

# For each pid of the checkers executing now
for i in $(pgrep -f checker.sh); do

	printf "\nKilling the Checker (PID $i)..."

	# Send the terminate signal to the process to kill it
	kill $i

	# Wait 1 second and check if the process is dead
	while kill -0 $i >/dev/null 2>&1
	do
		sleep 1
	done

	printf "\n"
done
