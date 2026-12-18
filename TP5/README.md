# OréadeTrack - Rendu vendredi - Younes GALLOUCH

Archive préparée à partir des sorties de commandes et de la capture communiquées dans la conversation. **Ce n'est pas l'archive complète du dépôt réel `~/oreade-infra`** : les fichiers originaux Ansible, journaux natifs et captures manquantes ne sont pas accessibles ici. Ne pas présenter les transcriptions comme des fichiers produits directement par les machines.

## Contenu
- `rendu/tp5-ORE-2041.md`, `tp5-ORE-2042.md`, `tp5-ORE-2043.md` : 7 étapes et limites des preuves.
- `rendu/tp5-postmortem-ORE-2042.md` : 8 sections.
- `rendu/projet-runbook.md` : procédures d'astreinte de retour d'expérience.
- `rendu/preuves-reconstituees/` : extraits transcrits des résultats fournis.
- `rendu/captures/` : capture Zabbix fournie (historique du 17/12 seulement).
- `references/` : énoncé du projet.

## Pour produire le VRAI rendu complet depuis tp3
1. Copier les fichiers Markdown de cette archive vers `/home/oreade/oreade-infra/rendu/` (en conservant vos originaux si vous les avez enrichis).
2. Joindre les vrais fichiers `rendu/tp5-*.txt`, `tp4-*`, `projet-controle.md`, les captures, `roles/`, `inventory/`, `group_vars/`, `site.yml`, `ansible.cfg` et le script `collecter-rendu.sh`.
3. Lancer sur tp3 : `cd ~/oreade-infra && ./collecter-rendu.sh gallouch younes` si le script fourni par le formateur est présent et fonctionnel.
4. Vérifier secrets, `git status`, l'archive de livraison, puis pousser le dépôt privé avant l'échéance.

## Points non démontrés
- Alertes Zabbix du 18/12 et délais de détection.
- Capture simultanée de double VIP pendant ORE-2042.
- Sortie de l'exécution du playbook ayant corrigé ORE-2043.
- Contenu initial complet du runbook et du contrôle personnalisé du Lot 4.
