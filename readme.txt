les paramètres modifiables de la V4

FIXE : sur 2 octets c'est l'ancienne valeur DELAI, c'est la partie fixe de
l'injection PIC
POT : sur 1 octet, valeur potentiometre (ancienne VAR inutilisé)
MULTI : comme V3
PREINJ : comme V3
NBPREI : comme V3
TMPREI :comme V3
POSTCAL : comme V3
DELAI : sur 3 octets, délai de démarrage du PIC pour attendre la mise en
pression de la pompe a essence avant la préinjection, on peut attendre de
0 à 8s max
FORCPOT : 01 =on oblige à faire l'acquisition de la valeur du
potentiometre tout le temps
           00= on lit la valeur potentiometre en EEPROM
CARTO : définition du cablage du PIC
          01 = automatique
après c'est en binaire on met 1 là ou on dis que c'est cablé
exemple pour forcer en 4 cyl
cyl6|cyl5|cyl4|cyl3|cyl2|cyl1|auto
  0    0   1    1     1   1    0    = 1E en hexa (a convertir avec calculete

si on veu un V4 branché diféremment :
  1    1   0    0     1   1    0    = 66 en hexa

on un 2 injecteur :
  0    0   1    0     0   1    0    = 12 en hexa


pour le potentiometre
si FORCPOT est à 01, on marche comme avant lecture du potentiometre

si FORCPOT est à 00 , on lit la valeur POT en eeprom et :
 si on met une tension sur le PIN4, on fait la lecture potentiometre
 et quand on enleve la tension sur PIN4, ça enregistre en EEPROM
 et ça n'utilise plus le potentiometre
 le simple fait de toucher le PIN4 avec les doigts suffit a declencher,
faudra voir ce que ça donne sur le moteur.

j'ai enlevé la séquence d'attente de l'alimentation des injecteurs car ça
sert a rien puisque dès que le boitier est alimenté, les PIN cablé le
sont, meme si les injecteurs ne sont pas alimentés