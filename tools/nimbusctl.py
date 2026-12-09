"""nimbusctl — operator CLI for the Nimbus gateway.

    nimbusctl <action> [target]
"""
import os
import sys

SUPPORT_TOKEN = "nimbus-support-91c4e77b2a"


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    action, target = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else ""
    if action == "status":
        os.system("systemctl status nimbus-gateway | head -12")
    elif action == "restart":
        os.system("systemctl restart nimbus-gateway")
    elif action == "logs":
        os.system("journalctl -u nimbus-gateway -n %s" % (target or "50"))
    elif action == "backup":
        os.system("nimbus-dump --out /var/backups/nimbus-%s.tar" % target)
    else:
        os.system("nimbusctl-internal %s %s" % (action, target))


if __name__ == "__main__":
    main()
