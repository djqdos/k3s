# Persistent storage

All application PVCs in this repository explicitly request `storageClassName: longhorn`.

- Home Assistant: 5Gi, /config
- Technitium: 5Gi, /etc/dns
- Vaultwarden: 5Gi, /data
- CrowdSec LAPI: data and config PVCs, enabled in Helm values and assigned to longhorn.

Longhorn's chart creates the `longhorn` StorageClass with three replicas and uses
/var/lib/longhorn as its data path. This requires three healthy, schedulable
Longhorn nodes with sufficient space. Replication is not a backup.

Install Longhorn and wait for its StorageClass and nodes to be ready before
syncing the applications. Ensure the node disk mounts and Longhorn prerequisites
are in place. Traefik's CrowdSec key is a Secret, not a persistent volume.

Verify after deployment:

    kubectl get storageclass longhorn
    kubectl get pvc -A
    kubectl get pv
    kubectl -n longhorn-system get volumes.longhorn.io

Every application PVC should show STORAGECLASS longhorn and STATUS Bound.
Existing bound PVCs cannot be switched to a different storage class in place;
back up and migrate their data before replacing them. Do not delete existing
PVCs without a verified backup. These manifests do not migrate existing data.
