#!/bin/bash

# Change the working directory to the one storing the file to avoid problems
cd ${0%/*}

# Some variables
project="dns-checker"
launch_file="start.sh"
private_file=".private/data.txt"
start_server="/etc/init.d/start-server.sh"
start_server_url="https://gist.githubusercontent.com/AlejandroFraga/54bd4378a95c5623f761543991d9b83f/raw/start-server.sh"
welcome="Welcome to the installation of the dns-checker. Press enter to start..."

# Welcome message
read -p "$welcome" -s -r REPLY; echo # Jump line

# Check if we are inside the dns-checker directory
if [ "${PWD##*/}" != "$project" ]; then

	# Install git to clone the repository
	printf "\nInstalling git...\n\n"
	sudo apt-get install git

	# Clone the repository
	printf "\nCloning the GitHub repository...\n\n"
	git clone https://github.com/AlejandroFraga/$project

	# Remove the install file outside the repository
	rm -- "$0"

	# Move inside the project directory
	cd $project
fi

# Install curl and jq to talk with the Cloudflare API
printf "\nInstalling curl and jq...\n\n"
sudo apt-get install curl jq

# Change permissions to only allow the owner to read, write and execute the dns-checker files
printf "\nChanging permissions...\n\n"
chmod -R go-rwx .
chmod u+x *.sh

# Get the current private data, if any, to keep the values not introduced again
[ -f $private_file ] && source $private_file

# Set the domain to check
read -p "Please insert the domain to check (e.g. example.com): " -r REPLY; echo # Jump line
[ -n "$REPLY" ] && domain=$REPLY

# Set the Cloudflare zone id of the domain
read -p "Please insert the Cloudflare zone id of the domain: " -r REPLY; echo # Jump line
[ -n "$REPLY" ] && zoneid=$REPLY

# Set the Cloudflare API token, hidden while typing
read -p "Please insert the Cloudflare API token (with Zone - DNS - Edit permission): " -s -r REPLY; echo # Jump line
[ -n "$REPLY" ] && apitoken=$REPLY

# Store the private data only readable by the owner
printf "\nCreating the private data file...\n\n"
install -D -m 600 /dev/null $private_file
printf "# Cloudflare private info\ndomain=%q\nzoneid=%q\napitoken=%q\n" "$domain" "$zoneid" "$apitoken" > $private_file

# Check the Cloudflare data looking for the DNS record of the domain
printf "\nChecking the Cloudflare data...\n\n"
printf 'header = "Authorization: Bearer %s"\n' "$apitoken" | curl -s -m 10 -K - "https://api.cloudflare.com/client/v4/zones/$zoneid/dns_records?type=A&name=$domain" \
	| jq -er 'if .result[0] then "DNS record found: \(.result[0].name) -> \(.result[0].content)" else "DNS record not found, please check the data and run ./install.sh again" end' 2>/dev/null \
	|| printf "Cloudflare couldn't be reached, please check the data and run ./install.sh again\n"

# Create the server start script from the template if it doesn't exist (the other project may have created it)
if [ ! -f $start_server ]; then
	printf "\nCreating the server start script...\n\n"
	wget -q $start_server_url -O start-server.sh && sudo install -m 755 start-server.sh $start_server && sudo update-rc.d start-server.sh defaults
	rm -f start-server.sh
fi

# Add the checker launch to the server start script if it isn't already
if [ -f $start_server ] && ! grep -q "/$project/$launch_file" $start_server; then
	printf "\nAdding the checker to the server start...\n\n"
	echo "sudo -u $USER $PWD/$launch_file" | sudo tee -a $start_server > /dev/null
fi

printf "\nInstallation process ended\n\n"

read -p "Do you want to launch the checker? " -n 1 -r REPLY; echo # Jump line
if [[ $REPLY =~ ^[Yy]$ ]]
then
	./$launch_file
fi
