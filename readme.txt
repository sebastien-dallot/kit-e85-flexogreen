### CHANGELOG ###
#changelog V7.4->v7.5
-Si %IPIC = 04 injections PIC désactivées, utile pour faire seulement de l'injection à froid
-Si %IRICH = 04 injections riches désactivées
-Si valpot = 00 les injections PIC et riches sont désactivées, utile pour faire seulement de la préinjection
-à l'arrêt on s'assure que les injections sont arrêtées
-à la fin du délai d'injections riches, le préscaler est augmenté progressivement d'un cran à chaque palier,
 afin de réduire progressivement la durée d'injection jusqu'à retrouver le fonctionnement normal, sans transition brutale.
 La durée configurée correspond désormais au temps passé à chaque palier.
 La durée totale des injections riches est donc égale à cette durée multipliée
 par le nombre de paliers nécessaires pour atteindre le préscaler normal.
	
#changelog V7.3->V7.4
-Un bug empêchait la bonne gestion du cylindre 2
-Si l'acquisition du potentiomètre est forcée, elle est sauvée en EEPROM au démarrage

#changelog V7.X->V7.3
choix du type de préinjection en EEPROM

#changelog V7.1->V7.2
Sur certains véhicules (Partner, C8, 307, Picasso, 206, C5, C4 ... TU et EW)
la preinjection ne s'arrête pas lors d'une 
préinjection sur tous les injecteurs en même temps, remplissant les cylindres de carburant
-le traitement de la preinjection cylindre par cylindre (séquentielle) règle le problème

#changelog V7->V7.1
-Un décalage dans les commentaires pour désactiver la détection de démarrage sur le pin CALCYL4
    désactivait le de démarrage à froid dès le départ si le Cylindre 5 était non utilisé
-démarrage le la durée des injections riches à partir de la première injection détectée
-allumage de la LED témoin pendant la période d'injections riches
-amélioration de la précision de l'injection PIC de 0.050ms à 0.025ms prise en compte du TmpsIPICCylXL
-redondance de code supprimée par les Macros SAVTCAL et GETTPIC	(aucune incidence de fonctionnement)	

#changelog V6->V7
refonte totale de la méthode :
-Tout les cylindres sont gérés en parallèle par utilisation des Timer1 (mesure iCal) et Timer2 (décompte iPic)
-injection PIC toujours proportionnelle à l'injection calculateur (jeu sur les prédiviseurs de Timer1)
	voir valeur possible en eeprom
-les délai de démarrage à froid, préinjections, injections riches à froid sont gérées par le Timer0      

### DOCUMENTATION ###

#Démarrage à froid
un délai d'attente pour activer le démarrage à froid en seconde.
le démarrage à froid à pour action :
  -préinjections avant démarrage d'une durée de X 10ème de seconde (seulement pour les cylindres activés en EEPROM)
  -injections enrichies pendant X secondes à partir de la première injection détectée
durant le délai, la LED sur PIN10 si Cylindre 5 non utilisé est allumée
la LED est éteinte durant les preinjections
la LED clignote une fois pendant 0,2s pour prévenir de la fin des preinjections
la LED est allumée au démarrage du moteur pendant les injections enrichies et est éteinte à la fin du cycle de démarrage à froid
Si on démarre pendant le délai, le démarrage à froid est désactivé et on passe en mode normal directement
Le Cylindre 4 est branché sur un port de type Trigger de Schmitt et n'est donc pas utilisé pour la détection de démarrage

#Commande manuelle de potentiomètre
Utilisation d'une commande manuelle de lecture de potentiomètre (détection automatique en mode commandé)
	en acquisition commandée, il faut démarrer le kit avec l'interrupteur sur acquisition
	sinon elle sera bloquée définitivement jusqu'au prochain démarrage.
	sans l'interrupteur, le PIC fonctionne en mode acquisition bloquée
	le passage en arrêt sauvegarde la valeur en EEPROM et passe en acquisition bloquée
	le passage en marche repasse en acquisition forcée ...
 
 Construction :
	Pour l'interrupteur de commande de lecture du potentiomètre, il faut :
		Position ON , PIN4 relié à PIN14 ( au +5V)
		Position OFF, PIN4 relié à PIN5 ( à la masse)
 
 Procédure :
	- Clipser l'interrupteur sur le pic
	- placer l'interrupteur sur ON
	- mettre le contact, démarrer le moteur et faire les réglages
	- réglage trouvé : passage sur OFF (ceci mémorise le potentiomètre en EEPROM)
	- mauvais réglage ? : passage sur ON et régler à nouveau puis passage sur OFF
	- réglage terminé ? : couper le contact
	- enlever l'interrupteur

 Attention :
	Si l'interrupteur 3 pôles devient passant sur les 3 pôles pendant la manipulation,
	la manipulation va redémarrer le PIC par court-circuit de l'alimentation du PIC.
	Pour éviter celà il faut rajouter, le cas échéant,
	une résistance en série 1/4W 1K entre le +5V et l'interrupteur

#Cartographie (cablage et nombre de cylindre)
concernant la cartographie pour que la détection automatique fonctionne sans problème
Il faut absolument que les PIN non utilisés soit reliés à la masse, sinon la détection sera aléatoire et les
performances du kit seront médiocres

Paramètres EEPROM

-%IPIC: injection supplémentaire maximum (prescaler)
	00=100%	01=50%	02=25%	03=12,5% 04=0% (soit respectivement	1/2^0	1/2^1	1/2^2	1/2^3	aucun)
-%IRICH : injection supplémentaire maximum de départ en mode démarrage à froid pendant durée d'injections plus riches
	00=100%	01=50%	02=25%	03=12,5% 04=0% (soit respectivement	1/2^0	1/2^1	1/2^2	1/2^3	aucun)
	si cette valeur est supérieur ou égale à %IPIC (c'est à dire % inférieur ou égal), les injections enrichies sont désactivées
-DIRICH : durée d'un prescaler d'injections riches en seconde (en hexa) avant de passer au prescaler supérieur pour diminuer les injections
	une valeur à 00 vaut pas d'injections riches
-DFROID : délai pour l'activation du démarrage à froid en seconde (en hexa)
	à la fin de ce délai le démarrage à froid est activé
	si on démarre avant ce délai, le démarrage à froid est désactivé
	une valeur à 00 vaut délai inexistant et démarrage à froid toujours désactivé
-DPREINJ : durée de préinjection en 0,1s (en hexa)
	une valeur à 00 vaut pas de préinjection
-PREISEQ : activation des préinjection séquentielles
	00=préinjection simultannée | 01=préinjection séquentielles
-CARTO : cartographie de la connexion (en hexa) - Vérifié : les cylindres EEPROM correspondent au cylindres physiques
	00 = détection automatique
	01 = 1 Cyl (n°1)
	02 = 1 cyl (n°2)
	04 = 1 Cyl (n°3)
	08 = 1 Cyl (n°4) (éviter le Trigger de Schmitt)
	03 = 2 Cyl (n°1 à 2)
	07 = 3 Cyl (n°1 à 3)
	0F = 4 Cyl (n°1 à 4)
	1F = 5 Cyl (n°1 à 5)
	3F = 6 Cyl (n°1 à 6)
	en binaire
	00111111
	  ^^^^^^ 	
	  ||||||_activation Cyl n°1
 	  |||||__activation Cyl n°2 
	  ||||___activation Cyl n°3
	  |||____activation Cyl n°4
	  ||_____activation Cyl n°5
	  |______activation Cyl n°6
-POSTCAL : démarrage de l'injection PIC
	00 = pendant l'injection Calculateur (recommandé, évite un trou de 1,4µs à 8µs)
	01 = juste après fin d'injection Calculateur (si calculateur gêné par l'injection PIC)
-ACQPOT	: mode d'acquisition potentiomètre
	00 = acquisition bloquée
	01 = acquisition commandée
	02 = acquisition forcée
-VALPOT : valeur sauvegardée (si ACQPOT=01) ou forcée (si ACQPOT=00) du potentiomètre

Développé avec MPLAB X IDE 3.35

## License

This project is licensed under the GNU General Public License v3.0 only.

All versions of this project, including prior releases and historical
source code, are distributed under the terms of the GNU GPL v3.0,
unless otherwise explicitly stated.
