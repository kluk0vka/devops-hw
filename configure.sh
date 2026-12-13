set -eu
cd "$(dirname "$0")"
multipass info devops-web --format json | python3 -c 'import json,sys; sys.exit(json.load(sys.stdin)["info"]["devops-web"]["state"] != "Running")'
ip=$(multipass exec devops-web -- hostname -I)
ip=$(python3 -c 'import ipaddress,sys; print(ipaddress.IPv4Address(sys.argv[1].split()[0]))' "$ip")
export ANSIBLE_INVENTORY_UNPARSED_FAILED=true
export ANSIBLE_SSH_ARGS="-o ControlMaster=no"
key=$(multipass exec devops-web -- cat /etc/ssh/ssh_host_ed25519_key.pub)
printf '%s %s\n' "$ip" "$key" > known_hosts
printf '[web]\n%s ansible_user=ubuntu ansible_python_interpreter=/usr/bin/python3\n' "$ip" > inventory.ini
ansible-playbook -i inventory.ini --private-key "$HOME/.ssh/devops_hw5" --ssh-common-args="-o UserKnownHostsFile=known_hosts -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes" nginx.yml
printf 'http://%s/\n' "$ip"
