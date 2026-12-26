;**********************************************************************
;                                                                     *
; ethProd - Kit de convertion des moteurs à injection essence pour E85*
;                                                                     *
; Copyright (C) 2026 Sébastien Dallot                                 *
;                                                                     *
; This program is free software: you can redistribute it and/or modify*
; it under the terms of the GNU General Public License as published by*
; the Free Software Foundation, either version 3 of the License, or   *
; (at your option) any later version.                                 *
;                                                                     *
; SPDX-License-Identifier: GPL-3.0-or-later                           *
;                                                                     *
;**********************************************************************
;                                                                     *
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
;    Filename:      ethProdV7.5.asm                                   *
;    Date:          11/12/2026 (Evol 7-11 + Bugs 7-11)                *
;    File Version:  V7.5                                              *
;                                                                     *
;    Author:        Sébastien DALLOT                                  *
;    Company:       FlexoGreen                                        *
;                                                                     *
;                                                                     *
;**********************************************************************
;                                                                     *
;    Files required: P16F819.INC                                      *
;                    16f819_g.lkr                                     *
;                                                                     *
;                                                                     *
;**********************************************************************
;                                                                     *
;   Bug 1 : blocage en interruption sans injection PIC > voir rustine *
;   Bug 2 : RA4 étant de type ST, detection de démarrage anormal      *
;           détection desactivé pour ce pin (CALCYL4)                 *
;**********************************************************************
;   ChangeLog V7.1						      *
;                                                                     *
;   Bug 3 : un décallage dans les commentaires pour désactiver la     *
;	    détection de démarrage sur le pin CALCYL4 arretait le     *
;	    délai de démarrage à froid dès le départ		      *
;                                                                     *
;   Evol 1 : démarrage du timer d'injection riche à partir de	      *
;	     la détection de la première injection		      *
;   Evol 2 : Allumage de la LED témoin pendant la période	      *
;	     d'injection riche					      *
;   Evol 3 : prise en compte du TmpsIPICCylXL > arrondi		      *
;	     si TmpsIPICCylXL est > 128 TmpsIPICCylXH est incrémenté  *
;   Evol 4 : redondance de code supprimée par les Macros	      *
;	     SAVTCAL et GETTPIC					      *
;**********************************************************************
;   ChangeLog V7.2						      *
;                                                                     *    
;   Bug 4 : Sur certains véhicules la preinjection ne s'arrête pas    *
;	    lors d'une preinjection sur tous les cylindres	      *
;	    en même temps. La préinjection cylindre par cylindre      *
;	    règle le problème					      *
;********************************************************************** 
;   ChangeLog V7.3                                                    *
;								      *
;   Bug 5 : sur scanCyl 6					      *
;	    "goto	ICalCyl6Stop" au lieu de "call	ICalCyl6Stop" *
;	    causant un bug majeur avec une boucle sur Cyl5            *
;           si Cyl6 utilisé                                           *
;								      *
;   Evol 5 : parametrage EEPROM pour choisir le type de preinjection  *
;       - preinjection simultanée sur tous les cylindres              *
;         ex: Rover pour que les cylindres aient la meme quantité vu  *
;	      que la pompe a essence met en pression une seule fois   *
;       - preinjection sequentielles cylindre pas cylindre            *
;            ex: PSA qui n'arrete plus la preinjection et rempli les  *
;                les cylindres si on les preinjecte tous d'un coup    *
;**********************************************************************
;   ChangeLog V7.4                                                    *
;								      *
;   Bug 6 : sur ICalCyl2Start il manquait le test sur postIcalCyl2    *
;	    provoquant une mauvaise gestion du cylindre 2             *
;								      *
;   Evol 6 : Sauvegarde du potentiomètre en EEPROM au démarrage si    *
;            acquisition potentiomètre forcée                         *
;								      *
;**********************************************************************
;   ChangeLog V7.5                                                    *
;								      *
;   Evol 7 : si %IPIC = 04 les injections normales sont désactivées   *
;            si %IRIC = 04 les injections enrichies sont désactivées  *
;   Evol 8 : si valpot = 00 les injections sont désactivées	      *
;   Evol 9 : à l'arret on s'assure que les injections sont arrêtées   *
;   Evol 10: à la fin du délai injections riches on augmente +1       *
;		le préscaler pour diminuer progressivement la durée   *
;		d'injection jusqu'à injection normale		      *
;		ou arret si injection normale desactivée              *
;   Evol 11: initialisation des variables à zéro dès le départ        *
;   Bug 7 : comparaison %IRICH / %IPIC faussee (valeur brute comparee *
;           a une valeur au format T1CON) > enrichi parfois actif     *
;           a tort quand %IRICH >= %IPIC                              *
;   Bug 8 : preinjection simultanee : tmpPreInj non initialise        *
;           (duree aleatoire)                                         *
;   Bug 9 : interruption Timer0 possible hors banque 0 pendant        *
;           writepot (BANKSEL BANK0 force dans les interruptions)     *
;   Bug 10: TMR0IF non efface au demarrage du Timer0                  *
;   Bug 11: DIRICH=0 > 255s d'enrichi (desormais desactive)           *
;**********************************************************************

    
    list      p=16F819           ; list directive to define processor
    #include <p16F819.inc>        ; processor specific variable definitions

    errorlevel  -302              ; suppress message 302 from list file

    __CONFIG   _CP_ALL & _DEBUG_OFF & _WRT_ENABLE_OFF & _CPD_OFF & _LVP_OFF & _BODEN_OFF & _MCLR_OFF & _WDT_OFF & _PWRTE_ON & _HS_OSC

; '__CONFIG' directive is used to embed configuration word within .asm file.
; The lables following the directive are located in the respective .inc file.
; See data sheet for additional information on configuration word settings.

;<editor-fold defaultstate="collapsed" desc="DEFINE">
; configuration en dur (conf en EEPROM inutile)
#DEFINE	tmpLEDReady	 D'2'	; 0,2s avec Timer0 sur 0,1s
#DEFINE	nbTestCmdReadPot D'10'  ; nombre de test de la présence de la commande manuelle de lecture potentiomètre

; Timer0
#DEFINE Timer1s		D'76'	; Timer sur 1s (pour prescaler à 256)
#DEFINE	Timer0.1s	D'15'	; Timer sur 0,1s (pour prescaler à 128)

    
; définition du cablage du PIC
;injection calculateur par cylindre
#DEFINE CALCYL1		PORTA,1	;PIN18
#DEFINE CALCYL2		PORTA,2	;PIN1		
#DEFINE CALCYL3		PORTA,3	;PIN2	
#DEFINE CALCYL4		PORTA,4	;PIN3	
#DEFINE	CALCYL5		PORTB,6 ;PIN12
#DEFINE	CALCYL6		PORTB,7 ;PIN13
    
; injection PIC par cylindre 
#DEFINE	PICCYL1		PORTB,0	;PIN6
#DEFINE	PICCYL2		PORTB,1	;PIN7
#DEFINE	PICCYL3		PORTB,2	;PIN8
#DEFINE	PICCYL4		PORTB,3 ;PIN9
#DEFINE PICCYL5		PORTB,4	;PIN10	  
#DEFINE	PICCYL6		PORTB,5	;PIN11
    
; commande de lecture potentiomètre
#DEFINE	CMDRPOT		PORTA,5 ;PIN4

; témoin démarrage à froid
#DEFINE TDFROID		PORTB,4 ;PIN10

;définition des flags généraux
#DEFINE	enPreInj	    flag,0	    ; active/desactive les preinjections
#DEFINE	postcalc	    flag,1	    ; injection après/pendant le calculateur
#DEFINE	enwritepot	    flag,2	    ; active l'enregistrement en eeprom de la valpot
#DEFINE	forceacq	    flag,3	    ; active/desactive l'acquisition potentiometre à chaque fois
#DEFINE noacq		    flag,4	    ; désactive la lecture du potentiomètre
#DEFINE enInjRich	    flag,5	    ; ative/desactive les injections plus riches au demarrage
#DEFINE preInjSeq	    flag,7	    ; activation de la preinjection sequentielle
#DEFINE enInjPic	    flag,6	    ; ative/desactive les injections normales    
#DEFINE enDelaiFroid	    flagPostICal,6  ; activation du delai de mise en mode démarrage à froid - utilisation d'un bit libre de flagPostICal

;définition des flags d'injection calculateur
#DEFINE	postICalCyl1	flagPostICal,0
#DEFINE	postICalCyl2	flagPostICal,1
#DEFINE	postICalCyl3	flagPostICal,2
#DEFINE	postICalCyl4	flagPostICal,3
#DEFINE	postICalCyl5	flagPostICal,4
#DEFINE	postICalCyl6	flagPostICal,5

;définition des flags d'injection PIC réellement active (après injection calculateur)
#DEFINE	IPicCyl1	flagIPic,0
#DEFINE	IPicCyl2	flagIPic,1
#DEFINE	IPicCyl3	flagIPic,2
#DEFINE	IPicCyl4	flagIPic,3
#DEFINE	IPicCyl5	flagIPic,4
#DEFINE	IPicCyl6	flagIPic,5
    
;définitions des bits haut et bas pour les Tmps injections sur 16bits
#DEFINE	TmpsICalCyl1L	TmpsICalCyl1
#DEFINE	TmpsICalCyl1H	(TmpsICalCyl1)+1
#DEFINE	TmpsICalCyl2L	TmpsICalCyl2
#DEFINE	TmpsICalCyl2H	(TmpsICalCyl2)+1
#DEFINE	TmpsICalCyl3L	TmpsICalCyl3
#DEFINE	TmpsICalCyl3H	(TmpsICalCyl3)+1
#DEFINE	TmpsICalCyl4L	TmpsICalCyl4
#DEFINE	TmpsICalCyl4H	(TmpsICalCyl4)+1
#DEFINE	TmpsICalCyl5L	TmpsICalCyl5
#DEFINE	TmpsICalCyl5H	(TmpsICalCyl5)+1
#DEFINE	TmpsICalCyl6L	TmpsICalCyl6
#DEFINE	TmpsICalCyl6H	(TmpsICalCyl6)+1
    
#DEFINE	TmpsIPicCyl1L	TmpsIPicCyl1
#DEFINE	TmpsIPicCyl1H	(TmpsIPicCyl1)+1
#DEFINE	TmpsIPicCyl2L	TmpsIPicCyl2
#DEFINE	TmpsIPicCyl2H	(TmpsIPicCyl2)+1
#DEFINE	TmpsIPicCyl3L	TmpsIPicCyl3
#DEFINE	TmpsIPicCyl3H	(TmpsIPicCyl3)+1
#DEFINE	TmpsIPicCyl4L	TmpsIPicCyl4
#DEFINE	TmpsIPicCyl4H	(TmpsIPicCyl4)+1
#DEFINE	TmpsIPicCyl5L	TmpsIPicCyl5
#DEFINE	TmpsIPicCyl5H	(TmpsIPicCyl5)+1
#DEFINE	TmpsIPicCyl6L	TmpsIPicCyl6
#DEFINE	TmpsIPicCyl6H	(TmpsIPicCyl6)+1
    
; définition des banques mémoire	
#DEFINE	BANK0		H'000'
#DEFINE BANK1		H'080'
#DEFINE	BANK2		H'100'
#DEFINE	BANK3		H'180'

;définition des adresse des parametres EEPROM
#DEFINE	ADDRinjpic		h'1F'
#DEFINE	ADDRinjriche	   	h'27'
#DEFINE	ADDRtmpinjriche		h'2F'
#DEFINE	ADDRdelaiModeFroid	h'37'
#DEFINE	ADDRtmpPreInj		h'3F'
#DEFINE ADDRpreInjSeq		h'47'
#DEFINE	ADDRcarto		h'4F'
#DEFINE	ADDRpostcalc		h'57'
#DEFINE	ADDRacqpot		h'5F'
#DEFINE	ADDRvalpot		h'67'
;</editor-fold> ok

;<editor-fold defaultstate="collapsed" desc="variables">
Bank0_VAR		UDATA_SHR	0x20	; variables sur banque 0 et 3 (96 bytes)
carto			RES		1	; cartographie des PIN cablés
flag			RES		1	; variable contenant les flag (variables binaires)
nbiPic			RES		1	; nombre d'injection PIC en cours
nbTourTimer0		RES		1	; nombre de tour souhaité pour le Timer0 (1 tour=0,0131072s) (76 tours=0,9961472s)
delaiModeFroid		RES		1	; délai d'attente pour l'activation du démarrage à froid en seconde
tmpPreInjEE		RES		1	; durée d'une préinjection lue en EEPROM
tmpPreInj		RES		1	; durée d'une préinjection
injpic			RES		1	; valeur en EEPROM du prescaler du Timer1 pour % injection PIC 
injriche		RES		1	; valeur en EEPROM du prescaler du Timer1 pour % injection PIC enrichie
tmr1InjPic		RES		1	; conf prescaler du Timer1 pour % injection PIC 
tmr1InjRiche		RES		1	; conf prescaler du Timer1 pour % injection PIC enrichie
tmpinjriche		RES		1	; durée d'injections enrichies à Froid
tmpinjricheEE		RES		1	; durée d'injections enrichies à Froid lue en EEPROM
TmpsICalCyl1		RES		2	; temps d'injection calculateur cyl1
TmpsICalCyl2		RES		2	; temps d'injection calculateur cyl2
TmpsICalCyl3		RES		2	; temps d'injection calculateur cyl3
TmpsICalCyl4		RES		2	; temps d'injection calculateur cyl4
TmpsICalCyl5		RES		2	; temps d'injection calculateur cyl5	
TmpsICalCyl6		RES		2	; temps d'injection calculateur cyl6
TmpsIPicCyl1		RES		2	; temps d'injection PIC cyl1
TmpsIPicCyl2		RES		2	; temps d'injection PIC cyl2
TmpsIPicCyl3		RES		2	; temps d'injection PIC cyl3
TmpsIPicCyl4		RES		2	; temps d'injection PIC cyl4
TmpsIPicCyl5		RES		2	; temps d'injection PIC cyl5
TmpsIPicCyl6		RES		2	; temps d'injection PIC cyl6
	

	

SHR_VAR			UDATA_SHR	0x71	; variable en zone partagée sur toutes les banques pour utilisation en interruption sans modification de STATUS
status_temp		RES		1	; sauvegarde du STATUS en cas d'interruption
w_temp			RES		1	; sauvegarde du W en cas d'interruption
flagPostICal		RES		1	; flags des injections calculateur en cours
flagIPic		RES		1	; flags des injections PIC actives en cours (après injection calculateur)
temp			RES		1	; variable temporaire de sauvegarde


;</editor-fold> ok

;<editor-fold defaultstate="collapsed" desc="MACRO">
;<editor-fold defaultstate="collapsed" desc="Gestion REG">
SAVE_REG    macro
    movwf   w_temp            ; save off current W register contents
    swapf    STATUS,w         ; move status register into W register
    movwf   status_temp       ; save off contents of STATUS register
    endm
    
RESTORE_REG macro
    swapf    status_temp,w    ; retrieve copy of STATUS register
    movwf   STATUS            ; restore pre-isr STATUS register contents
    swapf   w_temp,f
    swapf   w_temp,w          ; restore pre-isr W register contents
    endm
;</editor-fold>

		
;<editor-fold defaultstate="collapsed" desc="STOPPICCYL">
;macro pour stopper l'injection PIC pendant l'interruption
STOPPICCYL  macro REG,BIT
    bcf	    REG,BIT	; arrêt de l'injection PIC
    decfsz  nbiPic,f	; décrément du nombre d'injection PIC en cours
    goto    $+2
    call    resetTimer2 ; si plus d'injection PIC en cours, reset du Timer
    endm
;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="ACQ_POT">
; Gestion du potentiomètre
; Acquisition du potentiomètre en mode Acquisition
; écriture de la valeur du potentiomètre en EEPROM en cas de sortie du mode Acquisition
ACQ_POT macro
    btfsc   noacq	; si l'acqusition est interdite
    goto    $+7		; on sort du code de lecture potentiomètre
    btfsc   forceacq    ; on teste si on ne force pas l'acquisition potentiometre
    goto    $+4		; si force on va à la dernière ligne qui fait l'acquisition
    btfss   CMDRPOT	; sinon on test si une acquisition est demandé
    call    writepot    ; si pas demandé on tente d'ecrire (ecriture impossible sans lecture codé dans writepot)
    btfsc   CMDRPOT	; si l'acquisition était demandée
    call    readpot	; on fait l'acqusition
    endm
;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="SUB16">
; récupéré sur Internet
; 16 bit unsigned subtraction with carry out.
; Word format is little endian (LSB at lower address)
; Operation is DST = DST - SRC
;
; (This from the "tips and tricks" seminar handout)
;
; DST is replaced, SRC is preserved, Carry is set correctly
;
;
SUB16 MACRO DST, SRC
    MOVF    (SRC),W         ; Get low byte of subtrahend
    SUBWF   (DST),F         ; Subtract DST(low) - SRC(low)
    MOVF    (SRC)+1,W       ; Now get high byte of subtrahend
    BTFSS   STATUS,C        ; If there was a borrow, rather than
    INCF    (SRC)+1,W       ; decrement high byte of dst we inc src
    SUBWF   (DST)+1,F       ; Subtract the high byte and we're done
    ENDM
;</editor-fold>


;<editor-fold defaultstate="collapsed" desc="ARROND">
; arrondi d'un nombre à 16 bit
; partie unitaire UNIT est la partie bit fort
; partie décimale DEC est la partie bit faible
; operation UNIT = Arrondi(UNIT,DEC) précision à l'unité près	
ARROND	MACRO	DST
    MOVF    (DST),W	; Met dans le W la partie Décimale
    sublw   D'128'	; on soustrait 128 (la moitié de 256)
    btfss   STATUS,C	; test si débordement (inférieur à 128)
    incf    (DST)+1,F	; si supérieur à 128 > incrément de UNIT
    clrf    (DST)	; mise à zéro de DEC ; non utilisé pour optimiser le code car DEC n'est plus utilisé ensuite
    ENDM
;</editor-fold>

	
;<editor-fold defaultstate="collapsed" desc="SAVTCAL">
; Sauvegarde de l'heure de démarrage d'injection par le calculateur en DST
; Timer1H est sauvegardé en (DST)+1
; Timer1L est sauvegardé en (DST)	
SAVTCAL MACRO DST
    bcf	    T1CON,TMR1ON    ; arrêt du timer1 pour le relevé des valeurs
    movf    TMR1H,w	    ; récupération du Timer1H
    movwf   (DST)+1	    ; sauvegarde heure de démarrage H cylindre
    movf    TMR1L,w	    ; récupération du Timer1L 
    bsf	    T1CON,TMR1ON    ; démarrage du Timer1 au plus tôt possible
    movwf   (DST)	    ; sauvegarde heure de démarrage L cylindre
    ENDM
;</editor-fold>


;<editor-fold defaultstate="collapsed" desc="GETTPIC">
; Calcul de la base de temps d'injection par le PIC, sauvegardé en DST
; à partir de l'heure d'arrêt d'injection par le calculateur, en REF
; heure injection PIC = ARROND(heure arrêt CALC - heure de démarrage CALC)	
GETTPIC MACRO	DST, REF
    bcf	    T1CON,TMR1ON    ; arrêt du timer1 pour relevé des valeurs
    movf    TMR1H,w	    ; récupération du Timer1H
    movwf   (DST)+1	    ; sauvegarde heure d'arrêt H cylindre		
    movf    TMR1L,w	    ; récupération du Timer1L 
    bsf	    T1CON,TMR1ON    ; démarrage du Timer1au plus tôt possible
    movwf   (DST)	    ; sauvegarde heure d'arrêt L cylindre
    SUB16   (DST), (REF)    ; soustraction des temps relevés pour calculer la durée d'injection
    incf    (DST)+1,f	    ; on incrémente le temps mesuré (car temps nul=256)		
    ARROND  (DST)	    ; arrondi du résultat
    ENDM
;</editor-fold>

;</editor-fold> ok
    
;**********************************************************************
RESET_VECTOR    CODE    0x0000    ; processor reset vector
        goto    start             ; go to beginning of program

INT_VECTOR      CODE    0x0004    ; interrupt vector location

INTERRUPT

;<editor-fold defaultstate="collapsed" desc="interruption">
; ##commentaire gardé pour l'historique du BUG 1 mais n'est plus d'actualité
; pour être optimisé et plus précis durant l'injection PIC
; l'interruption est faite de manière à ne pas être 
; obligé à chaque débordement du Timer2 de sauvegarder WREG et STATUS en cas d'interruption Timer2
; pour celà l'interruption périphérique est désactivée dans le code en cas de
; changement de banque mémoire autre que banque 0 dans le code interruptible
; et on utilise seulement des registres ou variables accessibles sur la banque 0 
; ##      
;<editor-fold defaultstate="collapsed" desc="détection type d'interruption">
    btfss	    INTCON,TMR0IE	; test si autorisation du Timer0
    goto	    intrTimer2		; sinon c'est une interruption du Timer2 à coup sûr
    btfsc	    INTCON,TMR0IF       ; si oui test si interrutpion du Timer0
    goto	    intrTimer0		; saute à la gestion du Timer0
					; sinon c'est Timer2
;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="Interruption Timer2 : injection PIC">
intrTimer2
    SAVE_REG			; contournement bug 1 voir plus bas
    BANKSEL BANK0		; il faut être certain d'être en BANK0 en cas d'interruption pendant un BANK1 sur readpot / writepot
StopCyl1
    btfsc   IPicCyl1		; on test si on est dans l'injection PIC cyl1 après injection calculateur (IPic stoppable)
    decfsz  TmpsIPicCyl1H,f	; si oui on décremente le temps d'injection calculateur cyl1
    goto    StopCyl2		; si on est pas arrivé à zéro ou si pas d'injection PIC cyl1, on saute au cylindre suivant   
    bcf	    IPicCyl1		; effacement flag de l'injection PIC
    STOPPICCYL PICCYL1		; arrêt de l'injection PIC
StopCyl2
    btfsc   IPicCyl2
    decfsz  TmpsIPicCyl2H,f
    goto    StopCyl3
    bcf	    IPicCyl2
    STOPPICCYL PICCYL2
StopCyl3
    btfsc   IPicCyl3
    decfsz  TmpsIPicCyl3H,f
    goto    StopCyl4
    bcf	    IPicCyl3
    STOPPICCYL PICCYL3
StopCyl4
    btfsc   IPicCyl4
    decfsz  TmpsIPicCyl4H,f
    goto    StopCyl5
    bcf	    IPicCyl4
    STOPPICCYL PICCYL4
StopCyl5
    btfsc   IPicCyl5
    decfsz  TmpsIPicCyl5H,f
    goto    StopCyl6
    bcf	    IPicCyl5
    STOPPICCYL PICCYL5
StopCyl6
    btfsc   IPicCyl6
    decfsz  TmpsIPicCyl6H,f
    goto    finIntrTimer2
    bcf	    IPicCyl6
    STOPPICCYL PICCYL6
finIntrTimer2
    bcf	    PIR1,TMR2IF		; effacement du flag d'interruption du Timer2
    ; BUG 1 : inexpliqué "bloqué en interruption sans injection PIC si POT faible"
    movf    flagIPic,f		; test si injection PIC en cours
    btfsc   STATUS,Z		; si aucune
    bcf	    T2CON,TMR2ON	; arrêt du Timer2
    RESTORE_REG			; à cause de celà on est obligé de sauver/restaurer W et STATUS
    retfie			; fin d'interruption
;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="Interruption Timer0 : Durées démarrage à froid">
intrTimer0
    SAVE_REG
    BANKSEL BANK0		; il faut être certain d'être en BANK0
;<editor-fold defaultstate="collapsed" desc="Delai Demarrage Froid">
intrDelaiFroid
    btfss   enDelaiFroid	; test si Timer0 pour le délai d'activation du mode démarrage à froid
    goto    finIntrDelaiFroid	; sinon passage au suivant
    decfsz  nbTourTimer0,f	; décompte des tours de Timer0
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption
    movlw   Timer1s		; Timer0 sur 1s
    movwf   nbTourTimer0	;
    decfsz  delaiModeFroid,f    ; décompte des secondes
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption  
    ; fin du délai
    bcf	    enDelaiFroid	; desactivation du delai mode froid
    call    stopTimer0		; arrêt du Timer0
    goto    finIntrTimer0
finIntrDelaiFroid
;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="Durée de la Préinjection">
intrDureePreInj   
    btfss   enPreInj		; test si Timer0 pour la durée de preinjection
    goto    finIntrDureePreInj	; sinon passage au suivant
    decfsz  nbTourTimer0,f	; décompte des tours de Timer0
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption
    movlw   Timer0.1s		; Timer0 sur 0,1s
    movwf   nbTourTimer0	;
    decfsz  tmpPreInj,f		; décompte des 0,1s
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption  
    ; fin de la durée
    bcf	    enPreInj		; desactivation du delai mode froid
    call    stopTimer0		; arrêt du Timer0
    goto    finIntrTimer0
finIntrDureePreInj
;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="Durée de l'injection enrichie">
intrDureeInjRich   
    btfss   enInjRich		; test si Timer0 pour la durée de preinjection
    goto    finDureeInjRich	; sinon fin du Timer0 et passage en injection normale
    decfsz  nbTourTimer0,f	; décompte des tours de Timer0
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption
    movlw   Timer1s		; Timer0 sur 1s
    movwf   nbTourTimer0	;
    decfsz  tmpinjriche,f	; décompte des 1s
    goto    finIntrTimer0	; si pas arrivé à zéro, fin d'interruption  
    ; fin de la durée, passage au préscaler supérieur pour une durée inférieur d'injection
    movfw   tmpinjricheEE	; remise du compteur à la valeur lue en EEPROM
    movwf   tmpinjriche
    ; incrément de la configuration du prescaler Timer1
    movlw   b'10000'		; incrément de tmr1InjRiche pour le tester contre tmr1InjPic
    addwf   tmr1InjRiche,f	; (la valeur est stockée à partir du 5ieme bit)
    btfsc   tmr1InjRiche,6	; test de débordement tmr1InjRiche sur 7ieme bit
    goto    finDureeInjRich	; si débordement, fin injections riches
    ; arrivé ici nous pouvons appliquer le prescaler tmr1InjRiche pour la suite
    movfw   tmr1InjRiche	; ecriture du nouveau prescaler des injections PIC enrichies
    movwf   T1CON		; sur le paramétrage du Timer1
    ; test si tmr1InjRiche est supérieur à tmr1InjPic il faut cependant arreter les injections riches
    btfss   enInjPic		; test si les injections normales sont actives
    goto    finIntrTimer0	; sinon inutile de tester si tmr1InjRiche est supérieur à tmr1InjPic > fin Interruption pour continuer
    movf    tmr1InjPic,w	; mise en W de tmr1InjPic
    subwf   tmr1InjRiche,w	; tmr1InjRiche - tmr1InjPic
    btfsc   STATUS,Z		; si résultat nul tmr1InjPic=tmr1InjRich
    goto    finDureeInjRich	; fin des injections riches et inutile de remettre le prescaler à tmr1InjPic car il y est déjà par tmr1InjRich égal
    btfss   STATUS,C		; si résultat positif (C=1) tmr1InjRiche est supérieur, fin des injections riches
    goto    finIntrTimer0	; sinon fin Interruption pour continuer   
   
finDureeInjRich
    bcf	    enInjRich		; fin des injections riches
    btfss   enInjPic		; test si les injection normales sont activées
    goto    arret		; sinon on arrete tout car il n'y a plus rien à traiter
    movfw   tmr1InjPic  	; ecriture du prescaler des injections PIC normales
    movwf   T1CON		; sur le paramétrage du Timer1
    call    stopTimer0		; arrêt du Timer0
    call    stopLED		; arrêt de la LED


;</editor-fold> vérifier le bon déroulement des injections riches avec et sans injpic
finIntrTimer0
    bcf	    INTCON,TMR0IF	; effacement du flag d'interruption du Timer0
    RESTORE_REG
    retfie
;</editor-fold>
;</editor-fold> ok

MAIN_PROG       CODE

start	
   ;<editor-fold defaultstate="collapsed" desc="clear mem">
; au démarrage l'état de la mémoire est incertain
; il faut s'assurer que les variables soient à zéro
    ;BANK0
    BANKSEL	BANK0
    clrf	flag
    clrf	carto			
    clrf	nbiPic			
    clrf	nbTourTimer0		
    clrf	delaiModeFroid		
    clrf	tmpPreInjEE		
    clrf	tmpPreInj		
    clrf	injpic			
    clrf	injriche		
    clrf	tmr1InjPic		
    clrf	tmr1InjRiche		
    clrf	tmpinjriche		
    clrf	tmpinjricheEE		
    clrf	TmpsICalCyl1L
    clrf	TmpsICalCyl1H
    clrf	TmpsICalCyl2L
    clrf	TmpsICalCyl2H
    clrf	TmpsICalCyl3L
    clrf	TmpsICalCyl3H
    clrf	TmpsICalCyl4L
    clrf	TmpsICalCyl4H
    clrf	TmpsICalCyl5L
    clrf	TmpsICalCyl5H
    clrf	TmpsICalCyl6L
    clrf	TmpsICalCyl6H
    clrf	TmpsIPicCyl1L
    clrf	TmpsIPicCyl1H
    clrf	TmpsIPicCyl2L
    clrf	TmpsIPicCyl2H
    clrf	TmpsIPicCyl3L
    clrf	TmpsIPicCyl3H
    clrf	TmpsIPicCyl4L
    clrf	TmpsIPicCyl4H
    clrf	TmpsIPicCyl5L
    clrf	TmpsIPicCyl5H
    clrf	TmpsIPicCyl6L
    clrf	TmpsIPicCyl6H
    ;shared
    clrf	status_temp		
    clrf	w_temp			
    clrf	flagPostICal		
    clrf	flagIPic		
    clrf	temp
    ;</editor-fold> ok
    
    
;<editor-fold defaultstate="collapsed" desc="security">
    BANKSEL	BANK0
    movlw	h'70'
    call 	readeeprom
    call	crypt
    xorlw	h'64'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'71'
    call	readeeprom
    call	crypt
    xorlw	h'C4'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'72'
    call	readeeprom
    call	crypt
    xorlw	h'54'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'73'
    call	readeeprom
    call	crypt
    xorlw	h'85'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'74'
    call	readeeprom
    call	crypt
    xorlw	h'F4'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'7B'
    call	readeeprom
    call	crypt
    xorlw	h'74'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'7C'
    call	readeeprom
    call	crypt
    xorlw	h'25'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'7D'
    call	readeeprom
    call	crypt
    xorlw	h'54'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'7E'
    call	readeeprom
    call	crypt
    xorlw	h'54'
    btfss	STATUS,Z	
    goto	arret

    movlw	h'7F'
    call	readeeprom
    call	crypt
    xorlw	h'E4'
    btfss	STATUS,Z	
    goto	arret
    
    goto	debut

crypt
    movwf	temp
    swapf	temp,0
    return
    ;</editor-fold> ok
    
debut



		
;<editor-fold defaultstate="collapsed" desc="lecture EEPROM">
;<editor-fold defaultstate="collapsed" desc="injpic">
  ;prédiviseur du Timer1 pour régler le % injection PIC
    
    movlw	ADDRinjpic	; parametrage de l'adresse EEPROM à lire
    call	readeeprom	; appel de la fonction lire EEPROM
    movwf	injpic		; enregistrement du résultat
    btfsc	injpic,2	; test si bit2=1 (%IPIC=04)
    goto	finLectInjPic	; injpic desactivé > fin de traitement injpic
    btfss	injpic,1	; paramétrage du prescaler
    bcf		tmr1InjPic,T1CKPS1	; translation de la valeur EEPROM sur tmr1InPic bit par bit
    btfsc	injpic,1	; 
    bsf		tmr1InjPic,T1CKPS1	; 
    btfss	injpic,0	; 
    bcf		tmr1InjPic,T1CKPS0	; 
    btfsc	injpic,0	;
    bsf		tmr1InjPic,T1CKPS0	;
    bsf	   	tmr1InjPic,TMR1ON	; démarrage du Timer1
    movf	tmr1InjPic,w		; récupération de la conf Timer1 normale
    movwf	T1CON		; application de la conf tmr1InjPic sur Timer1
    bsf		enInjPic	; activation des injections normales
finLectInjPic
    ;</editor-fold>
	
;<editor-fold defaultstate="collapsed" desc="postcal">
    ; flag de début d'injection PIC après injection calculateur
    movlw	ADDRpostcalc
    call	readeeprom
    movwf	temp
    btfsc	temp,0
    bsf		postcalc
    btfss	temp,0
    bcf		postcalc
    ;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="preinjseq">
    ; flag de début d'injection PIC après injection calculateur
    movlw	ADDRpreInjSeq
    call	readeeprom
    movwf	temp
    btfsc	temp,0
    bsf		preInjSeq
    btfss	temp,0
    bcf		preInjSeq
    ;</editor-fold>

;<editor-fold defaultstate="collapsed" desc="acqpot">
    ; flag d'acquisition potentiomètre
    movlw	ADDRacqpot
    call	readeeprom
    movwf	temp
    ;forceacq
    btfss	temp,0
    btfss	temp,1
    goto	$+3
    bsf		forceacq
    bcf		noacq
    ;noacq
    btfss	temp,0
    btfsc	temp,1
    goto	$+3
    bcf		forceacq
    bsf		noacq	
    ;cmdacq
    btfsc	temp,0
    btfsc	temp,1
    goto	$+3
    bcf		forceacq
    bcf		noacq
    ;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="carto">
    ;chargement de la cartographie
    movlw	ADDRcarto
    call 	readeeprom
    movwf	carto
    ;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="dfroid">
    ; délai d'activation démarrage à froid
    movlw	ADDRdelaiModeFroid
    call	readeeprom
    movwf	delaiModeFroid
    movf	delaiModeFroid,f    ; test si le délai est à zéro
    btfss	STATUS,Z
    bsf		enDelaiFroid	    ; sinon activation du délai d'activation du mode démarrage à froid
    btfsc	STATUS,Z
    bcf		enDelaiFroid	    ; sioui désactivation du délai d'activation du mode démarrage à froid
    ;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="dpreinj">
    ; durée de préinjection
    movlw	ADDRtmpPreInj	
    call	readeeprom	
    movwf	tmpPreInjEE
    movf	tmpPreInjEE,f	    ; test si le durée est à zéro
    btfss	STATUS,Z
    bsf		enPreInj	    ; sinon activation des preinjections
    btfsc	STATUS,Z
    bcf		enPreInj	    ; sioui désactivation des preinjections
    ;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="injriche">
    ;prédiviseur du Timer1 pour régler le % injection PIC à Froid
    movlw	ADDRinjriche
    call 	readeeprom
    movwf	injriche		; enregistrement du résultat
    btfsc	injriche,2		; test si bit2=1 (%IRICH=04)
    goto	finLectInjRiche		; injriche desactivé > fin de traitement injriche
    ; tests pour valider les injections enrichies par rapport à injpic
    movfw	injpic			;
    subwf	injriche,w		; soustraction injriche - injpic
    btfsc	STATUS,C		; résultat négatif ? > on continue  
    goto	finLectInjRiche		; sinon injriche inutile/incohérent > fin de traitement injriche
    btfss	injriche,1		; paramétrage du prescaler tmr1InjRiche
    bcf		tmr1InjRiche,T1CKPS1 
    btfsc	injriche,1 
    bsf		tmr1InjRiche,T1CKPS1
    btfss	injriche,0
    bcf		tmr1InjRiche,T1CKPS0
    btfsc	injriche,0
    bsf		tmr1InjRiche,T1CKPS0
    bsf	   	tmr1InjRiche,TMR1ON
    bsf		enInjRich	; Activation des injections enrichies
finLectInjRiche
    ;</editor-fold> OK

;<editor-fold defaultstate="collapsed" desc="dirich">
    ; durée du mode injections enrichies à Froid
    movlw	ADDRtmpinjriche
    call 	readeeprom
    movwf	tmpinjricheEE
    movwf	tmpinjriche
    btfsc	STATUS,Z	; test si tmpinjriche = 00
    bcf		enInjRich	; desactivation des injections enrichies
    ;</editor-fold>
    
;<editor-fold defaultstate="collapsed" desc="valpot">
    ; valeur du potentiomètre utilisé pour le débordement du Timer2 pour la durée d'injection PIC
    movlw	ADDRvalpot
    call	readeeprom
    BANKSEL	BANK1
    movwf	PR2		; sauvegarde de valpot dans PR2 pour le débordement du Timer2 utilisé pour durée d'injection PIC
    movf	PR2,f		; Test de la valeur valpot (directement PR2)
    BANKSEL	BANK0		
    btfss	STATUS,Z	; Si valpot > 00
    goto	$+3		; on avance à la fin ... sinon :
    bcf		enInjPic	; desactivation des injections normales
    bcf		enInjRich	; desactivation des injections enrichies
    
    ;</editor-fold>

    ;</editor-fold> ok

;<editor-fold defaultstate="collapsed" desc="configuration">
    ;configuration du PIC
    ;configuration des ports		
    ;port A   
    BANKSEL	TRISA		
    movlw	b'11111111'	; configuration direction PORT A 1=entrée 0=sortie
    movwf	TRISA
    BANKSEL	BANK0
    clrf	PORTA		; initialise PORT A à zero

    
    ;port B   
    BANKSEL	TRISB		;configuration direction PORT B
    movlw	b'11000000'
    movwf	TRISB
    BANKSEL	BANK0
    clrf	PORTB		; initialise PORT B à zero
    
    ;configuration du Timer0 pour les délais divers en injections à froid
    movlw	b'10000111'	; SysClock,Prescaler to Timer0,prescaler=256 (0,0131072s avec quartz 20Mhz)
    BANKSEL	BANK1
    movwf	OPTION_REG
    BANKSEL	BANK0
		
    ;configuration du Timer2 qui sert à arreter les injections PIC
    clrf	T2CON		;pas de pre/post diviseur et Timer arrêté
    clrf	TMR2		;Timer2 à zéro
		
    ;gestion des interrupts
    movlw	B'11000000'	;GIE,PEIE,TMR0IE,INTE,RBIE,TMR0IF,INTF,RBIF
    movwf 	INTCON		;autorise interruptions générales GIE et périphérique PEIE
    BANKSEL	BANK1
    movlw	B'00000010'	;-,ADIE,-,-,SSPIE,CCP1IE,TMR2IE,TMR1IE
    movwf	PIE1		;autorise interruptions TMR2IE pour le Timer2
    clrf	PIE2		;pas d'autres interruption (EEIE)
    BANKSEL	BANK0
     		
    ;configuration du port analogique RA0 
    Banksel	BANK1
    movlw	b'00001110' ;port RA0 analogique, les autres numériques, résultat dans ADRESH
    movwf	ADCON1
    BANKSEL	BANK0
    movlw	b'10000001' ;clock Fosc/32, port RA0 selectionné, convertisseur A/D démarré
    movwf	ADCON0
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="initialisation var">
    
    ; test de l'état acquisition commandée
    ; pour que la commande soit activée elle doit être sur ON au démarrage (CMDRPOT=1)
    ; et aucune interdiction ou obligation programmée en EEPROM
    btfss	noacq	    ;test interdiction en EEPROM
    btfsc	forceacq    ;test obligation en EEPROM
    goto	$+9	    ;si aucune option activée on saute après le code de test de la commande  
    movlw	nbTestCmdReadPot    ; on se prépare à tester 10 fois la position de l'interrupteur
    movwf	temp	    ; pour être certain qu'il est présent (attention aux parasite si pas d'interrupteur installé)
    btfsc	CMDRPOT	    ; si interrupteur de commande d'acquisition sur OFF
    goto	$+3	    ; si int sur ON on saute au décompte
    bsf		noacq	    ; interdiction définitive d'acquisition
    goto	$+3	    ; on saute après le code
    decfsz	temp,f	    ; décompte du nombre de test
    goto	$-5	    ; si pas terminé on remonte au test
    
    ; gestion du cas potentiomètre forcé
    ; il est utile de sauvegarder le potentiomètre en EEPROM au démarrage pour une eventuelle lecture et passage manuel en full EEPROM
    btfss	forceacq    ; au final test obligation Potentionmetre
    goto	$+3
    call	readpot	    ; si oui on procède à l'acquisition du potentiomètre
    call	writepot    ; et on l'enregistre en EEPROM
    
    ; détection de la cartographie si automatique
    ; on detecte quel PIN du pic sont reliés (automatique carte 4cyl 6cyl 1ère génération)
    movf    carto,f		; on teste si l'on doit autoconfigurer la cartographie
    btfss   STATUS,Z		; si cartographie nulle on lance l'autoconfiguration
    goto    finAutocarto	; sinon on saute l'autoconfiguration
    btfsc   CALCYL1		; on teste si cyl1 est à l'état bas
    bsf	    carto,0		; sinon l'injecteur sur cyl1 est sous tension, il est cablé
    btfsc   CALCYL2
    bsf	    carto,1
    btfsc   CALCYL3
    bsf	    carto,2
    btfsc   CALCYL4
    bsf	    carto,3
    btfsc   CALCYL5
    bsf	    carto,4
    btfsc   CALCYL6
    bsf	    carto,5
finAutocarto    
    bcf		enwritepot	; autorisation ecriture EEPROM interdite
    ;</editor-fold> ok

;<editor-fold defaultstate="collapsed" desc="prédémarrage">
 ;<editor-fold defaultstate="collapsed" desc="délaiModeFroid">
   ; délai de démarrage pour activer le démarrage à froid
    btfss	enDelaiFroid	; test si délai de démarrage à froid demandé
    goto	demarChaud	; sinon on démar directement en mode Chaud
    
    call	startLED	; allumage de la LED témoin
    ; configuration du Timer0
    movlw	Timer1s		; Mode Timer0 à 1s par tour
    movwf	nbTourTimer0	;
    call	startTimer0	; démarrage du Timer0
    
scanDelaiFroid			; début de scan, en cas d'injection calculateur, arrêt du Mode Froid 
    btfss	carto,0		; on teste si cyl1 est cablé
    goto	$+3		; sinon on saute au cyl suivant
    btfss	CALCYL1		; on teste si cyl1 est à l'état haut
    goto	demarChaud	; sinon le calculateur injecte sur cyl1, on a démarré avant l'activation du démarrage à froid
    btfss	carto,1
    goto	$+3
    btfss	CALCYL2
    goto	demarChaud
    btfss	carto,2
    goto	$+3
    btfss	CALCYL3
    goto	demarChaud
    ;Bug 2 : le port CALCYL4 est de type Schmitt Trigger input
    ; il ne peut pas servir pour détecter le démarrage
    ; la moindre variation au bout d'un moment fini par faire 1
    ;btfss	carto,3
    ;goto	$+3
    ;btfss	CALCYL4
    ;goto	demarChaud
    btfss	carto,4
    goto	$+3
    btfss	CALCYL5
    goto	demarChaud
    btfss	carto,5
    goto	$+3
    btfss	CALCYL6
    goto	demarChaud
    btfsc	enDelaiFroid    ; test si le delai mode Froid est terminé
    goto	scanDelaiFroid	; si pas terminé on scan encore
    call	stopLED		; arrêt de la LED
    goto	demarFroid	; si terminé > procédure de démarrage à Froid    
demarChaud
    call	stopTimer0	; arrêt du Timer0 en en cours pour le delai d'activation de démarrage Froid
    call	stopLED		; arrêt de la LED
    bcf		enInjRich	; desactivation injriche
    bcf		enDelaiFroid    ; desactivation délai froid
    goto	demar		; demarrage
    ;</editor-fold> ok

demarFroid
;<editor-fold defaultstate="collapsed" desc="preInjections">
    ;15 débordement de Timer0 prescaler à 128 = 0,1s
    btfss	enPreInj	; test si on fait des preinjections
    goto	demarIRich	; sinon on démar sur les injections enrichies
    ; configuration du Timer0 à 0,1s par tour
    movlw	Timer0.1s	;
    movwf	nbTourTimer0	;
    BANKSEL	BANK1		;
    bcf		OPTION_REG,PS0	; prescaler changé de 256 à 128
    BANKSEL	BANK0		;
;</editor-fold> ok
    
   

    
preInjectionSim
;<editor-fold defaultstate="collapsed" desc="preInjectionSim">
    btfsc preInjSeq    		; on teste si la preinjection sequentielle est demandée
    goto preInjectionSeq	; si oui on passe à la préinjection Sequentielle
				; si non on reste sur la préinjection Simultanée
    ;démarrage des préinjections simultannées
    movfw	tmpPreInjEE	; lecture de tmpPreInjEE
    movwf	tmpPreInj	; inititalisation tmpPreInj
    call	startTimer0	; démarrage du Timer0
    ; démarrage des préinjections sur les cylindres cablés
    btfsc	carto,0		; si le cyl1 est cablé 
    bsf		PICCYL1		; on preinjecte le cyl1
    btfsc	carto,1
    bsf		PICCYL2
    btfsc	carto,2
    bsf		PICCYL3
    btfsc	carto,3
    bsf		PICCYL4
    btfsc	carto,4
    bsf		PICCYL5
    btfsc	carto,5
    bsf		PICCYL6
    btfsc	enPreInj	; on test la fin de la durée de preinjection
    goto	$-1		; sinon on revient en arrière, la fin sera déclaré en interruption Timer0
    ; arrêt des préinjections sur les cylindres cablés
    btfsc	carto,0		; si le cyl1 est cablé
    bcf		PICCYL1		; on arret le cyl1
    btfsc	carto,1
    bcf		PICCYL2
    btfsc	carto,2
    bcf		PICCYL3
    btfsc	carto,3
    bcf		PICCYL4
    btfsc	carto,4
    bcf		PICCYL5
    btfsc	carto,5
    bcf		PICCYL6
    goto	finPreInj	; on passe à la fin de la preinjection- alluamge de la diode
;</editor-fold> ok

preInjectionSeq
;<editor-fold defaultstate="collapsed" desc="preInjectionSeq">    
    ; démarrage des préinjections séquenctielles sur les cylindres cablés "cylindre par cylindre" ; Bug 4  
    ; cyl 1
    btfss	carto,0		; si le cyl1 est cablé
    goto	$+9		; sinon on passe au prochain
    bsf		enPreInj	; activation de la preinjection
    movfw	tmpPreInjEE	; lecture de tmpPreInjEE
    movwf	tmpPreInj	; inititalisation tmpPreInj
    call	startTimer0	; démarrage du Timer0
    bsf		PICCYL1		; on preinjecte le cyl1
    btfsc	enPreInj	; on test la fin de la durée de preinjection
    goto	$-1		; sinon on revient en arrière, la fin sera déclaré en interruption Timer0
    bcf		PICCYL1		; on arrete le cyl1
    ; cyl 2
    btfss	carto,1		
    goto	$+9
    bsf		enPreInj
    movfw	tmpPreInjEE
    movwf	tmpPreInj
    call	startTimer0	
    bsf		PICCYL2		
    btfsc	enPreInj	
    goto	$-1		
    bcf		PICCYL2		 
    ; cyl 3
    btfss	carto,2	
    goto	$+9	
    bsf		enPreInj
    movfw	tmpPreInjEE
    movwf	tmpPreInj
    call	startTimer0	
    bsf		PICCYL3	
    btfsc	enPreInj	
    goto	$-1		
    bcf		PICCYL3
    ; cyl 4
    btfss	carto,3	
    goto	$+9
    bsf		enPreInj
    movfw	tmpPreInjEE
    movwf	tmpPreInj
    call	startTimer0	
    bsf		PICCYL4
    btfsc	enPreInj	
    goto	$-1		
    bcf		PICCYL4
    ; cyl 5
    btfss	carto,4
    goto	$+9
    bsf		enPreInj
    movfw	tmpPreInjEE
    movwf	tmpPreInj
    call	startTimer0	
    bsf		PICCYL5
    btfsc	enPreInj	
    goto	$-1		
    bcf		PICCYL5
    ; cyl 6
    btfss	carto,5
    goto	$+9
    bsf		enPreInj
    movfw	tmpPreInjEE
    movwf	tmpPreInj
    call	startTimer0	
    bsf		PICCYL6
    btfsc	enPreInj	
    goto	$-1		
    bcf		PICCYL6
;</editor-fold> ok
    
finPreInj    
    ; allumage de la diode pendant 0,1s pour prévenir de la fin de préinjection
    ; on réutilise le Timer0 en mode preinjection pour 0,1s de délai
    bsf		enPreInj	; mode preinjection
    movlw	Timer0.1s	; 0,1s
    movwf	nbTourTimer0	;
    movlw	tmpLEDReady	; 2x0,1s
    movwf	tmpPreInj	;
    call	startLED
    call	startTimer0
    btfsc	enPreInj	; fin du timer réutilisé de durée de preinjection
    goto	$-1		; sinon on revient en arrière, la fin sera déclaré en interruption Timer0
    call	stopLED
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="Injections Enrichies">
demarIRich
    ; durée des injections enrichie
    btfss	enInjRich	; test si injections enrichies
    goto	demar		; sinon on démar directement
    ; configuration du Timer0
    movlw	Timer1s		; Mode Timer0 à 1s par tour
    movwf	nbTourTimer0	;
    BANKSEL	BANK1		;
    bsf		OPTION_REG,PS0	; prescaler changé de 128 à 256
    BANKSEL	BANK0		;
    movfw	tmr1InjRiche	; ecriture du prescaler des injections PIC enrichies
    movwf	T1CON		; sur le paramétrage du Timer1
    ;démarrage du Timer0 après détection de la demande de démarrage
scanDemar			; début de scan, en cas d'injection calculateur, démarrage du timer des injections enrichies 
    btfss	carto,0		; on teste si cyl1 est cablé
    goto	$+3		; sinon on saute au cyl suivant
    btfss	CALCYL1		; on teste si cyl1 est à l'état haut
    goto	demarIrichTimer	; sinon le calculateur injecte sur cyl1, on démarre le timer
    btfss	carto,1
    goto	$+3
    btfss	CALCYL2
    goto	demarIrichTimer
    btfss	carto,2
    goto	$+3
    btfss	CALCYL3
    goto	demarIrichTimer
    ;Bug 2 : le port CALCYL4 est de type Schmitt Trigger input
    ; il ne peut pas servir pour détecter le démarrage
    ; la moindre variation au bout d'un moment fini par faire 1
    ;btfss	carto,3
    ;goto	$+3
    ;btfss	CALCYL4
    ;goto	demarIrichTimer
    btfss	carto,4
    goto	$+3
    btfss	CALCYL5
    goto	demarIrichTimer
    btfss	carto,5
    goto	$+3
    btfss	CALCYL6
    goto	demarIrichTimer
    goto	scanDemar	; si pas démarré on scan encore
demarIrichTimer  
    call	startLED	; allumage de la LED témoin
    call	startTimer0	; démarrage du Timer0  
    
    ;</editor-fold> ok

demar
    
;<editor-fold defaultstate="collapsed" desc="scan des cylindres">    
scan
    btfsc	enInjPic	; test si injection normales activée
    goto	scanCyl1	; sioui on continue le scan
    btfsc	enInjRich	; sinon on test si injections riches activée
    goto	scanCyl1        ; sioui on continue le scan
    goto	arret		; sinon on arrete tout car les deux types d'injection sont désactivés	    
scanCyl1
    btfss	CALCYL1		; on teste si cyl1 est à l'état haut (pas d'injection calculateur)		
    goto	ICalCyl1Start	; sinon le calculateur injecte sur cyl1, on traite le démarrage de cyl1
    btfsc	postICalCyl1	; on teste si calculateur injectait cyl1 au tour précédent
    call	ICalCyl1Stop	; sinon cyl1 vient de s'arrêter, on traite l'arret de cyl1		
scanCyl2
    btfss	CALCYL2		; on teste si cyl2 est à l'état haut (pas d'injection calculateur)
    goto	ICalCyl2Start	; sinon le calculateur injecte sur cyl2, on traite le démarrage de cyl2
    btfsc	postICalCyl2	; on teste si calculateur injectait cyl2 au tour précédent
    call	ICalCyl2Stop	; sinon cyl2 vient de s'arrêter, on traite l'arret de cyl2
scanCyl3
    btfss	CALCYL3	
    goto	ICalCyl3Start	
    btfsc	postICalCyl3	
    call	ICalCyl3Stop
scanCyl4
    btfss	CALCYL4	
    goto	ICalCyl4Start	
    btfsc	postICalCyl4	
    call	ICalCyl4Stop
scanCyl5
    btfss	CALCYL5	
    goto	ICalCyl5Start	
    btfsc	postICalCyl5	
    call	ICalCyl5Stop
scanCyl6
    btfss	CALCYL6	
    goto	ICalCyl6Start	
    btfsc	postICalCyl6	
    call	ICalCyl6Stop
    
    goto scan
    ;</editor-fold> ok

    
;<editor-fold defaultstate="collapsed" desc="routines de gestion des cylindres">
;injections des temps injection calculateur et injection PIC
ICalCyl1Start
    btfss	carto,0			; on vérifie si cyl1 est cablé
    goto	scanCyl2		; sinon on continue le scan cylindre
    btfsc	postICalCyl1		; on teste si calculateur injectait cyl1 au tour précédent
    goto	scanCyl2		; si oui on fait rien et on continue le scan cylindre 
    SAVTCAL	TmpsICalCyl1		; sinon l'injection calculateur cyl1 vient de démarrer : sauvegarde du timer1
    bsf		postICalCyl1		; allumage du flag d'injection calculateur cyl1
    btfss	postcalc		; on test si on doit injecter après le calculateur
    bsf		PICCYL1			; sinon on commence l'injection sur cyl1 pendant calculateur
    ACQ_POT				; macro acquisition potentiomètre
    goto	scanCyl2		; on continue le scan sur le cylindre suivant
		
ICalCyl1Stop				
    bsf		PICCYL1			; on commence l'injection sur cyl1 après calculateur (inactif si injection sur cyl1 pendant calculateur)
    GETTPIC	TmpsIPicCyl1, TmpsICalCyl1 ; calcul de la base de temps d'injection par le PIC
    bcf		postICalCyl1		; on efface le flag d'injection Calculateur sur cyl1 (ce qui autorise une nouvelle mesure)
    incf	nbiPic,f		; on incrémente le nombre d'injection en cours
    bsf		IPicCyl1		; activation du flag injection PIC Cyl1 (ce qui autorise son arrêt)
    bsf		T2CON,TMR2ON		; démarrage du Timer2
    return				; on continue le scan cylindre

ICalCyl2Start
    btfss	carto,1			
    goto	scanCyl3
    btfsc	postICalCyl2	
    goto	scanCyl3	
    SAVTCAL	TmpsICalCyl2		
    bsf		postICalCyl2		
    btfss	postcalc		
    bsf		PICCYL2
    ACQ_POT				
    goto	scanCyl3		
		
ICalCyl2Stop				
    bsf		PICCYL2			
    GETTPIC	TmpsIPicCyl2, TmpsICalCyl2
    bcf		postICalCyl2		
    incf	nbiPic,f			
    bsf		IPicCyl2
    bsf		T2CON,TMR2ON
    return

ICalCyl3Start
    btfss	carto,2			
    goto	scanCyl4		
    btfsc	postICalCyl3	
    goto	scanCyl4				
    SAVTCAL	TmpsICalCyl3	
    bsf		postICalCyl3		
    btfss	postcalc		
    bsf		PICCYL3
    ACQ_POT
    goto	scanCyl4		
		
ICalCyl3Stop				
    bsf		PICCYL3			
    GETTPIC	TmpsIPicCyl3, TmpsICalCyl3
    bcf		postICalCyl3		
    incf	nbiPic,f			
    bsf		IPicCyl3
    bsf		T2CON,TMR2ON
    return

ICalCyl4Start
    btfss	carto,3			
    goto	scanCyl5		
    btfsc	postICalCyl4	
    goto	scanCyl5			
    SAVTCAL	TmpsICalCyl4		
    bsf		postICalCyl4		
    btfss	postcalc		
    bsf		PICCYL4	
    ACQ_POT
    goto	scanCyl5		
		
ICalCyl4Stop				
    bsf		PICCYL4		
    GETTPIC	TmpsIPicCyl4, TmpsICalCyl4
    bcf		postICalCyl4		
    incf	nbiPic,f		
    bsf		IPicCyl4
    bsf		T2CON,TMR2ON
    return

ICalCyl5Start
    btfss	carto,4			
    goto	scanCyl6		
    btfsc	postICalCyl5	
    goto	scanCyl6			
    SAVTCAL	TmpsICalCyl5		
    bsf		postICalCyl5		
    btfss	postcalc		
    bsf		PICCYL5	
    ACQ_POT
    goto	scanCyl6		
		
ICalCyl5Stop				
    bsf		PICCYL5		
    GETTPIC	TmpsIPicCyl5, TmpsICalCyl5
    bcf		postICalCyl5		
    incf	nbiPic,f		
    bsf		IPicCyl5
    bsf		T2CON,TMR2ON
    return

ICalCyl6Start
    btfss	carto,5			
    goto	scan	
    btfsc	postICalCyl6	
    goto	scan			
    SAVTCAL	TmpsICalCyl6	
    bsf		postICalCyl6		
    btfss	postcalc		
    bsf		PICCYL6	
    ACQ_POT
    goto	scan		
		
ICalCyl6Stop				
    bsf		PICCYL6		
    GETTPIC	TmpsIPicCyl6, TmpsICalCyl6
    bcf		postICalCyl6		
    incf	nbiPic,f		
    bsf		IPicCyl6
    bsf		T2CON,TMR2ON
    return
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="fonctions">

;<editor-fold defaultstate="collapsed" desc="fonction start/stopLED">				
;fonction d'activation démarrage à froid
startLED	
    btfss	carto,4		; si PIN10 non utilisé (4cyl uniquement)
    bsf 	TDFROID		; on allume le témoin
    return				

;fonction de désactivation démarrage à froid
stopLED
    btfss	carto,4		; si PIN10 non utilisé
    bcf 	TDFROID		; on éteint le témoin
    return
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="fonction resetTimer2">
;fonction de reset du Timer des injection PIC (arrêt et remise à zéro)
;utile pour plus de précision lors d'injection PIC unique
resetTimer2
    bcf	    T2CON,TMR2ON      ; arret du Timer2
    clrf    TMR2	      ; remise à zéro du Timer2
    return;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="fonction start/stopTimer0">
startTimer0
    clrf    TMR0		; remise à zéro du Timer0
    bcf     INTCON,TMR0IF	; effacement d'un débordement en attente
    bsf	    INTCON,TMR0IE	; activation des interruptions du Timer0
    return
 
stopTimer0
    bcf	    INTCON,TMR0IE	; arrêt des interruptions du Timer0
    return
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="fonction readpot">
;fonction d'acquisition valeur potentiometre
readpot
    bsf	    enwritepot	;on active le flag d'ecriture en eeprom pour lorsque l'on quittera le mode acquisition
    bsf	    ADCON0,2	;on démarre l'acquisition
    btfsc   ADCON0,2	;on detecte la fin de l'acquisition
    goto    $-1
    movf    ADRESH,w	;sauvegarde de la valeur acquise
    btfsc   STATUS,Z	;si elle était nulle (Z=1)
    incf    ADRESH,w	;on ajoute 1 sinon 0 bloque le Timer, destination W
    BANKSEL BANK1
    movwf   PR2		;sauvegarde dans PR2 pour le débordement du Timer2 utilisé pour durée d'injection PIC
    BANKSEL BANK0
    return
    ;</editor-fold> ok
    
;<editor-fold defaultstate="collapsed" desc="Fonction writepot">
;fonction d'écriture valeur potentiomètre en EEPROM
writepot
    btfss   enwritepot	    ; on teste si écriture autorisée (autorisation donnée dans le code de readpot)
			    ; une écriture désactivera les autres écritures (voir fin)
    return		    ; sinon on arrete
    BANKSEL BANK1
    MOVFW   PR2		    ; Data Memory Value to write ;le contenu de PR2 est la valeur pot
    BANKSEL BANK2
    MOVWF   EEDATA
    MOVLW   ADDRvalpot	    ; Data Memory Address to write	;adresse 27h
    MOVWF   EEADR  
    BANKSEL BANK3		 
    BCF	    EECON1, EEPGD   ; Point to DATA memory		 
    BSF	    EECON1, WREN    ; Enable writes
    BCF	    INTCON, GIE	    ; Disable INTs.
    MOVLW   h'55'	    ;
    MOVWF   EECON2	    ; Write 55h
    MOVLW   h'AA'
    MOVWF   EECON2	    ; Write AAh
    BSF	    EECON1, WR	    ; Set WR bit to begin write
    BSF	    INTCON, GIE	    ; Enable INTs.
    BCF	    EECON1, WREN    ; Disable writes					 
    BTFSC   EECON1, WR	    ; Wait for write to complete
    GOTO    $-1
    BANKSEL BANK0
    bcf	    enwritepot	    ; on desactive l'écriture en eeprom sera réactivé par une acquisition potentiomète readpot
    return
    ;</editor-fold> ok
				
;<editor-fold defaultstate="collapsed" desc="fonction readeeprom">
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
    BANKSEL	BANK0
    return
    ;</editor-fold> ok
    
    ;</editor-fold> ok
   
arret
    ;<editor-fold defaultstate="collapsed" desc="arret">
    ;séquence d'arrêt total
    ;arret de toutes les interruptions
    clrf INTCON		; GIE, PEIE, INTE, RBIE désactivés
    BANKSEL BANK1
    clrf PIE1		; Interruptions périphériques désactivées
    BANKSEL BANK0
    ; Désactivation des périphériques
    bcf ADCON0,ADON	
    
    ; arrete tout les cylindres
    bcf PICCYL1
    bcf PICCYL2
    bcf PICCYL3
    bcf PICCYL4
    bcf PICCYL5
    bcf PICCYL6
    
    ; arret du processeur
    sleep
    ;</editor-fold> ok
		
;<editor-fold defaultstate="collapsed" desc="EEPROM">
; initialize eeprom locations
EE      CODE    0x2100
    DE  "EthProd "
    DE	"V7.5    "
    DE	"        "
    DE	"%IPIC  ", 0x02
    DE	"%IRICH ", 0x00
    DE	"DIRICH ", 0x1E
    DE	"DFROID ", 0x06
    DE	"DPREINJ", 0x02
    DE	"PREISEQ", 0x01
    DE	"CARTO  ", 0x0F
    DE	"POSTCAL", 0x01
    DE	"ACQPOT ", 0x00				
    DE	"VALPOT ", 0xC8
    DE	"        "
    DE	"FLEXO---"
    DE	"---GREEN"

    END                       ; directive 'end of program'
    ;</editor-fold> ok
