# Post-mortem ORE-2042

## 1. Résumé
Le 18 décembre 2026, une isolation expérimentale du trafic Corosync UDP 5405 a séparé les deux nœuds du cluster oreade-ha. Pacemaker sur n2 a démarré la VIP pendant la partition; à la reconnexion il a signalé un risque de double activation. L'état final est sain.

## 2. Impact
Risque élevé de double attribution de VIP, conflits ARP et réponses incohérentes. Aucun impact client mesuré pendant la partition; aucune double VIP simultanée directement prouvée. HTTP 200 confirmé après résolution.

## 3. Chronologie sourcée (UTC)
- 09:59:34 : cluster sain, VIP sur n1 (`tp5-ORE-2042-pre-injection.txt`, sortie transmise).
- 10:02:07 : n1 et n2 se déclarent mutuellement perdus (journal Pacemaker).
- 10:02:08 : n2 démarre oreade_vip (journal Pacemaker n2).
- 10:03:11 : réintégration des deux nœuds (journaux).
- 10:03:13 : `oreade_vip might be active on 2 nodes` (pacemaker-schedulerd n2).
- 10:03:18 : arrêt de la VIP sur n1 (journal n1).
- 10:03:19 : démarrage VIP sur n2 (journal n2).
- 10:04:41 : HTTP 200, VIP uniquement sur n2, règles nettoyées (sortie `tp5-ORE-2042-apres.txt`).

## 4. Cause déclenchante et cause racine - cinq pourquoi
**Déclencheur** : blocage temporaire de UDP 5405 par nftables, volontaire pour le TP.
**Vulnérabilité structurelle** : absence de fencing (`stonith-enabled=false`), politique `no-quorum-policy=ignore`, cluster à deux nœuds sans arbitrage externe.
1. Pourquoi le risque de double activation ? Chaque partition peut décider indépendamment.
2. Pourquoi des partitions ? La communication Corosync a été interrompue.
3. Pourquoi n2 a-t-il pu démarrer la VIP ? La gestion des ressources continuait malgré la perte du pair.
4. Pourquoi n1 n'a-t-il pas été neutralisé ? Aucun mécanisme STONITH opérationnel.
5. Pourquoi ce risque persiste-t-il ? Configuration HA du lab non durcie et tests de partition non intégrés à la validation.

## 5. Détection
Journaux Pacemaker probants. Aucun événement Zabbix correspondant au 18/12 n'a été fourni; l'historique visible en capture concerne le 17/12. Délai de détection Zabbix inconnu.

## 6. Résolution
Suppression automatique des règles temporaires nftables, reconnexion Corosync, réconciliation des ressources par Pacemaker. Aucune relance de VM documentée.

## 7. Actions correctives
1. **Critique, technique** : configurer et tester STONITH compatible Proxmox avant usage réel.
2. **Haute, technique** : étudier un qdevice et une politique de quorum cohérente; un qdevice ne remplace pas STONITH.
3. **Haute, supervision** : détecter partition, changement de porteur et double présence de VIP.
4. **Haute, exploitation** : ajouter une procédure d'isolement client et de récupération à deux nœuds au runbook.
5. **Moyenne, organisationnelle** : revue croisée obligatoire des paramètres HA avant mise en service.
6. **Haute, validation** : collecter simultanément `pcs status`, `ip addr`, journaux et alertes pendant les exercices.

## 8. Enseignements
La disponibilité des processus n'implique pas l'unicité des ressources. Il faut tester l'absence de double VIP, tracer les événements en direct et distinguer risques signalés et faits observés.

## Limites
L'absence de capture pendant la partition interdit d'affirmer une double VIP effective. Les preuves complètes natives sont à récupérer sur tp3.
