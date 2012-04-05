

changelog V5->v6

un délai d'attente pour activer le démarrage à froid.
le démarrage à froid à pour action :
  -préinjection avant démarrage
  -X premières injections enrichies 

si on démarrage avant le délai, le mode de démarrage à
froid est désactivé dès le début et on commence tout de suite le cycle normal> fin du délai et PAS de préinjections (défaut de la V5 qui préinjectait toujours meme si desactivé)

amélioration :

pour parfaire la mesure du temps d'injection calculateur,
j'initialise mes variables de comptage après avoir terminé une
injection (entre 2 injections)

cryptage de FLEXOGREEN dans le code pour la vérification de la marque en clair en EEPROM pour ne pas avoir FLEXOGREEN en clair dans le code

réorganisation des valeur en EEPROM pour plus de lisibilité



en EEPROM
-DELAI devient DFROID pour Délai d'activation du démarrage à froid. 10FFFF ~= à 4 secondes
-IRICH : nombre d'injection enrichies, durée du temps d'injection supplémentaire sur 2 octets
-PREINJ disparait, on désactive le cycle de préinjection si NBPREI =0


