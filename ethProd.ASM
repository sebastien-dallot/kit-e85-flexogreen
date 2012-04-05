;**********************************************************************
;   This file is a basic code template for object module code         *
;   generation on the PIC16F819. This file contains the               *
;   basic code building blocks to build upon.                         *
;                                                                     *
;   Refer to the MPASM User's Guide for additional information on     *
;   features of the assembler and linker (Document DS33014).          *
;                                                                     *
;   Refer to the respective PIC data sheet for additional             *
;   information on the instruction set.                               *
;                                                                     *
;**********************************************************************
;                                                                     *
;    Filename:      ethProdV6.asm                                     *
;    Date:          05/04/2012                                        *
;    File Version:  V6                                                *
;                                                                     *
;    Author:        Sébastien DALLOT                                  *
;    Company:       FlexoGreen                                        *
;                                                                     *
;                                                                     *
;**********************************************************************
;                                                                     *
;    Files required: P16F819.INC                                      *
;                                                                     *
;                                                                     *
;                                                                     *
;**********************************************************************
;                                                                     *
;    Notes:                                                           *
;         TODO : Gérer une injection plus longue à froid, activé par  *
;                un temps d'attente au démarrage                      *
;                                                                     *
;                                                                     *
;**********************************************************************

    list      p=16F819           ; list directive to define processor
    #include <p16F819.inc>        ; processor specific variable definitions

    errorlevel  -302              ; suppress message 302 from list file

	__CONFIG   _CP_ALL & _WRT_ENABLE_OFF & _CPD_OFF & _CCP1_RB2 & _DEBUG_OFF & _LVP_OFF & _BODEN_OFF & _MCLR_OFF & _WDT_OFF & _PWRTE_ON & _EXTCLK & _HS_OSC

; '__CONFIG' directive is used to embed configuration word within .asm file.
; The lables following the directive are located in the respective .inc file.
; See data sheet for additional information on configuration word settings.

; définition du cablage du PIC
;injection calculateur par cylindre
#DEFINE CALCYL1		PORTA,1	;PIN18
#DEFINE CALCYL2		PORTA,2	;PIN1		
#DEFINE CALCYL3		PORTA,3	;PIN2	
#DEFINE CALCYL4		PORTA,4	;PIN3	
#DEFINE CALCYL5		PORTB,4	;PIN10	
#DEFINE	CALCYL6		PORTB,5	;PIN11

; injection PIC par cylindre
#DEFINE	PICCYL1		PORTB,0	;PIN6
#DEFINE	PICCYL2		PORTB,1	;PIN7
#DEFINE	PICCYL3		PORTB,2	;PIN8
#DEFINE	PICCYL4		PORTB,3	;PIN9
#DEFINE	PICCYL5		PORTB,6	;PIN12
#DEFINE	PICCYL6		PORTB,7	;PIN13

; commande de lecture potentiomètre
#DEFINE	CMDRPOT		PORTA,5 ;PIN4

; témoin démarrage à froid
#DEFINE TDFROID		PORTB,6 ;PIN12

;définition des flags
#DEFINE	preinject	flag,0	; active/desactive les preinjections
#DEFINE	postcalc	flag,1	; injection après/pendant le calculateur
#DEFINE	enwritepot	flag,2 	; active l'enregistrement en eeprom de la valpot
#DEFINE	forceacq	flag,3  ; active/desactive l'acquisition potentiometre à chaque fois
#DEFINE propcal		flag,4	; temps d'injection statique/proportionnel au temps d'injection calculateur
#DEFINE injfroid	flag,5	; ative/desactive le temps d'injection supplémentaire pour le démarrage à froid

;définition des variables communes (même adresse de stockage mais pas utilisées en même temps)
#DEFINE tmpcal			nbpreinj	; mesure du temps injection calc
#DEFINE cptqttmpcalL	delaiL		; décompte du diviseur temps d'injection calc	
#DEFINE	cptqttmpcalH	delaiH
#DEFINE	factpot			qttmpcalL	; nombre de fois que valpot sera compté (mode non proportionnel)
#DEFINE cpttmpreinjL	cptfixeL	; décompte du temps de chaque préinjection
#DEFINE cpttmpreinjH	cptfixeH
#DEFINE	cptfactpot		delaiM		; décompte de la valeur factpot
#DEFINE cpttmpinjfroidL	tmpreinjL	; décompte du temps d'injection supplémentaire pour le démarrage à froid
#DEFINE cpttmpinjfroidH	tmpreinjH

;définition des adresse de parametre EEPROM

#DEFINE	ADDRdelaiL			h'1F'
#DEFINE	ADDRdelaiM			h'1E'
#DEFINE	ADDRdelaiH			h'1D'
#DEFINE	ADDRnbinjfroid		h'25'
#DEFINE	ADDRtmpinjfroidL	h'27'
#DEFINE	ADDRtmpinjfroidH	h'26'
#DEFINE	ADDRnbpreinj		h'2F'
#DEFINE	ADDRtmpreinjL		h'37'
#DEFINE	ADDRtmpreinjH		h'36'
#DEFINE	ADDRcarto			h'3F'
#DEFINE	ADDRfixeL			h'47'
#DEFINE	ADDRfixeH			h'46'
#DEFINE	ADDRpropcal			h'4F'
#DEFINE	ADDRqttmpcalL		h'57'
#DEFINE	ADDRqttmpcalH		h'56'
#DEFINE	ADDRpostcalc		h'5F'
#DEFINE	ADDRforceacq		h'67'
#DEFINE	ADDRvalpot			h'6F'



;***** VARIABLE DEFINITIONS

SHR_VAR		UDATA_SHR
valpot			RES		1		; valeur sauvée du potentiometre de réglage
qttmpcalL		RES		1		; diviseur du temps injection calculateur 
qttmpcalH		RES		1
fixeL			RES		1		; délai fixe avant décompte temps d'injection (1er octet)
fixeH			RES		1		; délai fixe avant décompte temps d'injection (2eme octet)
carto			RES		1		; cartographie des PIN cablés
flag			RES		1		; variable contenant les flag (variables binaires)
nbpreinj		RES		1		; nombre de préinjection avant démarrage
tmpreinjL		RES		1		; durée d'une préinjection
tmpreinjH		RES		1
delaiL			RES		1		; délai d'attente pour l'activation du démarrage à froid
delaiM			RES		1
delaiH			RES		1
cptvalpot		RES		1		; décompte de la valeur valpot
cptfixeL		RES		1		; décompte de la valeur fixeL
cptfixeH		RES		1		; décompte de la valeur fixeH

;variables temporaires
	UDATA_OVR
temp			RES		1		; variable temporaire de sauvegarde

STATIC_VAR	UDATA
nbinjfroid		RES		1		; nombre d'injection enrichies pour démarrage à froid
tmpinjfroidL	RES		1		; durée d'injection supplémentaire pour le démarrage à froid
tmpinjfroidH	RES		1

;**********************************************************************
RESET_VECTOR    CODE    0x0000    ; processor reset vector
        goto    start             ; go to beginning of program


INT_VECTOR      CODE    0x0004    ; interrupt vector location

INTERRUPT

;        movwf   w_temp            ; save off current W register contents
;        movf    STATUS,w          ; move status register into W register
;        movwf   status_temp       ; save off contents of STATUS register


; isr code can go here or be located as a call subroutine elsewhere


;        movf    status_temp,w     ; retrieve copy of STATUS register
;        movwf   STATUS            ; restore pre-isr STATUS register contents
;        swapf   w_temp,f
;        swapf   w_temp,w          ; restore pre-isr W register contents
;        retfie                    ; return from interrupt

MAIN_PROG       CODE

start

		movlw	h'70'
		call 	readeeprom
		call	crypt
		xorlw	h'64'
		call	verif

		movlw	h'71'
		call readeeprom
		call	crypt
		xorlw	h'C4'
		call	verif

		movlw	h'72'
		call readeeprom
		call	crypt
		xorlw	h'54'
		call	verif

		movlw	h'73'
		call readeeprom
		call	crypt
		xorlw	h'85'
		call	verif

		movlw	h'74'
		call readeeprom
		call	crypt
		xorlw	h'F4'
		call	verif

		movlw	h'7B'
		call readeeprom
		call	crypt
		xorlw	h'74'
		call	verif

		movlw	h'7C'
		call readeeprom
		call	crypt
		xorlw	h'25'
		call	verif

		movlw	h'7D'
		call readeeprom
		call	crypt
		xorlw	h'54'
		call	verif

		movlw	h'7E'
		call readeeprom
		call	crypt
		xorlw	h'54'
		call	verif

		movlw	h'7F'
		call readeeprom
		call	crypt
		xorlw	h'E4'
		call	verif
		goto	debut

crypt
		movwf	temp
		swapf	temp
		movfw	temp
		return

verif
		movwf	temp
		incf	temp
		decfsz	temp	
		goto arret
		return

debut
	;configuration du PIC
		;configuration des ports		
		;port A
		banksel	PORTA
		clrf	PORTA		; initialise PORT A à zero
		banksel TRISA		; configuration direction PORT A 1=entrée 0=sortie
		movlw	b'11111111'
		movwf	TRISA
	
		;port B
		banksel	PORTB
		clrf	PORTB		;initialise PORT B à zero
		banksel	TRISB		;configuration direction PORT B
		movlw	b'00110000'
		movwf	TRISB

		;gestion des interrupts
		clrf	INTCON		;initialise autorisation interruption a zero
		bcf 	INTCON,GIE	;desactivation interruptions générales
		
		;configuration du port analogique RA0
		banksel ADCON1
		movlw	b'00011110' ;port RA0 analogique, les autres numériques, résultat dans ADRESH
		movwf	ADCON1
		banksel	ADCON0
		movlw	b'10000000' ;clock Fosc/32 et ...
		movwf	ADCON0		;port RA0 selectionné, convertisseur A/D désactivé

		;configuration du timer
		banksel OPTION_REG
		movlw	b'10000111'
		movwf	OPTION_REG

		;initialisation des variables
		clrf	flag		; mise à zero des flag
		
	;lecture en EEPROM
		; délai fixe d'injection supplémentaire (en cycle proc)
		movlw	ADDRfixeL	; parametrage de l'adresse EEPROM à lire
		call	readeeprom	; appel de la fonction lire EEPROM
		movwf	fixeL		; enregistrement du résultat
		incf	fixeL		; ici on incrémente sinon 0=256 et 1=0
		movlw	ADDRfixeH
		call	readeeprom
		movwf	fixeH
		incf	fixeH		

		; temps d'injection pic (en cycle processeur), 0=256
		; non utilisé car acquisition du potentiometre pendant le tmp inj calculateur
		movlw	ADDRvalpot
		call	readeeprom
		movwf	valpot
		
		; multiplicateur du temps, max 255 (0=256) ou diviseur du temps d'injection calculateur si mode proportionnel
		movlw	ADDRqttmpcalL
		call	readeeprom
		movwf	qttmpcalL
		incf	qttmpcalL
		movlw	ADDRqttmpcalH
		call	readeeprom
		movwf	qttmpcalH
		incf	qttmpcalH
	
		; flag de début d'injection PIC après injection calculateur
		movlw	ADDRpostcalc
		call	readeeprom
		movwf	temp
		btfsc	temp,0
		bsf		postcalc

		; flag d'acquisition potentiomètre forcée
		movlw	ADDRforceacq
		call	readeeprom
		movwf	temp
		btfsc	temp,0
		bsf		forceacq
		
		; flag proportionnel au calculateur
		movlw	ADDRpropcal
		call	readeeprom
		movwf	temp
		btfsc	temp,0
		bsf		propcal

		; durée d'une préinjection (en cylcle processeur) ; (0=0)
		movlw	ADDRtmpreinjL	
		call	readeeprom	
		movwf	tmpreinjL		
		incf	tmpreinjL		
		movlw	ADDRtmpreinjH
		call	readeeprom
		movwf	tmpreinjH
		incf	tmpreinjH

		; nombre de préinjection (0=pas de préinjection)
		movlw	ADDRnbpreinj
		call	readeeprom
		movwf	nbpreinj
		incf	nbpreinj	; increment
		decfsz	nbpreinj	; pour tester le décrement
		bsf		preinject	; flag de préinjection

		; délai d'activation démarrage à froid
		movlw	ADDRdelaiL
		call	readeeprom
		movwf	delaiL
		incf	delaiL
		movlw	ADDRdelaiM
		call	readeeprom
		movwf	delaiM
		incf	delaiM
		movlw	ADDRdelaiH
		call	readeeprom
		movwf	delaiH
		incf	delaiH

		;chargement de la cartographie
		movlw	ADDRcarto
		call 	readeeprom
		movwf	carto

		; durée d'injection supplémentaire pour démarrage à froid
		movlw	ADDRtmpinjfroidL
		call 	readeeprom
		banksel tmpinjfroidL
		movwf	tmpinjfroidL
		incf	tmpinjfroidL
		movlw	ADDRtmpinjfroidH
		call 	readeeprom
		banksel tmpinjfroidH
		movwf	tmpinjfroidH
		incf	tmpinjfroidH

		; nombre de premières injections enrichies pour leémarrage à froid
		movlw	ADDRnbinjfroid
		call 	readeeprom
		banksel nbinjfroid
		movwf	nbinjfroid		

		banksel 0 ;selectionne bank avec référence à PORTA et B pour controler l'état des PIN

main

;####### prédémarrage

; on detecte quel PIN du pic sont reliés (automatique carte 4cyl 6cyl 8cyl 1ère génération)
detectcyl
		btfss	carto,0		; on teste si l'on doit autoconfigurer la cartographie
		goto	findetectcyl	; sinon on saute l'autoconfiguration
		btfsc	CALCYL1		; on teste si cyl1 est à l'état bas
		bsf		carto,1		; sinon l'injecteur sur cyl1 est sous tension, il est cablé
		btfsc	CALCYL2
		bsf		carto,2
		btfsc	CALCYL3
		bsf		carto,3
		btfsc	CALCYL4
		bsf		carto,4
		btfsc	CALCYL5
		bsf		carto,5
		btfsc	CALCYL6
		bsf		carto,6
findetectcyl

delaifroid	; délai de démarrage pour activer le démarrage à froid
		btfss	carto,1		; on teste si cyl1 est cablé
		goto	$+3			; sinon on saute au cyl suivant
		btfss	CALCYL1		; on teste si cyl1 est à l'état haut
		goto	demar		; sinon le calculateur injecte sur cyl1, on a démarré avant l'activation du démarrage à froid
		btfss	carto,2
		goto	$+3
		btfss	CALCYL2
		goto	demar
		btfss	carto,3
		goto	$+3
		btfss	CALCYL3
		goto	demar
		btfss	carto,4
		goto	$+3
		btfss	CALCYL4
		goto	demar
		btfss	carto,5
		goto	$+3
		btfss	CALCYL5
		goto	demar
		btfss	carto,6
		goto	$+3
		btfss	CALCYL6
		goto	demar

		decfsz	delaiL
		goto 	delaifroid
		decfsz	delaiM
		goto 	delaifroid
		decfsz	delaiH
		goto 	delaifroid

		banksel nbinjfroid
		incf	nbinjfroid	; test si le nombre d'injections enrichies est a zero	
		decfsz	nbinjfroid	; alors on sautera l'activation des injections enrichies
		call	setdfroid	; délai passé et nombre injection enrichies non nul > activation des injections enrichies
		banksel 0

;préinjection pour contourner les démarrages trop difficiles
		btfss	preinject		; on test s'il est demandé une préinjection
		goto 	demar			; si non on scan tout de suite

cyclepreinj
		call	preinjection	; on effectue une preinjection
		decfsz	nbpreinj		; on test s'il reste des preinjections à faire
		goto 	cyclepreinj		; s'il en reste on reprend le cycle de preinjection
		goto	demar			; sinon on commence le scan

preinjection
		btfsc	carto,1		; si le cyl1 est cablé
		call	preinjcyl1	; on preinjecte le cyl1
		btfsc	carto,2
		call	preinjcyl2
		btfsc	carto,3
		call	preinjcyl3
		btfsc	carto,4
		call	preinjcyl4
		btfsc	carto,5
		call	preinjcyl5
		btfsc	carto,6
		call	preinjcyl6
		return

preinjcyl1
		bsf		PICCYL1				; début préinjection cyl1
		call	tmppreinjection		; attente du temps de pré injection
		bcf		PICCYL1				; fin préinjection cyl1
		return
preinjcyl2
		bsf		PICCYL2
		call	tmppreinjection
		bcf		PICCYL2
		return
preinjcyl3
		bsf		PICCYL3
		call	tmppreinjection
		bcf		PICCYL3
		return
preinjcyl4
		bsf		PICCYL4
		call	tmppreinjection
		bcf		PICCYL4
		return
preinjcyl5
		bsf		PICCYL5
		call	tmppreinjection
		bcf		PICCYL5
		return
preinjcyl6
		bsf		PICCYL6
		call	tmppreinjection
		bcf		PICCYL6
		return

;####### TRAITEMENT
demar
		call	initvalcpt

;détection d'injection calculateur ...
scan
		btfss	forceacq	; on teste si on a forcé l'acquisition potentiometre (pas de test commande d'acquisition)
		call	testcmdacq	; sinon on vérifie si on demande l'acquisition
		btfss	CALCYL1		; on teste si cyl1 est à l'état haut
		call	ipiccyl1	; sinon le calculateur injecte sur cyl1, on traite cyl1
		btfss	CALCYL2
		call	ipiccyl2
		btfss	CALCYL3
		call	ipiccyl3
		btfss	CALCYL4
		call	ipiccyl4
		btfss	CALCYL5
		call	ipiccyl5
		btfss	CALCYL6
		call	ipiccyl6
		goto 	scan

testcmdacq
		
		btfss	CMDRPOT			; on teste si on demande l'acquisition (PIN de commande acquisition POT état haut)
		goto	testwrite		; sinon on va d'ecrire en eeprom s'il le faut (dernier tour était une lecture POT)
		call	readpot			; si oui on effectue l'acquisition
		return
testwrite
		btfsc	enwritepot		; on teste si le dernier tour était une lecture POT (qui active l'enregistrement de la val POT)
		call	writepot		; si oui on enregistre en EEPROM la valeur POT
		return
		
;injections PIC
ipiccyl1
		btfss	carto,1			; on vérifie si cyl1 est cablé
		return					; sinon on continue le scan cylindre
		btfss	postcalc		; on test s'il on doit injecter après le calculateur
		bsf		PICCYL1			; sinon on commence l'injection sur cyl1 pendant calculateur
		call	initvalcpt		; on initialise les variables de décompte
		call	inctmpcalc		; on compte 1e temps d'injection calculateur
		btfss	CALCYL1 		; on test si cyl1 est remonté à l'état haut (fin d'injection calculateur)
		goto	$-2 			; sinon on reteste en comptant
		bsf		PICCYL1			; on commence l'injection sur cyl1 après calculateur (inactif si injection sur cyl1 pendant calculteur)
		call	tmpinjection 	; on attend le temps d'injection supplémentaire
		bcf		PICCYL1			; on arrete l'injection sur cyl1
		return					; on continue le scan cylindre

ipiccyl2
		btfss	carto,2
		return	
		btfss	postcalc
		bsf		PICCYL2
		call	initvalcpt
		call	inctmpcalc
		btfss	CALCYL2 
		goto	$-2
		bsf		PICCYL2		
		call	tmpinjection 
		bcf		PICCYL2		
		return

ipiccyl3
		btfss	carto,3
		return	
		btfss	postcalc
		bsf		PICCYL3
		call	initvalcpt
		call	inctmpcalc
		btfss	CALCYL3 
		goto	$-2
		bsf		PICCYL3		
		call	tmpinjection 
		bcf		PICCYL3		
		return

ipiccyl4
		btfss	carto,4
		return	
		btfss	postcalc
		bsf		PICCYL4
		call	initvalcpt
		call	inctmpcalc
		btfss	CALCYL4
		goto	$-2
		bsf		PICCYL4	
		call	tmpinjection 
		bcf		PICCYL4		
		return

ipiccyl5
		btfss	carto,5
		return
		btfss	postcalc
		bsf		PICCYL5
		call	initvalcpt
		call	inctmpcalc
		btfss	CALCYL5
		goto	$-2
		bsf		PICCYL5	
		call	tmpinjection 
		bcf		PICCYL5		
		return

ipiccyl6
		btfss	carto,6
		return
		btfss	postcalc
		bsf		PICCYL6
		call	initvalcpt
		call	inctmpcalc
		btfss	CALCYL6
		goto	$-2
		bsf		PICCYL6	
		call	tmpinjection 
		bcf		PICCYL6		
		return

initvalcpt
		btfss	injfroid
		goto	$+9
		banksel tmpinjfroidL	; banksel=2 instructions
		movfw	tmpinjfroidL 	; initialise le décompte du temps d'injection supplémentaire à froid
		movwf	cpttmpinjfroidL
		movfw	tmpinjfroidH
		movwf	cpttmpinjfroidH
		banksel 0
		btfsc	forceacq		; on vérifie si on a forcé l'acquisition
		call 	readpot			; si oui on lit la valeur potentiometre
		movfw	factpot			; initialise le décompte du multiplicateur
		movwf	cptfactpot
		movfw	fixeL			; initialise le décompte du temps fixe ( 1er octet)
		movwf	cptfixeL
		movfw	fixeH			; initialise le décompte du temps fixe ( 2eme octet)
		movwf	cptfixeH
		movfw	qttmpcalL		; réinitialisation du décompte du diviseur de temps injection calculateur
		movwf	cptqttmpcalL	
		movfw	qttmpcalH
		movwf	cptqttmpcalH
		clrf	tmpcal			; remise à zéro temps calculateur
		return

inctmpcalc
		decfsz	cptqttmpcalL ; décompte du diviseur
		return
		decfsz	cptqttmpcalH
		return
		;reinitialisation du décompte du diviseur
		movfw	qttmpcalL
		movwf	cptqttmpcalL
		movfw	qttmpcalH
		movwf	cptqttmpcalH

		incfsz	tmpcal	; incrémente une unité de temps d'injection calculateur
		return	
		decf	tmpcal ; antiavance si arrivé au max (pour ne pas repartir à zéro)
		return
		

;####### FONCTIONS
;fonction d'attente pour temps d'injection supplémentaire
tmpinjection
injriche ; délai fixe d'injection supplémentaire pour le démarrage à froid
		btfss	injfroid		; on test si on doit faire l'injection enrichie pour le démarrage à froid
		goto	injfixe 		; sinon on va direct à l'injection fixe
		decfsz	cpttmpinjfroidL ; décompte du temps d'injection supplémentaire
		goto	$-1
		decfsz	cpttmpinjfroidH
		goto	$-3
		banksel nbinjfroid
		decfsz	nbinjfroid		; décompte du nombre d'injections enrichies restantes
		goto	$+2				; s'il en reste on continue sur l'injection fixe
		call 	stopdfroid		; s'il n'en reste plus, on désactive les injections enrichies
		banksel	0
injfixe	; délai fixe d'injection avant injection temps potentiometre
		decfsz	cptfixeL
		goto 	$-1
		decfsz	cptfixeH
		goto	$-3 	
initcptvalpot	; initialise le décompte du potentiometre
		movfw	valpot
		movwf	cptvalpot
		decfsz	cptvalpot 		; on décompte le nb de cycles pour la durée d'injection jusqu'a 0
		goto	$-1
		btfss	propcal
		goto	initfactpot
		decfsz	tmpcal
		goto	initcptvalpot
		return
initfactpot
		decfsz	cptfactpot 		; on décompte le multiplicateur jusqu'a 0
		goto	initcptvalpot
		return


;fonction d'attente pour le temps d'une préinjection
tmppreinjection
		movfw	tmpreinjL		; initialisation du compteur de durée d'une préinjection
		movwf	cpttmpreinjL
		movfw	tmpreinjH		
		movwf	cpttmpreinjH
		decfsz	cpttmpreinjL 	; on décompte la durée de préinjection jusqu'a 0
		goto	$-1
		decfsz	cpttmpreinjH 	; on décompte la durée de préinjection jusqu'a 0
		goto	$-3
		return					

;fonction d'acquisition valeur potentiometre
readpot
		bsf		enwritepot	;on active le flag d'ecriture en eeprom pour lorsque l'on quittera le mode acquisition
		bsf		ADCON0,0	;on démarre le convertisseur
		bsf		ADCON0,2	;on démarre l'acquisition
		btfsc	ADCON0,2	;on detecte la fin de l'acquisition
		goto 	$-1
		incf	ADRESH		;on ajoute 1 sinon 0=256 !
		movfw	ADRESH		;récupère le résultat d'acquisition dans le travail	
		movwf	valpot		; et sauvegarde dans valpot
		return

;fonction d'acivation démarrage à froid
setdfroid
		bsf injfroid
		banksel 0
		bsf TDFROID
		return

;fonction de désactivation démarrage à froid
stopdfroid
		bcf injfroid
		banksel 0
		bcf TDFROID
		return

;fonction lecture EEPROM
readeeprom
		BANKSEL EEADR 		; Select Bank of EEADR
		MOVWF EEADR 		; Data Memory Address
							; to read
		BANKSEL EECON1 		; Select Bank of EECON1
		BCF EECON1, EEPGD 	; Point to Data memory
		BSF EECON1, RD 		; EE Read
		BANKSEL EEDATA 		; Select Bank of EEDATA
		MOVFW EEDATA		; W = EEDATA
		return

;fonction d'écriture valpot en EEPROM
writepot
		btfss	enwritepot	; on teste si l'on vient du mode acquisition, s'il faut sauver valpot en EEPROM
		return				; sinon on arrete
		BANKSEL EEADR 		; Select Bank of EEADR

		MOVLW ADDRvalpot	; Data Memory Address to write		;adresse 27h
		MOVWF EEADR 
					 
		MOVFW valpot	; Data Memory Value to write		;injcalL
		MOVWF EEDATA 
		 
		BANKSEL EECON1 		; Select Bank of EECON1
		 
		BCF EECON1, EEPGD 	; Point to DATA memory
		 
		BSF EECON1, WREN 	; Enable writes
;		BCF INTCON, GIE 	; Disable INTs.
		MOVLW h'55' 			;
		MOVWF EECON2 		; Write 55h
		MOVLW h'AA'
		MOVWF EECON2 		; Write AAh
		BSF EECON1, WR 		; Set WR bit to begin write

;		BSF INTCON, GIE 	; Enable INTs.
		BCF EECON1, WREN 	; Disable writes
						 
		BTFSC EECON1, WR 	; Wait for write to complete
		GOTO $-1 
		bcf	enwritepot		; on desactive l'écriture en eeprom
		banksel 0
		return

arret
		sleep

; initialize eeprom locations

EE      CODE    0x2100
        DE  "EthProd "
		DE	"V6      "
		DE	"        "
		DE	"DFROI", 0x10, 0xFF, 0xFF
		DE	"IRICH" 0xFF, 0x10, 0x00
		DE	"NBPREI ", 0x02
		DE	"TMPREI", 0x80, 0x00
		DE	"CARTO  ", 0x1E
		DE  "FIXE  ", 0x00, 0x00 
		DE	"PROPCAL", 0x01
		DE	"MULTI ", 0x01, 0x06
		DE	"POSTCAL", 0x00
		DE	"FORCPOT", 0x01				
		DE	"POT    ", 0x00
		DE	"FLEXO---"
		DE	"---GREEN"

        END                       ; directive 'end of program'

