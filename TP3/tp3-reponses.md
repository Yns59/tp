# TP3 — Réponses

## Question 2.2 — Écarts entre l'état réel et le code

`ansible-playbook site.yml --check --diff` compare l'état réel de chaque nœud à l'état décrit par le rôle `web` (gabarit `oreade.conf.j2`, ligne `worker_connections`, lien dans `sites-enabled`, suppression du site par défaut…) et affiche, sans rien modifier, les lignes qui diffèrent. C'est ce qui rend visible l'écart de configuration nginx entre n2 et n1 signalé par le responsable d'exploitation. Une fois le rôle appliqué, les deux nœuds sont identiques et la simulation donne `changed=0` (voir `tp3-idempotence.txt`). La tâche `nginx -t` apparaît en « skipping » : une commande n'est pas simulée en mode check.

## Question 3.3 — `serial: 1` vs `max_fail_percentage: 0`, et `crm_resource --wait`

**`serial: 1`** décide combien de nœuds sont traités en même temps : un seul. Il garantit qu'un seul nœud est en standby à la fois et que l'autre continue de servir la VIP. Sans lui, n1 et n2 seraient traités en parallèle, tous deux en standby, et le service serait totalement coupé. En revanche, seul, il n'arrête rien en cas d'échec : si la mise à jour échoue sur n1 (resté en standby), Ansible peut enchaîner sur n2.

**`max_fail_percentage: 0`** décide quand s'arrêter : dès qu'un hôte échoue, le play est abandonné et les nœuds suivants ne sont pas touchés. Il évite l'échec en cascade, mais ne limite pas le parallélisme : sans `serial`, les deux nœuds seraient déjà traités simultanément.

Les deux sont complémentaires : `serial: 1` limite le nombre de nœuds exposés, `max_fail_percentage: 0` stoppe la progression au premier échec.

**Sans `crm_resource --wait`** : `pcs node standby` rend la main immédiatement alors que le cluster déplace encore les ressources. Les tâches suivantes s'exécuteraient pendant la migration : nginx pourrait encore tourner sur le nœud (la vérification « nginx arrêté » échouerait aléatoirement), la VIP ne serait pas forcément déjà sur l'autre nœud, et les fichiers seraient modifiés sous une instance qui sert du trafic. Après `unstandby`, le play passerait au nœud suivant avant la stabilisation du cluster : le second nœud pourrait être mis en standby alors que le premier n'a pas repris ses ressources, d'où une coupure complète et des erreurs 5xx. `--wait` rend chaque étape synchrone et conditionne la suite à l'état réel du cluster.

## Bonus — Pourquoi `--check --diff` est-il le bon outil d'audit de conformité, et quelle est sa limite ?

**Pourquoi** : il ne modifie rien (lecture seule), compare l'état réel à l'état décrit par le code versionné (la source de vérité) et montre exactement les lignes qui dérivent, par nœud. Grâce à l'idempotence, un nœud conforme donne `changed=0` : tout `changed` est une dérive. L'audit est rejouable et automatisable, et la correction consiste à relancer le playbook.

**Limites** : il ne détecte que ce que le code décrit (un fichier, paquet, service ou règle ajouté à la main hors du rôle reste invisible). Les tâches `command`/`shell` ne sont pas simulées (ici `nginx -t`). Une tâche dépendant d'un changement précédent peut donner un résultat inexact en simulation. Enfin il compare des configurations, pas le comportement : il ne prouve pas que le service fonctionne.
