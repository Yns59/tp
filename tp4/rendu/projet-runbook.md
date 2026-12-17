# Runbook d'astreinte — OréadeTrack (`oreade-ha`)

## Alerte : <NOM_EXACT_DECLENCHEUR_VIP_INDISPONIBLE> — sévérité <SEVERITE>
**Ce que ça veut dire :** La VIP du service (`10.20.10.200`) ne répond plus correctement aux contrôles HTTP attendus.
**Impact client probable :** service coupé.
**Premières vérifications** (dans l'ordre, commande et résultat attendu si tout va bien) :
1. `curl -i -s --max-time 5 http://10.20.10.200/health` — résultat attendu : HTTP `200` et réponse attendue (`ok`).
2. `pcs status` (sur `n1` ou `n2`) — résultat attendu : les deux nœuds sont `Online` et le groupe/ressources du service sont `Started` sur un nœud.
3. `ip addr show | grep 10.20.10.200` (sur `n1` et `n2`) — résultat attendu : l'adresse VIP `10.20.10.200` est présente sur l'interface du nœud actif.
**Actions autorisées sans escalade :** Vérifier l'état du service web/proxy sur le nœud porteur (`systemctl status` / `journalctl`), vérifier la connectivité réseau locale vers `10.20.10.200`.
**À ne surtout pas faire :** Redémarrer les VM « pour voir », forcer des bascules répétées sans diagnostic, ou modifier les fichiers de configuration à la main sans tracer.
**Escalade :** Escalader au référent infrastructure / administrateur cluster au bout de 15 minutes si la VIP reste inaccessible ou si l'état Pacemaker est incohérent.

---

## Alerte : <NOM_EXACT_DECLENCHEUR_CLUSTER_DEGRADE> — sévérité <SEVERITE>
**Ce que ça veut dire :** Au moins un nœud du cluster n'est plus opérationnel ou une ressource de redondance est absente/arrêtée, réduisant la tolérance aux pannes.
**Impact client probable :** dégradé (ou aucun si le second nœud porte tout proprement, mais plus de redondance).
**Premières vérifications** (dans l'ordre, commande et résultat attendu si tout va bien) :
1. `pcs status` — résultat attendu : les nœuds attendus sont `Online` et toutes les ressources sont `Started` sans erreur.
2. `corosync-cfgtool -s` ou `pcs quorum status` — résultat attendu : quorum présent (`Quorate: Yes`) et liens actifs.
3. `journalctl -u pacemaker -u corosync -n 30 --no-pager` — résultat attendu : pas d'erreur critique récente ni de perte de nœud.
**Actions autorisées sans escalade :** Consulter les logs Pacemaker/Corosync et l'état du service applicatif sur le nœud concerné ; vérifier si une maintenance est en cours.
**À ne surtout pas faire :** Redémarrer brutalement le nœud sain ou lancer `pcs cluster stop --all` sans analyser le quorum.
**Escalade :** Escalader au référent cluster/réseau au bout de 15 minutes si le nœud reste hors ligne ou si le quorum est menacé.

---

## Alerte : <NOM_EXACT_DECLENCHEUR_SPLIT_BRAIN> — sévérité <SEVERITE>
**Ce que ça veut dire :** Une situation de partitionnement ou d'incohérence d'état du cluster est suspectée (par exemple perte de communication inter-nœuds ou conflit potentiel sur l'état/VIP).
**Impact client probable :** données incohérentes / service coupé.
**Premières vérifications** (dans l'ordre, commande et résultat attendu si tout va bien) :
1. `pcs status` et `pcs quorum status` — résultat attendu : vue cohérente du cluster et `Quorate: Yes` sans partition active.
2. `ip addr show | grep 10.20.10.200` sur `n1` et `n2` — résultat attendu : la VIP `10.20.10.200` n'est active que sur un seul nœud à la fois.
3. `ping -c 3 <IP_PAIR>` et `journalctl -u corosync -u pacemaker -n 40 --no-pager` — résultat attendu : latence normale, aucune perte de paquets Corosync ni message de split/fencing non résolu.
**Actions autorisées sans escalade :** Relever immédiatement l'état complet (`pcs status`, adresses IP, logs Corosync/Pacemaker) pour documenter la chronologie.
**À ne surtout pas faire :** Redémarrer des VM à l'aveugle, activer/désactiver manuellement la VIP sur deux nœuds en parallèle, ou ignorer une double présence de VIP.
**Escalade :** Escalader immédiatement (dès constat confirmé, maximum 5 à 10 minutes) au référent infrastructure/cluster.

---

## Alerte : <NOM_EXACT_DECLENCHEUR_VERSION_APP> — sévérité <SEVERITE>
**Ce que ça veut dire :** La page ou la réponse servie sur `10.20.10.200` ne correspond plus à la version attendue de l'application.
**Impact client probable :** dégradé (ou données incohérentes selon la nature de la différence de version).
**Premières vérifications** (dans l'ordre, commande et résultat attendu si tout va bien) :
1. `curl -i -s --max-time 5 http://10.20.10.200/` — résultat attendu : code HTTP attendu et contenu/en-tête correspondant à la version déployée.
2. `pcs status` — résultat attendu : ressources actives sur le bon nœud et absence d'erreur de ressource.
3. Vérifier la configuration/version du service web sur les nœuds (`n1` / `n2`) et l'historique de déploiement/Ansible — résultat attendu : même version attendue des deux côtés.
**Actions autorisées sans escalade :** Vérifier si un déploiement ou un changement de configuration est en cours ; restaurer la version ou la configuration attendue si une modification non validée a été appliquée.
**À ne surtout pas faire :** Redémarrer les machines sans vérifier ce qui est servi par le serveur web, ou modifier le déclencheur Zabbix pour masquer l'alerte sans corriger la version.
**Escalade :** Escalader au référent applicatif / développeur ou administrateur infra au bout de 15 minutes si l'origine de la divergence de version n'est pas claire.
