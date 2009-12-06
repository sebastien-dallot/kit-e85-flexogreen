

Notes :

-Calcul de valeur potentiometre et initialisation des compteurs pendant injection calculateur
-délai possible fixe additonnel paramétrable avant temps d'injection valeur potentiometre
-multiplicateur paramétrable du temps d'injection valeur potentiometre
-preinjection desactivable avant démarrage, avec nombre de preinjection parametrable et temps de chaque preinjection paamétrable
-injection PIC pendant ou après injection calculateur paramétrable
-les paramètres sont modifiables en EEPROM au moment de la programmation du PIC

Notice des paramètres EEPROM :

les valeurs sont a entrer en Hexadecimal

DELAI : délai fixe d'injection pic sur 2 octet pour pouvoir aller au dessus de 256
	attention à ne pas mettre une valeur trop grande
	(ici 0000=0 , en realité c'est le delai minimum car on en a forcément un)
VAR : n'est pas utilisé
MULTI: multiplicateur valeur potentiometre sur 1 octet (00=256)
PREINJ : activation de preinjection (00=desactivé, 01=activé)
NBPREI : nombre de preinjection (00=256)
TMPREI : temps de préinjection (00=256)
POSTCAL : 01=injection après calculateur 00=injection pendant le calculateur


valeurs par defaut :

DELAI : 0000
MULTI : 06
PREINJ : 01
NBPREI : 14
TMPREI : 00
POSTCAL: 01
