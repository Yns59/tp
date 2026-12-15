TP1 - REDONDANCE DES SERVICES SUR PLUSIEURS SERVEURS
Compte rendu des réponses et preuves disponibles
Younes GALLOUCH

Environnement réellement utilisé : Proxmox / conteneurs LXC Debian
CT1 (CT111) : 10.20.10.100
CT2 (tp2)   : 10.20.10.101
VIP         : 10.20.10.200/24
Interface   : eth0 (et non enp0s8 dans l'énoncé VirtualBox)


============================================================
MISSION 1 - DUPLIQUER LE SERVICE
============================================================
Question : Deux serveurs rendent le même service. Un client configuré sur n1
est-il protégé par l'existence de n2 ?

Réponse : Non. Si le client utilise directement l'adresse 10.20.10.100,
il ne bascule pas automatiquement vers 10.20.10.101 en cas de panne.
Il faut une adresse de publication commune, ici la VIP 10.20.10.200.

Preuves disponibles :
- Les fichiers /var/www/oreade/index.html ont été vérifiés sur les nœuds.
- Une réponse HTTP ultérieure contenait l'en-tête X-Served-By: ct111.
- Une autre réponse contenait X-Served-By: tp2.
- Les sorties curl des deux pages et des deux endpoints /health ont maintenant été transmises.

Preuves réelles complémentaires (14 décembre 2026) :
- curl http://10.20.10.100/ : page OreadeTrack version 1.0,
  « Servi par : CT111 ».
- curl http://10.20.10.101/ : page OreadeTrack version 1.0,
  « Servi par : tp2 ».
- curl -i http://10.20.10.100/health : HTTP/1.1 200 OK,
  X-Served-By: ct111, corps « ok ».
- curl -i http://10.20.10.101/health : HTTP/1.1 200 OK,
  X-Served-By: tp2, corps « ok ».

Commandes utilisées :
curl -s http://10.20.10.100/ | grep -o 'Servi par.*'
curl -s http://10.20.10.101/ | grep -o 'Servi par.*'
curl -i http://10.20.10.100/health
curl -i http://10.20.10.101/health

============================================================
MISSION 2 - VIP KEEPALIVED ET SONDE DE SANTÉ
============================================================
Réponse : Keepalived utilise VRRP pour attribuer une IP virtuelle à un seul
nœud actif. CT1 est prioritaire (150), CT2 est secondaire (100).
La sonde /usr/local/bin/chk_oreade.sh surveille le service local.

Paramètres communiqués pour la configuration :
- vrrp_instance VI_OREADE ; virtual_router_id 51
- interface eth0 ; advert_int 1
- CT1 : état initial MASTER, priorité 150
- CT2 : état initial BACKUP, priorité 100
- VIP : 10.20.10.200/24
- Script : interval 2, fall 2, rise 2, weight -60

Preuve réelle avant bascule :
CT1 : inet 10.20.10.100/24
      inet 10.20.10.200/24 scope global secondary proto keepalived eth0
CT2 : inet 10.20.10.101/24
      (aucune VIP dans la sortie transmise)

Conclusion : la VIP était bien portée uniquement par CT1 à ce moment-là.

Preuve réelle après bascule :
CT2 : inet 10.20.10.101/24
      inet 10.20.10.200/24 scope global secondary proto keepalived eth0

Conclusion : la VIP a bien été récupérée par CT2.
Une réponse HTTP avec X-Served-By: ct111 a également été observée avant
la bascule lors du test du fichier d'upload.

============================================================
MISSION 3.1 - PANNE DE NGINX ET RTO
============================================================
Manipulation réalisée :
systemctl stop nginx

Explication : le script chk_oreade.sh surveille la santé HTTP locale.
Lorsque Nginx est arrêté et que les échecs atteignent le seuil fall 2,
le poids -60 diminue la priorité effective de CT1 : 150 - 60 = 90.
CT2 conserve la priorité 100 et peut devenir MASTER, donc récupérer la VIP.

Avec weight -20 : 150 - 20 = 130, toujours supérieur à 100.
La panne Nginx ne suffirait donc pas à provoquer cette bascule par priorité.

Preuve observée : CT2 a effectivement affiché la VIP 10.20.10.200.

Mesure RTO : 13 sondes HTTP 000 consécutives.
Journal : /tmp/tp1-bascule-service.log sur tp3.
Première sonde en échec : 11:21:12.167.
Dernière sonde en échec : 11:21:18.460.
Premier retour HTTP 200 : 11:21:18.985.
Intervalle du premier 000 au premier 200 : 6,818 secondes.
Estimation demandée par le TP : 13 x 0,5 = 6,5 secondes.
Les sondes sont espacées d'environ 0,525 s dans le journal : la mesure
par horodatages est donc plus représentative que la formule simplifiée.
Le début exact de la panne se situe entre la dernière réponse 200
(11:21:11.642) et le premier 000 ; ce n'est pas un RTO exact depuis
l'instant où la commande systemctl stop nginx a été exécutée.
RTO estimé = nombre de sondes en échec x 0,5 seconde, si le moniteur
émet bien une sonde toutes les 0,5 seconde.

Commande :
grep -c ' 000' /tmp/tp1-bascule-service.log

============================================================
MISSION 3.2 - PANNE BRUTALE ET RTO
============================================================
Manipulation réalisée depuis l'hôte Proxmox :
pct stop 111 (équivalent Proxmox de VBoxManage controlvm poweroff),
suivi de pct start 111 pour la remise en route.

Réponse théorique : si CT1 disparaît brutalement, CT2 ne reçoit plus
les annonces VRRP. Il attend l'expiration du délai MASTER_DOWN_INTERVAL
(~3 secondes plus un ajustement lié à la priorité) puis récupère la VIP.

Différence avec 3.1 : la panne de service est détectée par le script
local (interval 2s, fall 2) ; la panne du nœud est détectée par l'absence
d'annonces VRRP. Le délai VRRP étant plus court que le cumul des échecs
du script local, le basculement est plus rapide.

Lors du retour de CT1, sa priorité plus forte (150 > 100) provoque une
nouvelle bascule (préemption), occasionnant une coupure supplémentaire.
La directive nopreempt permet de limiter ces retours automatiques, sous
réserve d'une configuration VRRP adaptée (nœuds en état initial BACKUP).

Preuve d'une extinction brutale : arrêt brutal de CT111 depuis l'hôte
Proxmox (pct stop 111), suivi de la vérification sur CT2 (tp2) via
ip -4 a show eth0 montrant la récupération de la VIP 10.20.10.200/24
(proto 0x12).

Mesure RTO panne serveur :
- Journal : /tmp/tp1-bascule-serveur.log sur tp3.
- Dernière sonde OK (HTTP 200) : 15:45:52.999
- Première sonde en échec (000) : 15:45:53.527
- Dernière sonde en échec (000) : 15:45:55.916
- Premier retour HTTP 200 : 15:45:56.846
- Intervalle du premier 000 au premier 200 : 3,319 secondes.
- Estimation demandée par le TP : 4 x 0,5 = 2,0 secondes.

Nombre de sondes HTTP 000 : 4 sondes consécutives.

Commande :
grep -c ' 000' /tmp/tp1-bascule-serveur.log

Dans Proxmox, les commandes de gestion du conteneur s'exécutent sur
l'hôte Proxmox et non dans le conteneur. Le TP d'origine utilise
VBoxManage pour VirtualBox ; ce n'est pas la même infrastructure.

============================================================
MISSION 3.3 - LIMITES ET EXIGENCES DU TP2
============================================================

1) Limite : L'état applicatif n'est pas répliqué.
Preuve réelle : après la bascule, curl -i
http://10.20.10.200/uploads/export-flotte-2026-10.csv
renvoie HTTP/1.1 404 Not Found et X-Served-By: tp2.
Avant la bascule, une réponse transmise contenait le nom du fichier
export-flotte-2026-10.csv et X-Served-By: ct111.
Exigence TP2 : stockage partagé ou réplication des fichiers et données.

2) Limite : Rien ne garantit l'ordre « VIP après service ».
Preuve réelle : l'inspection chronologique du démarrage de CT111 via
journalctl -b -u nginx -u keepalived montre que systemd lance les deux
services en parallèle à la même seconde (15:53:26 : Starting keepalived.service
avant Started nginx.service). Bien que Nginx ait démarré avant l'élection
MASTER à 15:53:30 sur cet essai, aucune dépendance n'empêche Keepalived de
publier la VIP 10.20.10.200 avant que le serveur web ne soit opérationnel si
ce dernier met plus de temps à démarrer.
Exigence TP2 (appliquée et vérifiée) : imposition d'un démarrage ordonné
via un fichier de surcharge systemd (/etc/systemd/system/keepalived.service.d/override.conf)
avec After=nginx.service et Requires=nginx.service, validé sur CT111 et tp2
via systemctl show -p After,Requires keepalived.service.

3) Limite : Pas de quorum ; une coupure réseau peut produire deux maîtres.
Preuve : risque de split-brain si les annonces VRRP sont interrompues ;
aucun test de partition réseau n'a été transmis.
Exigence TP2 : quorum et fencing / mécanisme anti-split-brain.

4) Limite : La préemption peut provoquer une bascule inutile.
Preuve réelle : CT1 (CT111) a la priorité 150 contre 100 pour CT2 (tp2).
Après le redémarrage de CT111, la vérification via ip -4 a show eth0 a
confirmé que la VIP 10.20.10.200/24 est revenue automatiquement sur CT111
(proto keepalived) et a quitté tp2, déclenchant une seconde bascule.
Exigence TP2 : éviter les retours non nécessaires, par exemple via
nopreempt dans un scénario Keepalived compatible.

5) Limite : Pas de politique complète de réparation / retentative.
Preuve : la configuration montre fall 2 et rise 2 (compteurs d'échecs
et de réussites déjà présents), mais aucune procédure de réparation
automatique ni alerte centralisée n'a été montrée.
Exigence TP2 : politique de redémarrage, tentatives contrôlées,
supervision et alertes, sans ignorer les compteurs déjà disponibles.

DÉMONSTRATION D'UPLOAD - EXTRAITS DES SORTIES RÉELLES

Sur CT1, avant l'arrêt de Nginx :
X-Served-By: ct111
export-flotte-2026-10.csv

Sur CT1 :
systemctl stop nginx

Sur CT2, après la bascule :
inet 10.20.10.101/24 scope global eth0
inet 10.20.10.200/24 scope global secondary proto keepalived eth0

Test de la VIP :
curl -i http://10.20.10.200/uploads/export-flotte-2026-10.csv
HTTP/1.1 404 Not Found
X-Served-By: tp2

Conclusion : l'adresse du service a basculé, mais le fichier n'a pas été
répliqué sur le nouveau nœud actif.

============================================================
MISSION BONUS - RÉPARTITION DE CHARGE VS BASCULE
============================================================
Question : Qu'apporte la répartition que la bascule n'apporte pas ?

Réponse : Avec Keepalived, un seul nœud porte la VIP et reçoit les
requêtes envoyées à cette VIP. Avec un répartiteur Nginx utilisant
CT1 (10.20.10.100) et CT2 (10.20.10.101), les deux serveurs peuvent
traiter des requêtes simultanément, en round-robin par défaut.
Cela répartit le trafic et utilise les ressources des deux nœuds.

Question : Quel nouveau point unique de défaillance est introduit ?

Réponse : le répartiteur Nginx sur ADM devient un SPOF (point unique
de défaillance). S'il tombe, les clients passant par lui perdent
l'accès, même si CT1 et CT2 sont encore opérationnels.

Preuve réelle : le répartiteur Nginx a été configuré sur tp3, port 8080,
avec deux serveurs upstream : 10.20.10.100:80 et 10.20.10.101:80.
La commande systemctl reload nginx a réussi sans erreur affichée.
Six requêtes via http://127.0.0.1:8080/ ont renvoyé :
X-Served-By: ct111
X-Served-By: tp2
X-Served-By: ct111
X-Served-By: tp2
X-Served-By: ct111
X-Served-By: tp2
Cela démontre que les deux backends sont utilisés alternativement.
Validation syntaxique explicite sur tp3 via /usr/sbin/nginx -t : syntax is ok / test is successful.

============================================================
BILAN FINAL DE L'INFRASTRUCTURE
============================================================
CONFIRMÉ : VIP sur CT1 avant bascule, VIP sur CT2 après panne Nginx (RTO :
13 sondes / 6,818 s) et après extinction brutale de CT111 (RTO : 4 sondes
/ 3,319 s), HTTP 404 du fichier non répliqué après bascule, réponse servie
par tp2, HTTP 200 des deux /health, préemption au retour de CT111, ordonnancement
systemd (After/Requires nginx.service) appliqué et validé, et répartition
de charge round-robin validée sur tp3:8080 (/usr/sbin/nginx -t OK).

État final observé : CT111 et tp2 sont actifs, Nginx et Keepalived tournent
sur les deux nœuds avec démarrage ordonné, et la VIP 10.20.10.200 est portée
par CT111 (absente de tp2).

Conclusion générale : Keepalived rend l'adresse IP virtuelle disponible
après la défaillance du nœud actif, mais ne réplique pas les données
et ne remplace pas un cluster assurant cohérence, quorum et reprise.
