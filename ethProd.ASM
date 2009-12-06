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
;    Filename:      ethProdV3.asm                                     *
;    Date:          04/12/2009                                        *
;    File Version:  V3                                                *
;                                                                     *
;    Author:                                                          *
;    Company:                                                         *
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
;         TODO : lecture des paramètres en EEPROM                     *
;                                                                     *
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

;définition des flags
#DEFINE	preinject	flag,0
#DEFINE	postcalc	flag,1

;définition des adresse de parametre EEPROM
#DEFINE	ADDRdelaiL		h'27'
#DEFINE	ADDRdelaiH		h'26'
#DEFINE	ADDRvalpot		h'2F'
#DEFINE	ADDRfactpot		h'37'
#DEFINE	ADDRpreinj		h'3F'
#DEFINE	ADDRnbpreinj	h'47'
#DEFINE	ADDRtmpreinj	h'4F'
#DEFINE	ADDRpostcalc	h'57'	
	
;***** VARIABLE DEFINITIONS (examples)

; example of using Shared Uninitialized Data Section
INT_VAR     UDATA_SHR     
;w_temp      RES     1       ; variable used for context saving 
;status_temp RES     1       ; variable used for context saving
valpot		RES		1 		; valeur sauvée du potentiometre de réglage
factpot		RES		1		; nombre de fois que valpot sera compté
delaiL		RES		1		; délai fixe avant décompte temps d'injection (1er octet)
delaiH		RES		1		; délai fixe avant décompte temps d'injection (2eme octet)
cptvalpot	RES		1		; décompte de la valeur valpot
cptfactpot	RES		1		; décompte de la valeur factpot
cptdelaiL	RES		1		; décompte de la valeur delaiL
cptdelaiH	RES		1		; décompte de la valeur delaiH
carto		RES		1		; cartographie des PIN cablés
flag		RES		1		; variable contenant les flag de preinjection avant démarrage
nbpreinj	RES		1		; nombre de préinjection avant démarrage
tmpreinj	RES		1		; durée d'une préinjection
cpttmpreinj	RES		1		; décompte de la valeur tmpreinjc
test		RES		1		; variable temporaire de test pour les flag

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

		;initialisation des variables
		clrf	flag		; mise à zero des flag
		clrf	carto		; mise à zero cartographie
		
	;lecture en EEPROM
		; délai fixe d'injection supplémentaire (en cycle proc), max 255 (0=256) (1=aucun)
		movlw	ADDRdelaiL	; parametrage de l'adresse EEPROM à lire
		call	readeeprom	; appel de la fonction lire EEPROM
		movwf	delaiL		; enregistrement du résultat
		incf	delaiL		; ici on incrémente sinon 0=256 et 1=0
		movlw	ADDRdelaiH
		call	readeeprom
		movwf	delaiH
		incf	delaiH		

		; temps d'injection supplémentaire (en cycle processeur), max 255 (0=256)
		; non utilisé car acquisition du potentiometre pendant le tmp inj calculateur
		;movlw	ADDRvalpot
		;call	readeeprom
		;movwf	valpot
		
		; multiplicateur du temps, max 255 (0=256)
		movlw	ADDRfactpot
		call	readeeprom
		movwf	factpot		

		; flag de préinjection
		movlw	ADDRpreinj
		call	readeeprom
		movwf	test
		btfsc	test,0
		bsf		preinject
	
		; flag de début d'injection PIC après injection calculateur
		movlw	ADDRpostcalc
		call	readeeprom
		movwf	test
		btfsc	test,0
		bsf		postcalc

		; durée d'une préinjection (en cylcle processeur) ; (0=256)
		movlw	ADDRtmpreinj
		call	readeeprom
		movwf	tmpreinj	

main

;####### prédémarrage
		banksel 0 ;selectionne bank avec référence à PORTA et B pour controler l'état des PIN

;attente de la mise sous tension des injecteurs
tension
		btfsc	CALCYL1		; on teste si cyl1 est à l'état bas
		goto	detectcyl	; sinon l'injecteur sur cyl1 est sous tension, on démmare
		btfsc	CALCYL2
		goto	detectcyl
		btfsc	CALCYL3
		goto	detectcyl
		btfsc	CALCYL4
		goto	detectcyl
		btfsc	CALCYL5
		goto	detectcyl
		btfsc	CALCYL6
		goto	detectcyl
		goto	tension		; aucun injecteur n'est sous tension, on continue de scanner

; on detecte quel PIN du pic sont reliés (automatique carte 4cyl 6cyl 8cyl 1ère génération)
detectcyl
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

;préinjection pour contourner les démarrages difficiles
		btfss	preinject		; on test s'il est demandé une préinjection
		goto 	scan			; si non on scan tout de suite
cyclepreinj
		call	preinjection	; on effectue une preinjection
		decfsz	nbpreinj		; on test s'il reste des preinjections à faire
		goto 	cyclepreinj		; s'il en reste on reprend le cycle de preinjection
		goto	scan			; sinon on commence le scan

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
;détection d'injection calculateur ...
scan
		banksel 0

; ... selon la cartographie détectée
rescan
		btfsc	carto,1
		call	scancyl1
		btfsc	carto,2
		call	scancyl2
		btfsc	carto,3
		call	scancyl3
		btfsc	carto,4
		call	scancyl4
		btfsc	carto,5
		call	scancyl5
		btfsc	carto,6
		call	scancyl6
		goto	rescan	

scancyl1
		btfss	CALCYL1		; on teste si cyl1 est à l'état haut
		goto	ipiccyl1	; sinon le calculateur injecte sur cyl1, on traite cyl1
		return				; si oui le calculateur n'injecte pas et on continue le scan
scancyl2
		btfss	CALCYL2
		goto	ipiccyl2
		return
scancyl3
		btfss	CALCYL3
		goto	ipiccyl3
		return
scancyl4
		btfss	CALCYL4
		goto	ipiccyl4
		return
scancyl5
		btfss	CALCYL5
		goto	ipiccyl5
		return
scancyl6
		btfss	CALCYL6
		goto	ipiccyl6
		return

;injection PIC
ipiccyl1
		btfss	postcalc		; on test s'il on doit injecter après le calculateur
		bsf		PICCYL1			; sinon on commence l'injection sur cyl1 pendant calculateur
		call	initvalcpt		; on initialise les variables de décompte
attfincyl1
		btfss	CALCYL1 		; on test si cyl1 est remonté à l'état haut (fin d'injection calculateur)
		goto	attfincyl1 		; sinon on boucle
		bsf		PICCYL1			; on commence l'injection sur cyl1 après calculateur
		call	tmpinjection 	; on attend le temps d'injection supplémentaire
		bcf		PICCYL1			; on arrete l'injection sur cyl1
		goto	scan			; on scan les cylindres

ipiccyl2
		btfss	postcalc
		bsf		PICCYL2
		call	initvalcpt
attfincyl2
		btfss	CALCYL2 
		goto	attfincyl2 	
		bsf		PICCYL2		
		call	tmpinjection 
		bcf		PICCYL2		
		goto	scan

ipiccyl3
		btfss	postcalc
		bsf		PICCYL3
		call	initvalcpt
attfincyl3
		btfss	CALCYL3 
		goto	attfincyl3 	
		bsf		PICCYL3		
		call	tmpinjection 
		bcf		PICCYL3		
		goto	scan

ipiccyl4
		btfss	postcalc
		bsf		PICCYL4
		call	initvalcpt
attfincyl4
		btfss	CALCYL4
		goto	attfincyl4
		bsf		PICCYL4	
		call	tmpinjection 
		bcf		PICCYL4		
		goto	scan

ipiccyl5
		btfss	postcalc
		bsf		PICCYL5
		call	initvalcpt
attfincyl5
		btfss	CALCYL5
		goto	attfincyl5
		bsf		PICCYL5	
		call	tmpinjection 
		bcf		PICCYL5		
		goto	scan

ipiccyl6
		btfss	postcalc
		bsf		PICCYL6
		call	initvalcpt
attfincyl6
		btfss	CALCYL6
		goto	attfincyl6
		bsf		PICCYL6	
		call	tmpinjection 
		bcf		PICCYL6		
		goto	scan

initvalcpt
		call 	readpot		; lire la valeur potentiometre
		movwf	valpot		; et sauvegarde dans valpot
		movfw	factpot		; initialise le décompte du multiplicateur
		movwf	cptfactpot
		movfw	delaiL		; initialise le décompte du delai ( 1er octet)
		movwf	cptdelaiL
		movfw	delaiH		; initialise le décompte du delai ( 2eme octet)
		movwf	cptdelaiH
		return

;####### FONCTIONS
;fonction d'attente pour temps d'injection supplémentaire
tmpinjection
attentedelai	; délai fixe d'injection avant injection temps potentiometre
		decfsz	cptdelaiL
		goto 	attentedelai
		decfsz	cptdelaiH
		goto	attentedelai
initcptvalpot	; initialise le décompte du potentiometre
		movfw	valpot
		movwf	cptvalpot
attente			; attente pendant l'injection temps potentiometre
		decfsz	cptvalpot 		; on décompte le nb de cycles pour la durée d'injection jusqu'a 0
		goto	attente
		decfsz	cptfactpot 		; on décompte le multiplicateur jusqu'a 0
		goto	initcptvalpot
		return

;fonction d'attente pour le temps d'une préinjection
tmppreinjection
		movfw	tmpreinj		; initialisation du compteur de durée d'une préinjection
		movwf	cpttmpreinj
attentepreinj	; attente pendant la préinjection
		decfsz	cpttmpreinj 	; on décompte la durée de préinjection jusqu'a 0
		goto	attentepreinj
		return					

;fonction d'acquisition valeur potentiometre
readpot
		bsf		ADCON0,0	;on démarre le convertisseur
		bsf		ADCON0,2	;on démarre l'acquisition
detectacq
		btfsc	ADCON0,2	;on detecte la fin de l'acquisition
		goto 	detectacq
		incf	ADRESH		;on ajoute 1 sinon 0=256 !
		movfw	ADRESH		;récupère le résultat d'acquisition dans le travail	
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

; initialize eeprom locations

EE      CODE    0x2100
        DE  "Ethanol Product V3              DELAI "0x00, 0x00, "VAR    ", 0x00, "MULTI  ", 0x06, "PREINJ ", 0x01, "NBPREI ", 0x14, "TMPREI ", 0x00, "POSTCAL", 0x01,"        FLEXO   GREEN   "


        END                       ; directive 'end of program'

