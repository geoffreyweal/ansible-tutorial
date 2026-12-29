#!/bin/sh
# Runs when a lab node starts: trust your public key, then start SSH.
set -e
install -d -m 0700 -o ansible -g ansible /home/ansible/.ssh
install -m 0600 -o ansible -g ansible /lab/lab_key.pub /home/ansible/.ssh/authorized_keys
exec /usr/sbin/sshd -D -e
