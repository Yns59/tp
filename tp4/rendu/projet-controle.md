# Contrôle supplémentaire — Version de l'application servie sur la VIP

## 1. Question d'exploitation et intérêt pour un service réparti
**Question :** *« Servez-vous bien la bonne version de l'application ? »*
Dans un cluster réparti (`oreade-ha` derrière la VIP `10.20.10.200`), un déploiement partiel, une bascule vers un nœud mal aligné, un cache/proxy obsolète ou un mauvais backend peut faire que la VIP réponde en `HTTP 200` tout en servant une version erronée ou incohérente selon le nœud actif. Contrôler explicitement le contenu ou l'en-tête de version permet de détecter une dérive applicative visible côté client.

## 2. Item et déclencheur Zabbix
* **Hôte :** hôte supervisant la VIP / service web dans Zabbix (ex. `adm` ou hôte dédié VIP).
* **Item :** contrôle HTTP sur `http://10.20.10.200/` (ou `/health`), type *HTTP agent* (ou *Zabbix agent* avec clé adaptée), intervalle `30s` (ou `1m`), vérifiant la présence de la chaîne/version ou de l'en-tête attendu.
* **Déclencheur :** se déclenche lorsque la réponse reçue ne correspond plus à la version attendue (absence du motif/en-tête attendu ou valeur différente sur la fenêtre d'évaluation, sévérité *Warning* ou *Average*).
* **Justification de la sévérité :** servir une mauvaise version ne coupe pas toujours brutalement l'accès (`Disaster`), mais expose les utilisateurs à une régression ou à une incohérence fonctionnelle ; la sévérité *Average* (ou *Warning*) impose une correction rapide.

## 3. Preuve de fonctionnement (déclenchement et résolution)
1. **Provocation de la condition :** modifier temporairement le contenu ou l'en-tête renvoyé par le service web derrière `10.20.10.200` afin qu'il ne corresponde plus à la version attendue, puis attendre l'évaluation Zabbix.
2. **Résolution :** rétablir le contenu/en-tête légitime et vérifier le retour à la normale puis la résolution de l'alerte dans Zabbix et `/var/log/zabbix/alerts.log`.

*(Ajouter ici l'extrait d'alerts.log avec le passage en problème puis en résolu, et/ou la capture dans rendu/captures/.)*

## 4. Risque de faux positif et réduction
* **Risque :** un déploiement légitime ou un rechargement de configuration/proxy bref qui modifie temporairement la réponse avant stabilisation.
* **Réduction :** utiliser une évaluation sur plusieurs relevés ou une courte fenêtre (`count(#2, ...)` ou `min(..., 1m)`) selon l'item pour éviter les alertes transitoires, et aligner le motif attendu lors des mises en production.
