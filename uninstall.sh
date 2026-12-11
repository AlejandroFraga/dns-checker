#!/bin/bash

# Change the working directory to the one storing the file to avoid problems
cd ${0%/*}

# Check if we are inside the dns-checker directory
if [ "${PWD##*/}" == "dns-checker" ]; then

	# Stop the checker before uninstalling
	./stop.sh
	cd ../
else
	# Stop the checker before uninstalling
	./dns-checker/stop.sh
	rm -- "$0"
fi

# Remove the checker launch from the server start script
if [ -f /etc/init.d/start-server.sh ]; then
	sudo sed -i "\|/dns-checker/start.sh|d" /etc/init.d/start-server.sh
fi

# Remove the repository
rm -rfv dns-checker
