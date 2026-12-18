# OréadeTrack - Runbook d'astreinte (retour d'expérience)

## VIP indisponible / HTTP incorrect
**Impact** : service coupé ou contenu erroné. **Vérifier** : `curl -i --max-time 5 http://10.20.10.200/`, `pcs status`, `ip -4 addr`, `systemctl is-active nginx`, `ls -l /var/www/oreade/index.html`. Si 403 avec nginx actif, examiner document root et logs. **Autorisé** : restauration du contenu depuis Ansible après diagnostic. **Interdit** : redémarrer au hasard. **Escalade** : si non rétabli sous 10 minutes.

## Cluster dégradé / split-brain suspecté
**Impact** : indisponibilité ou données incohérentes. **Vérifier sur les DEUX nœuds** : `pcs status`, `pcs quorum status`, `ip -4 addr | grep 10.20.10.200`, `journalctl -u corosync -u pacemaker --since '-10 min'`. **Autorisé** : collecter les preuves et rétablir une isolation de test selon procédure validée. **Interdit** : forcer la VIP sur deux nœuds, modifier quorum/fencing sans plan, redémarrer pour voir. **Escalade immédiate** si double VIP ou état incertain; isoler le trafic client.

## Version applicative incohérente
**Impact** : réponses différentes après bascule. **Vérifier** : `curl -i http://10.20.10.200/`, `ansible web -b -m shell -a 'grep version /var/www/oreade/index.html'`, template `roles/web/templates/index.html.j2`. **Autorisé** : corriger par `ansible-playbook site.yml` après preuve, vérifier `--check --diff` et `changed=0`. **Interdit** : changement manuel non tracé. **Escalade** : si la dérive réapparaît.

## Détection Zabbix
Contrôler `Monitoring > Problems > History`, `Latest data`, `/var/log/zabbix/alerts.log`. Noter heure exacte, nom du trigger, délai; si aucune preuve, écrire « non démontré » et proposer un contrôle HTTP du contenu et de la version.

**Note** : les noms exacts, sévérités et expressions des quatre triggers existants n'ont pas été fournis. Ce document est un complément de runbook, pas une reproduction vérifiée des fiches de déclencheurs du Lot 4.
