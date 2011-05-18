

changelog V4->v5

-variable EEPROM PROPCAL sert à activer temps d'injection proportionnel au temps calculateur
-si PROPCAL activé, alors MULTI est le diviseur sur 2 octets de la mesure du temps injection calculateur
-si PROPCAL désactivé, alors MULTI est le multipliateur valpot comme en v4 sur 1 octet
-si la preinjection est désactivée, pas de delai de démarrage car inutile d'attendre la mise en pression de l'essence (erreur bête sur la V4)
-temps de chaque préinjection sur 2 octets
-vérification de la marque FLEXOGREEN en EEPROM