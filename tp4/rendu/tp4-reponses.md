# Réponses TP4
1. Le déclencheur split-brain détecte : (a) 0 porteur de la VIP (somme = 0), (b) 2 porteurs en même temps (somme = 2).
2. enabled de l'agent = zabbix-agent2 démarre au boot ; enabled de nginx = nginx démarre au boot. Les deux sont indépendants : une sonde active ne garantit pas que le service supervisé l'est.
