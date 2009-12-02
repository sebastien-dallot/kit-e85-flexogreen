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
;    Filename:      ethV1.asm                                         *
;    Date:          29/11/2009                                        *
;    File Version:  V1                                                *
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
;                                                                     *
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
;detection par cylindre
#DEFINE CMDCYL1		PORTA,1
#DEFINE CMDCYL2		PORTA,2			
#DEFINE CMDCYL3		PORTA,3			
#DEFINE CMDCYL4		PORTA,4			
#DEFINE CMDCYL5		PORTB,4			
#DEFINE	CMDCYL6		PORTB,5

; injection par cylindre
#DEFINE	INJCYL1		PORTB,0
#DEFINE	INJCYL2		PORTB,1
#DEFINE	INJCYL3		PORTB,2
#DEFINE	INJCYL4		PORTB,3
#DEFINE	INJCYL5		PORTB,6
#DEFINE	INJCYL6		PORTB,7

;drapeau injection supplémentaire
#DEFINE flaginjsupp     flag,0
 
;pourcentage de temps d'injection supplémentaire max
#DEFINE quotient        64 ;quotient = arrondi(256/(100/pourcentage))

;***** VARIABLE DEFINITIONS (examples)

; example of using Shared Uninitialized Data Section
INT_VAR     UDATA_SHR     
w_temp      RES     1       ; variable used for context saving 
status_temp RES     1       ; variable used for context saving
tmpinjsupp  RES     1       ;temps d'injection supplémentaire
valpot      RES     1       ;valeur potentiometre de réglage
flag        RES     1
cmpt        RES     1
reste       RES     1
temp        RES     1


;**********************************************************************
RESET_VECTOR    CODE    0x0000    ; processor reset vector
        goto    start             ; go to beginning of program


INT_VECTOR      CODE    0x0004    ; interrupt vector location

INTERRUPT

        movwf   w_temp            ; save off current W register contents
        movf    STATUS,w          ; move status register into W register
        movwf   status_temp       ; save off contents of STATUS register


; isr code can go here or be located as a call subroutine elsewhere

		btfsc   flaginjsupp             ;si 0, on est sur la mesure temps d'injection calculateur
		goto    injsupp                 ;si 1, on est sur l'injection supplémentaire
    	;incf   tmpinjcalc              ;on incremente le chrono
		goto    fintimer                ;et on a fini

injsupp                             ;injection supplémentaire
		decfsz  injsupp                 ;on décrémente le chrono d"injection supplémentaire
		goto    fintimer                ;si le chrono n'est pas terminé on continue
		bcf     flaginjsupp     ;si le chrono est terminé on arrete l'injection supplémentaire
fintimer

		bcf             INTCON,TMR0IF
        movf    status_temp,w     ; retrieve copy of STATUS register
        movwf   STATUS            ; restore pre-isr STATUS register contents
        swapf   w_temp,f
        swapf   w_temp,w          ; restore pre-isr W register contents
        retfie                    ; return from interrupt

MAIN_PROG       CODE

start

	
	;configuration du PIC
		;configuration des ports		
		;port A
		banksel	PORTA
		clrf	PORTA	; initialise PORT A à zero
		banksel TRISA	; configuration direction PORT A
		movlw	b'11111111'
		movwf	TRISA
	
		;port B
		banksel	PORTB
		clrf	PORTB	;initialise PORT B à zero
		banksel	TRISB	;configuration direction PORT B
		movlw	b'00110000'
		movwf	TRISB

		;gestion des interrupts
		clrf	INTCON	;initialise autorisation interruption a zero
		bcf 	INTCON,GIE		;desactivation interruptions générales
		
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
		clrf    tmpinjsupp
		
			

main

;détection d'injection calculateur
	banksel 0 ;selectionne bank avec référence à PORTA et B
rescan
intcyl1
			btfsc	CMDCYL1		; test si le calculateur injecte (etat bas)
			goto 	intcyl2 	; sinon, on passe au prochain cylindre
			call 	cylindre1	; puis cycle du cyl1
			goto 	main		; retour au main
intcyl2
			btfsc	CMDCYL2
			goto 	intcyl3
			call 	cylindre2
			goto 	main
intcyl3
			btfsc	CMDCYL3
			goto 	intcyl4
			call 	cylindre3
			goto 	main
intcyl4
			btfsc	CMDCYL4
			goto 	rescan		; 4 cyl
			call 	cylindre4
			goto 	main
intcyl5
			btfsc	CMDCYL5
			goto 	intcyl6
			call 	cylindre5
			goto 	main
intcyl6
			btfsc	CMDCYL6
			goto 	rescan 		; on évite la commande banksel 0
			call 	cylindre6
			goto 	main

;alimentation des cylindres
cylindre1
		btfss	CMDCYL1 		; on test si cyl1 est remonté à l'état haut
		goto	cylindre1 		; sinon on boucle
		bsf		INJCYL1			; on commence l'injection sur cyl1 < activé pendant l'inj calc
		call	tmpinjection 	; on attend le temps d'injection supplémentaire
		bcf		INJCYL1			; et on arrete l'injection sur cyl1
		return
cylindre2
		btfss	CMDCYL2
		goto	cylindre2
		bsf		INJCYL2
		call	tmpinjection
		bcf		INJCYL2
		return
cylindre3
		btfss	CMDCYL3
		goto	cylindre3
		bsf		INJCYL3
		call	tmpinjection
		bcf		INJCYL3
		return
cylindre4
		btfss	CMDCYL4
		goto	cylindre4
		bsf		INJCYL4
		call	tmpinjection
		bcf		INJCYL4
		return
cylindre5
		btfss	CMDCYL5
		goto	cylindre5
		bsf		INJCYL5
		call	tmpinjection
		bcf		INJCYL5
		return
cylindre6
		btfss	CMDCYL6
		goto	cylindre6
		bsf		INJCYL6
		call	tmpinjection
		bcf		INJCYL6
		return


;temps d'injection
tmpinjection
		call    readpot
		;call    calcultmpinjsupp
		;movwf   tmpinjsupp
		;bsf     flaginjsupp
		;call    startchrono
attente
     	;attente pour temps d'injection supplémentaire
		;btfsc   flaginjsupp
		decfsz  valpot ;on décompte le nb de cycles pour la durée d'injection
		goto    attente         
		;call    stopchrono
		return

;calcule temps injection supplémentaire par rapport au potentiometre
calcultmpinjsupp
		movfw   valpot
		return

;acquisition valeur potentiometre
readpot
		bsf		ADCON0,0	;on démarre le convertisseur
		bsf		ADCON0,2	;on démarre l'acquisition
detectacq
		btfsc	ADCON0,2	;on detecte la fin de l'acquisition
		goto 	detectacq
		movfw	ADRESH		;récupère le résultat d'acquisition dans le travail
		movwf   valpot      ;sauvegarde le résultat	
		incf    valpot      ; on ajoute 1 pour faire qu'un tour au lieu de 256 si valpot=0
		return

;chrono mesure temps d'injection calculateur
startchrono
		banksel TMR0
		clrf    TMR0
		banksel INTCON
		bsf             INTCON,TMR0IE
		banksel 0               
		return
 
stopchrono
		banksel INTCON
		bcf             INTCON,TMR0IE           
		banksel 0
		return

fin

; initialize eeprom locations

EE      CODE    0x2100
        DE  0x00, 0x01, 0x02, 0x03


        END                       ; directive 'end of program'

