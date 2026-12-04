#include-once
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <StaticConstants.au3>
#include <EditConstants.au3>
#include <ProgressConstants.au3>

Global $hGUI
Global $Label_status, $label_old, $label_new, $label_new_art2, $label_new_art3, $label_new_art4
Global $Label_Survival, $Label_health, $Label_Defense, $Label_deflect, $Label_dodge, $Label_dr, $Label_EHP
Global $Input_ohealth, $Input_odef, $Input_odefl, $Input_odod, $Input_odr, $Input_oehp
Global $Label_Offense, $Label_Base, $Label_AS, $Label_cc, $Label_cd, $Label_BC, $Label_BD
Global $Input_obd, $Input_oas, $Input_occ, $Input_ocd, $Input_osc, $Input_osd
Global $Checkbox_ph, $Checkbox_me, $Checkbox_en
Global $Checkbox_bi, $Checkbox_ml, $Checkbox_ra, $Checkbox_ar
Global $Checkbox_summon, $Checkbox_aspd
Global $Button_sm, $Button_lg

; Column 1 (Base New / Artifact 1)
Global $Input_nhealth, $Input_ndef, $Input_ndefl, $Input_ndod, $Input_ndr, $Input_nehp
Global $Input_newdam, $Input_nbd, $Input_nas, $Input_ncc, $Input_ncd, $Input_nsc, $Input_nsd
Global $Label_chealth, $Label_cdef, $Label_cdefl, $Label_cdod, $Label_cdr, $Label_cehp
Global $Label_cnewdam, $Label_cbd, $Label_cas, $Label_ccc, $Label_ccd, $Label_csc, $Label_csd

; Column 2 (_art2)
Global $Input_nhealth_art2, $Input_ndef_art2, $Input_ndefl_art2, $Input_ndod_art2, $Input_ndr_art2, $Input_nehp_art2
Global $Input_newdam_art2, $Input_nbd_art2, $Input_nas_art2, $Input_ncc_art2, $Input_ncd_art2, $Input_nsc_art2, $Input_nsd_art2
Global $Label_chealth_art2, $Label_cdef_art2, $Label_cdefl_art2, $Label_cdod_art2, $Label_cdr_art2, $Label_cehp_art2
Global $Label_cnewdam_art2, $Label_cbd_art2, $Label_cas_art2, $Label_ccc_art2, $Label_ccd_art2, $Label_csc_art2, $Label_csd_art2

; Column 3 (_art3)
Global $Input_nhealth_art3, $Input_ndef_art3, $Input_ndefl_art3, $Input_ndod_art3, $Input_ndr_art3, $Input_nehp_art3
Global $Input_newdam_art3, $Input_nbd_art3, $Input_nas_art3, $Input_ncc_art3, $Input_ncd_art3, $Input_nsc_art3, $Input_nsd_art3
Global $Label_chealth_art3, $Label_cdef_art3, $Label_cdefl_art3, $Label_cdod_art3, $Label_cdr_art3, $Label_cehp_art3
Global $Label_cnewdam_art3, $Label_cbd_art3, $Label_cas_art3, $Label_ccc_art3, $Label_ccd_art3, $Label_csc_art3, $Label_csd_art3

; Column 4 (_art4)
Global $Input_nhealth_art4, $Input_ndef_art4, $Input_ndefl_art4, $Input_ndod_art4, $Input_ndr_art4, $Input_nehp_art4
Global $Input_newdam_art4, $Input_nbd_art4, $Input_nas_art4, $Input_ncc_art4, $Input_ncd_art4, $Input_nsc_art4, $Input_nsd_art4
Global $Label_chealth_art4, $Label_cdef_art4, $Label_cdefl_art4, $Label_cdod_art4, $Label_cdr_art4, $Label_cehp_art4
Global $Label_cnewdam_art4, $Label_cbd_art4, $Label_cas_art4, $Label_ccc_art4, $Label_ccd_art4, $Label_csc_art4, $Label_csd_art4

; Array to store original 1.0x layout: ControlID, X, Y, Width, Height, FontSize
Local $iInitRows = 0, $iCols = 6
Global $g_aCtrlLayout[$iInitRows][$iCols]
Global $g_iBaseW = 865, $g_iBaseH = 625
Global $g_iTopHeaderH = 50 ; Reserved vertical space for buttons and status bar

Global Const $g_iColCount = 5 ; 0 = Old, 1 = New/Art1, 2 = Art2, 3 = Art3, 4 = Art4
Global Const $g_iRowCount = 13

Global $g_aInputs[$g_iColCount][$g_iRowCount]
Global $g_aDiffLabels[$g_iColCount][$g_iRowCount]

Global $g_aScales[5] = [0.6, 0.8, 1.0, 1.2, 1.4]
Global $gui_scale = 2

Global Const $g_sWindowTitle = "Zylli's Gear Comparison Calculator"
Global $g_sTransparencyHotkey = "^+z"
HotKeySet($g_sTransparencyHotkey, "_CycleTransparency")
Global $g_WindowTransparency = 255

; Row index constants (shared across Old & New columns)
Global Enum $iR_HP, $iR_DEF, $iR_DEFL, $iR_DOD, $iR_DR, $iR_EHP, _
            $iR_NDAM, $iR_BD, $iR_AS, $iR_CC, $iR_CD, $iR_SC, $iR_SD

; Formatting rules per row:
;   $g_aRowDecimals: decimal places used both for display and equal-tolerance rounding
;   $g_aRowSuffix:   "" for flat numbers, "%" for percentage rows
Global Const $g_aRowDecimals[$g_iRowCount] = [0, 0, 0, 0, 2, 0, 2, 2, 2, 2, 2, 2, 2]
Global Const $g_aRowSuffix[$g_iRowCount]   = ["", "", "", "", "%", "", "%", "", "%", "%", "%", "%", "%"]

Global Const $g_iColorUp   = 0x008000 ; Dark Green (readable on light gray GUI background)
Global Const $g_iColorDown = 0xCC0000 ; Red
Global Const $g_iColorSame = 0x000000 ; Black

;------------------------------------------------------
; Title...........: _guiCreate
; Description.....: Create the main GUI
;------------------------------------------------------
;------------------------------------------------------
; Title...........: _guiCreate
; Description.....: Create the main GUI
;------------------------------------------------------
Func _guiCreate()
	$hGUI = GUICreate("Zyllis Gear Comparison Calculator", $g_iBaseW, $g_iBaseH, -1, -1)

	; Fixed / Semi-fixed Header Controls (Not added to the main scaling array)
	$Button_sm = GUICtrlCreateButton("-", 10, 10, 30, 30)
	GUICtrlSetFont(-1, 12)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	$Button_lg = GUICtrlCreateButton("+", 40, 10, 30, 30)
	GUICtrlSetFont(-1, 12)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	$Label_status = GUICtrlCreateLabel("Loading program...", 85, 10, 760, 26, $SS_CENTER)
	GUICtrlSetFont(-1, 16)

	; Column Headers
	$label_old = _CreateScaledCtrl("Label", "Equipped", 145, 50, 100, 20, 12, $SS_CENTER)
	$label_new = _CreateScaledCtrl("Label", "New", 290, 50, 100, 20, 12, $SS_CENTER)
	$label_new_art2 = _CreateScaledCtrl("Label", "Artifact 2", 435, 50, 100, 20, 12, $SS_CENTER)
	$label_new_art3 = _CreateScaledCtrl("Label", "Artifact 3", 580, 50, 100, 20, 12, $SS_CENTER)
	$label_new_art4 = _CreateScaledCtrl("Label", "Artifact 4", 725, 50, 100, 20, 12, $SS_CENTER)

	; Row Labels
	$Label_Survival = _CreateScaledCtrl("Label", "Survival", 15, 70, 115, 20, 12, $SS_RIGHT)
	$Label_health = _CreateScaledCtrl("Label", "Health", 15, 100, 115, 20, 12, $SS_RIGHT)
	$Label_Defense = _CreateScaledCtrl("Label", "Defense", 15, 130, 115, 20, 12, $SS_RIGHT)
	$Label_deflect = _CreateScaledCtrl("Label", "Deflect", 15, 160, 115, 20, 12, $SS_RIGHT)
	$Label_dodge = _CreateScaledCtrl("Label", "Dodge", 15, 190, 115, 20, 12, $SS_RIGHT)
	$Label_dr = _CreateScaledCtrl("Label", "Mitigation", 15, 220, 115, 20, 12, $SS_RIGHT)
	$Label_EHP = _CreateScaledCtrl("Label", "EHP", 15, 250, 115, 20, 12, $SS_RIGHT)

	$Label_Offense = _CreateScaledCtrl("Label", "Offense", 15, 315, 115, 20, 12, $SS_RIGHT)
	$Label_Base = _CreateScaledCtrl("Label", "Base Damage", 15, 345, 115, 20, 12, $SS_RIGHT)
	$Label_AS = _CreateScaledCtrl("Label", "Attack Speed", 15, 375, 115, 20, 12, $SS_RIGHT)
	$Label_cc = _CreateScaledCtrl("Label", "Crit Chance", 15, 405, 115, 20, 12, $SS_RIGHT)
	$Label_cd = _CreateScaledCtrl("Label", "Crit Damage", 15, 435, 115, 20, 12, $SS_RIGHT)
	$Label_BC = _CreateScaledCtrl("Label", "Brutal Chance", 15, 465, 115, 20, 12, $SS_RIGHT)
	$Label_BD = _CreateScaledCtrl("Label", "Brutal Damage", 15, 495, 115, 20, 12, $SS_RIGHT)

	; Equipped Column Inputs (X = 145, W = 100)
	$Input_ohealth = _CreateScaledCtrl("Input", "", 145, 100, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_odef = _CreateScaledCtrl("Input", "", 145, 130, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_odefl = _CreateScaledCtrl("Input", "", 145, 160, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_odod = _CreateScaledCtrl("Input", "", 145, 190, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_odr = _CreateScaledCtrl("Input", "", 145, 220, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_oehp = _CreateScaledCtrl("Input", "", 145, 250, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))

	$Input_obd = _CreateScaledCtrl("Input", "", 145, 345, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_oas = _CreateScaledCtrl("Input", "", 145, 375, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_occ = _CreateScaledCtrl("Input", "", 145, 405, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ocd = _CreateScaledCtrl("Input", "", 145, 435, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_osc = _CreateScaledCtrl("Input", "", 145, 465, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_osd = _CreateScaledCtrl("Input", "", 145, 495, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))

	; Column 1: Base New / Artifact 1 (X = 290, W = 100, Diff = 400)
	$Input_nhealth = _CreateScaledCtrl("Input", "", 290, 100, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndef = _CreateScaledCtrl("Input", "", 290, 130, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndefl = _CreateScaledCtrl("Input", "", 290, 160, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndod = _CreateScaledCtrl("Input", "", 290, 190, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndr = _CreateScaledCtrl("Input", "", 290, 220, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nehp = _CreateScaledCtrl("Input", "", 290, 250, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_newdam = _CreateScaledCtrl("Input", "", 290, 315, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nbd = _CreateScaledCtrl("Input", "", 290, 345, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nas = _CreateScaledCtrl("Input", "", 290, 375, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncc = _CreateScaledCtrl("Input", "", 290, 405, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncd = _CreateScaledCtrl("Input", "", 290, 435, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsc = _CreateScaledCtrl("Input", "", 290, 465, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsd = _CreateScaledCtrl("Input", "", 290, 495, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))

	$Label_chealth = _CreateScaledCtrl("Label", "", 395, 100, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdef = _CreateScaledCtrl("Label", "", 395, 130, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdefl = _CreateScaledCtrl("Label", "", 395, 160, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdod = _CreateScaledCtrl("Label", "", 395, 190, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdr = _CreateScaledCtrl("Label", "", 395, 220, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cehp = _CreateScaledCtrl("Label", "", 395, 250, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cnewdam = _CreateScaledCtrl("Label", "", 395, 314, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cbd = _CreateScaledCtrl("Label", "", 395, 345, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cas = _CreateScaledCtrl("Label", "", 395, 375, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccc = _CreateScaledCtrl("Label", "", 395, 405, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccd = _CreateScaledCtrl("Label", "", 395, 435, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csc = _CreateScaledCtrl("Label", "", 395, 465, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csd = _CreateScaledCtrl("Label", "", 395, 495, 20, 20, 12, $SS_CENTER, 0x0)

	; Column 2: _art2 (X = 435, W = 100, Diff = 545)
	$Input_nhealth_art2 = _CreateScaledCtrl("Input", "", 435, 100, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndef_art2 = _CreateScaledCtrl("Input", "", 435, 130, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndefl_art2 = _CreateScaledCtrl("Input", "", 435, 160, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndod_art2 = _CreateScaledCtrl("Input", "", 435, 190, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndr_art2 = _CreateScaledCtrl("Input", "", 435, 220, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nehp_art2 = _CreateScaledCtrl("Input", "", 435, 250, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_newdam_art2 = _CreateScaledCtrl("Input", "", 435, 315, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nbd_art2 = _CreateScaledCtrl("Input", "", 435, 345, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nas_art2 = _CreateScaledCtrl("Input", "", 435, 375, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncc_art2 = _CreateScaledCtrl("Input", "", 435, 405, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncd_art2 = _CreateScaledCtrl("Input", "", 435, 435, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsc_art2 = _CreateScaledCtrl("Input", "", 435, 465, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsd_art2 = _CreateScaledCtrl("Input", "", 435, 495, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))

	$Label_chealth_art2 = _CreateScaledCtrl("Label", "", 540, 100, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdef_art2 = _CreateScaledCtrl("Label", "", 540, 130, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdefl_art2 = _CreateScaledCtrl("Label", "", 540, 160, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdod_art2 = _CreateScaledCtrl("Label", "", 540, 190, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdr_art2 = _CreateScaledCtrl("Label", "", 540, 220, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cehp_art2 = _CreateScaledCtrl("Label", "", 540, 250, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cnewdam_art2 = _CreateScaledCtrl("Label", "", 540, 314, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cbd_art2 = _CreateScaledCtrl("Label", "", 540, 345, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cas_art2 = _CreateScaledCtrl("Label", "", 540, 375, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccc_art2 = _CreateScaledCtrl("Label", "", 540, 405, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccd_art2 = _CreateScaledCtrl("Label", "", 540, 435, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csc_art2 = _CreateScaledCtrl("Label", "", 540, 465, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csd_art2 = _CreateScaledCtrl("Label", "", 540, 495, 20, 20, 12, $SS_CENTER, 0x0)

	; Column 3: _art3 (X = 580, W = 100, Diff = 690)
	$Input_nhealth_art3 = _CreateScaledCtrl("Input", "", 580, 100, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndef_art3 = _CreateScaledCtrl("Input", "", 580, 130, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndefl_art3 = _CreateScaledCtrl("Input", "", 580, 160, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndod_art3 = _CreateScaledCtrl("Input", "", 580, 190, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndr_art3 = _CreateScaledCtrl("Input", "", 580, 220, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nehp_art3 = _CreateScaledCtrl("Input", "", 580, 250, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_newdam_art3 = _CreateScaledCtrl("Input", "", 580, 315, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nbd_art3 = _CreateScaledCtrl("Input", "", 580, 345, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nas_art3 = _CreateScaledCtrl("Input", "", 580, 375, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncc_art3 = _CreateScaledCtrl("Input", "", 580, 405, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncd_art3 = _CreateScaledCtrl("Input", "", 580, 435, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsc_art3 = _CreateScaledCtrl("Input", "", 580, 465, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsd_art3 = _CreateScaledCtrl("Input", "", 580, 495, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	
	$Label_chealth_art3 = _CreateScaledCtrl("Label", "", 685, 100, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdef_art3 = _CreateScaledCtrl("Label", "", 685, 130, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdefl_art3 = _CreateScaledCtrl("Label", "", 685, 160, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdod_art3 = _CreateScaledCtrl("Label", "", 685, 190, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdr_art3 = _CreateScaledCtrl("Label", "", 685, 220, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cehp_art3 = _CreateScaledCtrl("Label", "", 685, 250, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cnewdam_art3 = _CreateScaledCtrl("Label", "", 685, 314, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cbd_art3 = _CreateScaledCtrl("Label", "", 685, 345, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cas_art3 = _CreateScaledCtrl("Label", "", 685, 375, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccc_art3 = _CreateScaledCtrl("Label", "", 685, 405, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccd_art3 = _CreateScaledCtrl("Label", "", 685, 435, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csc_art3 = _CreateScaledCtrl("Label", "", 685, 465, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csd_art3 = _CreateScaledCtrl("Label", "", 685, 495, 20, 20, 12, $SS_CENTER, 0x0)
	
	; Column 4: _art4 (X = 725, W = 100, Diff = 835)
	$Input_nhealth_art4 = _CreateScaledCtrl("Input", "", 725, 100, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndef_art4 = _CreateScaledCtrl("Input", "", 725, 130, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndefl_art4 = _CreateScaledCtrl("Input", "", 725, 160, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndod_art4 = _CreateScaledCtrl("Input", "", 725, 190, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ndr_art4 = _CreateScaledCtrl("Input", "", 725, 220, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nehp_art4 = _CreateScaledCtrl("Input", "", 725, 250, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_newdam_art4 = _CreateScaledCtrl("Input", "", 725, 315, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nbd_art4 = _CreateScaledCtrl("Input", "", 725, 345, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nas_art4 = _CreateScaledCtrl("Input", "", 725, 375, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncc_art4 = _CreateScaledCtrl("Input", "", 725, 405, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_ncd_art4 = _CreateScaledCtrl("Input", "", 725, 435, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsc_art4 = _CreateScaledCtrl("Input", "", 725, 465, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	$Input_nsd_art4 = _CreateScaledCtrl("Input", "", 725, 495, 100, 20, 10, BitOR($ES_READONLY, $ES_RIGHT))
	
	$Label_chealth_art4 = _CreateScaledCtrl("Label", "", 830, 100, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdef_art4 = _CreateScaledCtrl("Label", "", 830, 130, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdefl_art4 = _CreateScaledCtrl("Label", "", 830, 160, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdod_art4 = _CreateScaledCtrl("Label", "", 830, 190, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cdr_art4 = _CreateScaledCtrl("Label", "", 830, 220, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cehp_art4 = _CreateScaledCtrl("Label", "", 830, 250, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cnewdam_art4 = _CreateScaledCtrl("Label", "", 830, 314, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cbd_art4 = _CreateScaledCtrl("Label", "", 830, 345, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_cas_art4 = _CreateScaledCtrl("Label", "", 830, 375, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccc_art4 = _CreateScaledCtrl("Label", "", 830, 405, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_ccd_art4 = _CreateScaledCtrl("Label", "", 830, 435, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csc_art4 = _CreateScaledCtrl("Label", "", 830, 465, 20, 20, 12, $SS_CENTER, 0x0)
	$Label_csd_art4 = _CreateScaledCtrl("Label", "", 830, 495, 20, 20, 12, $SS_CENTER, 0x0)
	
	; Bottom Checkboxes
	$Checkbox_ph = _CreateScaledCtrl("Checkbox", "Physical", 20, 545, 81, 20, 12)
	$Checkbox_me = _CreateScaledCtrl("Checkbox", "Mental", 110, 545, 76, 20, 12)
	$Checkbox_en = _CreateScaledCtrl("Checkbox", "Energy", 200, 545, 81, 20, 12)
	$Checkbox_bi = _CreateScaledCtrl("Checkbox", "Brutal Immune", 490, 580, 116, 20, 12)
	$Checkbox_ml = _CreateScaledCtrl("Checkbox", "Melee", 20, 580, 76, 20, 12)
	$Checkbox_ra = _CreateScaledCtrl("Checkbox", "Ranged", 110, 580, 71, 20, 12)
	$Checkbox_ar = _CreateScaledCtrl("Checkbox", "Area", 200, 580, 61, 20, 12)
	$Checkbox_summon = _CreateScaledCtrl("Checkbox", "Summon Damage", 300, 545, 161, 20, 12)
	$Checkbox_aspd = _CreateScaledCtrl("Checkbox", "Ignore Attack Speed", 300, 580, 175, 20, 12)
	_InitColumnControlMaps()
EndFunc   ;==>_guiCreate
	
Func _guiScale($fScale)
	; Calculate new client dimensions, keeping the 50px header unscaled
	Local $iNewClientW = Round($g_iBaseW * $fScale)
	Local $iNewClientH = $g_iTopHeaderH + Round(($g_iBaseH - $g_iTopHeaderH) * $fScale)

	; Adjust for window borders/titlebar so the inner client area matches exact proportions
	Local $aWinPos = WinGetPos($hGUI)
	Local $aClientSize = WinGetClientSize($hGUI)
	Local $iBorderW = $aWinPos[2] - $aClientSize[0]
	Local $iBorderH = $aWinPos[3] - $aClientSize[1]

	WinMove($hGUI, "", Default, Default, $iNewClientW + $iBorderW, $iNewClientH + $iBorderH)

	; Adjust $Label_status width only (maintaining its 85px left offset and 19px right margin)
	Local $iStatusW = $iNewClientW - 85 - 19
	If $iStatusW < 50 Then $iStatusW = 50 ; Prevent negative width at tiny scales
	GUICtrlSetPos($Label_status, 85, 10, $iStatusW, 26)

	; Loop through all scalable controls
	For $i = 0 To UBound($g_aCtrlLayout) - 1
		Local $idCtrl = $g_aCtrlLayout[$i][0]
		Local $iNewX = Round($g_aCtrlLayout[$i][1] * $fScale)
		; Offset Y by the fixed 50px header so nothing ever crosses above y = 50
		Local $iNewY = $g_iTopHeaderH + Round(($g_aCtrlLayout[$i][2] - $g_iTopHeaderH) * $fScale)
		Local $iNewW = Round($g_aCtrlLayout[$i][3] * $fScale)
		Local $iNewH = Round($g_aCtrlLayout[$i][4] * $fScale)
		Local $iNewFont = Round($g_aCtrlLayout[$i][5] * $fScale)
		GUICtrlSetPos($idCtrl, $iNewX, $iNewY, $iNewW, $iNewH)
		GUICtrlSetFont($idCtrl, $iNewFont)
	Next
	
	; Adjust $Label_status width and shrink font only below 1.0 scale
	Local $iStatusW = $iNewClientW - 85 - 19
	If $iStatusW < 50 Then $iStatusW = 50
	GUICtrlSetPos($Label_status, 85, 10, $iStatusW, 26)
	
	Local $iStatusFont = ($fScale < 1.0) ? Round(16 * $fScale) : 16
	GUICtrlSetFont($Label_status, $iStatusFont)
EndFunc   ;==>_guiScale

Func _CycleTransparency()
	$g_WindowTransparency -= 64
	If $g_WindowTransparency < 0 Then
		GUISetState(@SW_HIDE, $hGUI)
		$g_WindowTransparency = 319
	Else
		GUISetState(@SW_SHOW, $hGUI)
		WinSetOnTop($hGUI, "", 1)
		WinSetTrans($hGUI, "", $g_WindowTransparency)
	EndIf
	
EndFunc

;------------------------------------------------------
; Title...........: _CreateScaledCtrl
; Description.....: Helper to create controls and store base layout
;------------------------------------------------------
Func _CreateScaledCtrl($sType, $sText, $iX, $iY, $iW, $iH, $iFont, $iStyle = -1, $iColor = -1)
	Local $idCtrl
	Switch $sType
		Case "Label"
			$idCtrl = GUICtrlCreateLabel($sText, $iX, $iY, $iW, $iH, $iStyle)
		Case "Input"
			$idCtrl = GUICtrlCreateInput($sText, $iX, $iY, $iW, $iH, $iStyle)
		Case "Checkbox"
			$idCtrl = GUICtrlCreateCheckbox($sText, $iX, $iY, $iW, $iH, $iStyle)
	EndSwitch

	GUICtrlSetFont($idCtrl, $iFont)
	If $iColor <> -1 Then GUICtrlSetColor($idCtrl, $iColor)

	; Save original coordinates and font size
	Local $iIndex = UBound($g_aCtrlLayout)
	ReDim $g_aCtrlLayout[$iIndex + 1][6]
	$g_aCtrlLayout[$iIndex][0] = $idCtrl
	$g_aCtrlLayout[$iIndex][1] = $iX
	$g_aCtrlLayout[$iIndex][2] = $iY
	$g_aCtrlLayout[$iIndex][3] = $iW
	$g_aCtrlLayout[$iIndex][4] = $iH
	$g_aCtrlLayout[$iIndex][5] = $iFont

	Return $idCtrl
EndFunc   ;==>_CreateScaledCtrl

Func _InitColumnControlMaps()
	Local $iOld = 0, $iNew1 = 1, $iNew2 = 2, $iNew3 = 3, $iNew4 = 4
	Local $iR_HP = 0, $iR_DEF = 1, $iR_DEFL = 2, $iR_DOD = 3, $iR_DR = 4, $iR_EHP = 5
	Local $iR_NDAM = 6, $iR_BD = 7, $iR_AS = 8, $iR_CC = 9, $iR_CD = 10, $iR_SC = 11, $iR_SD = 12

	; Column 0: Old (Currently Equipped / Baseline)
	$g_aInputs[$iOld][$iR_HP]   = $Input_ohealth
	$g_aInputs[$iOld][$iR_DEF]  = $Input_odef
	$g_aInputs[$iOld][$iR_DEFL] = $Input_odefl
	$g_aInputs[$iOld][$iR_DOD]  = $Input_odod
	$g_aInputs[$iOld][$iR_DR]   = $Input_odr
	$g_aInputs[$iOld][$iR_EHP]  = $Input_oehp
	$g_aInputs[$iOld][$iR_NDAM] = 0 ; Old column has no New Damage input
	$g_aInputs[$iOld][$iR_BD]   = $Input_obd
	$g_aInputs[$iOld][$iR_AS]   = $Input_oas
	$g_aInputs[$iOld][$iR_CC]   = $Input_occ
	$g_aInputs[$iOld][$iR_CD]   = $Input_ocd
	$g_aInputs[$iOld][$iR_SC]   = $Input_osc
	$g_aInputs[$iOld][$iR_SD]   = $Input_osd

	; Column 1: New / Art 1
	$g_aInputs[$iNew1][$iR_HP]   = $Input_nhealth
	$g_aInputs[$iNew1][$iR_DEF]  = $Input_ndef
	$g_aInputs[$iNew1][$iR_DEFL] = $Input_ndefl
	$g_aInputs[$iNew1][$iR_DOD]  = $Input_ndod
	$g_aInputs[$iNew1][$iR_DR]   = $Input_ndr
	$g_aInputs[$iNew1][$iR_EHP]  = $Input_nehp
	$g_aInputs[$iNew1][$iR_NDAM] = $Input_newdam
	$g_aInputs[$iNew1][$iR_BD]   = $Input_nbd
	$g_aInputs[$iNew1][$iR_AS]   = $Input_nas
	$g_aInputs[$iNew1][$iR_CC]   = $Input_ncc
	$g_aInputs[$iNew1][$iR_CD]   = $Input_ncd
	$g_aInputs[$iNew1][$iR_SC]   = $Input_nsc
	$g_aInputs[$iNew1][$iR_SD]   = $Input_nsd

	$g_aDiffLabels[$iNew1][$iR_HP]   = $Label_chealth
	$g_aDiffLabels[$iNew1][$iR_DEF]  = $Label_cdef
	$g_aDiffLabels[$iNew1][$iR_DEFL] = $Label_cdefl
	$g_aDiffLabels[$iNew1][$iR_DOD]  = $Label_cdod
	$g_aDiffLabels[$iNew1][$iR_DR]   = $Label_cdr
	$g_aDiffLabels[$iNew1][$iR_EHP]  = $Label_cehp
	$g_aDiffLabels[$iNew1][$iR_NDAM] = $Label_cnewdam
	$g_aDiffLabels[$iNew1][$iR_BD]   = $Label_cbd
	$g_aDiffLabels[$iNew1][$iR_AS]   = $Label_cas
	$g_aDiffLabels[$iNew1][$iR_CC]   = $Label_ccc
	$g_aDiffLabels[$iNew1][$iR_CD]   = $Label_ccd
	$g_aDiffLabels[$iNew1][$iR_SC]   = $Label_csc
	$g_aDiffLabels[$iNew1][$iR_SD]   = $Label_csd

	; Column 2: Art 2
	$g_aInputs[$iNew2][$iR_HP]   = $Input_nhealth_art2
	$g_aInputs[$iNew2][$iR_DEF]  = $Input_ndef_art2
	$g_aInputs[$iNew2][$iR_DEFL] = $Input_ndefl_art2
	$g_aInputs[$iNew2][$iR_DOD]  = $Input_ndod_art2
	$g_aInputs[$iNew2][$iR_DR]   = $Input_ndr_art2
	$g_aInputs[$iNew2][$iR_EHP]  = $Input_nehp_art2
	$g_aInputs[$iNew2][$iR_NDAM] = $Input_newdam_art2
	$g_aInputs[$iNew2][$iR_BD]   = $Input_nbd_art2
	$g_aInputs[$iNew2][$iR_AS]   = $Input_nas_art2
	$g_aInputs[$iNew2][$iR_CC]   = $Input_ncc_art2
	$g_aInputs[$iNew2][$iR_CD]   = $Input_ncd_art2
	$g_aInputs[$iNew2][$iR_SC]   = $Input_nsc_art2
	$g_aInputs[$iNew2][$iR_SD]   = $Input_nsd_art2

	$g_aDiffLabels[$iNew2][$iR_HP]   = $Label_chealth_art2
	$g_aDiffLabels[$iNew2][$iR_DEF]  = $Label_cdef_art2
	$g_aDiffLabels[$iNew2][$iR_DEFL] = $Label_cdefl_art2
	$g_aDiffLabels[$iNew2][$iR_DOD]  = $Label_cdod_art2
	$g_aDiffLabels[$iNew2][$iR_DR]   = $Label_cdr_art2
	$g_aDiffLabels[$iNew2][$iR_EHP]  = $Label_cehp_art2
	$g_aDiffLabels[$iNew2][$iR_NDAM] = $Label_cnewdam_art2
	$g_aDiffLabels[$iNew2][$iR_BD]   = $Label_cbd_art2
	$g_aDiffLabels[$iNew2][$iR_AS]   = $Label_cas_art2
	$g_aDiffLabels[$iNew2][$iR_CC]   = $Label_ccc_art2
	$g_aDiffLabels[$iNew2][$iR_CD]   = $Label_ccd_art2
	$g_aDiffLabels[$iNew2][$iR_SC]   = $Label_csc_art2
	$g_aDiffLabels[$iNew2][$iR_SD]   = $Label_csd_art2

	; Column 3: Art 3
	$g_aInputs[$iNew3][$iR_HP]   = $Input_nhealth_art3
	$g_aInputs[$iNew3][$iR_DEF]  = $Input_ndef_art3
	$g_aInputs[$iNew3][$iR_DEFL] = $Input_ndefl_art3
	$g_aInputs[$iNew3][$iR_DOD]  = $Input_ndod_art3
	$g_aInputs[$iNew3][$iR_DR]   = $Input_ndr_art3
	$g_aInputs[$iNew3][$iR_EHP]  = $Input_nehp_art3
	$g_aInputs[$iNew3][$iR_NDAM] = $Input_newdam_art3
	$g_aInputs[$iNew3][$iR_BD]   = $Input_nbd_art3
	$g_aInputs[$iNew3][$iR_AS]   = $Input_nas_art3
	$g_aInputs[$iNew3][$iR_CC]   = $Input_ncc_art3
	$g_aInputs[$iNew3][$iR_CD]   = $Input_ncd_art3
	$g_aInputs[$iNew3][$iR_SC]   = $Input_nsc_art3
	$g_aInputs[$iNew3][$iR_SD]   = $Input_nsd_art3

	$g_aDiffLabels[$iNew3][$iR_HP]   = $Label_chealth_art3
	$g_aDiffLabels[$iNew3][$iR_DEF]  = $Label_cdef_art3
	$g_aDiffLabels[$iNew3][$iR_DEFL] = $Label_cdefl_art3
	$g_aDiffLabels[$iNew3][$iR_DOD]  = $Label_cdod_art3
	$g_aDiffLabels[$iNew3][$iR_DR]   = $Label_cdr_art3
	$g_aDiffLabels[$iNew3][$iR_EHP]  = $Label_cehp_art3
	$g_aDiffLabels[$iNew3][$iR_NDAM] = $Label_cnewdam_art3
	$g_aDiffLabels[$iNew3][$iR_BD]   = $Label_cbd_art3
	$g_aDiffLabels[$iNew3][$iR_AS]   = $Label_cas_art3
	$g_aDiffLabels[$iNew3][$iR_CC]   = $Label_ccc_art3
	$g_aDiffLabels[$iNew3][$iR_CD]   = $Label_ccd_art3
	$g_aDiffLabels[$iNew3][$iR_SC]   = $Label_csc_art3
	$g_aDiffLabels[$iNew3][$iR_SD]   = $Label_csd_art3

	; Column 4: Art 4
	$g_aInputs[$iNew4][$iR_HP]   = $Input_nhealth_art4
	$g_aInputs[$iNew4][$iR_DEF]  = $Input_ndef_art4
	$g_aInputs[$iNew4][$iR_DEFL] = $Input_ndefl_art4
	$g_aInputs[$iNew4][$iR_DOD]  = $Input_ndod_art4
	$g_aInputs[$iNew4][$iR_DR]   = $Input_ndr_art4
	$g_aInputs[$iNew4][$iR_EHP]  = $Input_nehp_art4
	$g_aInputs[$iNew4][$iR_NDAM] = $Input_newdam_art4
	$g_aInputs[$iNew4][$iR_BD]   = $Input_nbd_art4
	$g_aInputs[$iNew4][$iR_AS]   = $Input_nas_art4
	$g_aInputs[$iNew4][$iR_CC]   = $Input_ncc_art4
	$g_aInputs[$iNew4][$iR_CD]   = $Input_ncd_art4
	$g_aInputs[$iNew4][$iR_SC]   = $Input_nsc_art4
	$g_aInputs[$iNew4][$iR_SD]   = $Input_nsd_art4

	$g_aDiffLabels[$iNew4][$iR_HP]   = $Label_chealth_art4
	$g_aDiffLabels[$iNew4][$iR_DEF]  = $Label_cdef_art4
	$g_aDiffLabels[$iNew4][$iR_DEFL] = $Label_cdefl_art4
	$g_aDiffLabels[$iNew4][$iR_DOD]  = $Label_cdod_art4
	$g_aDiffLabels[$iNew4][$iR_DR]   = $Label_cdr_art4
	$g_aDiffLabels[$iNew4][$iR_EHP]  = $Label_cehp_art4
	$g_aDiffLabels[$iNew4][$iR_NDAM] = $Label_cnewdam_art4
	$g_aDiffLabels[$iNew4][$iR_BD]   = $Label_cbd_art4
	$g_aDiffLabels[$iNew4][$iR_AS]   = $Label_cas_art4
	$g_aDiffLabels[$iNew4][$iR_CC]   = $Label_ccc_art4
	$g_aDiffLabels[$iNew4][$iR_CD]   = $Label_ccd_art4
	$g_aDiffLabels[$iNew4][$iR_SC]   = $Label_csc_art4
	$g_aDiffLabels[$iNew4][$iR_SD]   = $Label_csd_art4
EndFunc

Func _ClearColumn($iCol)
	If $iCol < 0 Or $iCol >= $g_iColCount Then Return
	For $iRow = 0 To $g_iRowCount - 1
		If $g_aInputs[$iCol][$iRow] <> 0 Then GUICtrlSetData($g_aInputs[$iCol][$iRow], "")
		If $g_aDiffLabels[$iCol][$iRow] <> 0 Then GUICtrlSetData($g_aDiffLabels[$iCol][$iRow], "")
	Next
EndFunc


; ==============================================================================
; Updates any column ($iCol = 0 for Old, 1..4 for New/Art1..4) in a single loop.
;   $aVals:    13-element array of raw numeric values for this column
;   $aOldVals: 13-element array of raw numeric values from Column 0 (ignored if $iCol = 0)
; ==============================================================================
Func _UpdateColumn($iCol, ByRef $aVals, ByRef $aOldVals)
	If $iCol < 0 Or $iCol >= $g_iColCount Then Return

	For $iRow = 0 To $g_iRowCount - 1
		Local $iInputID = $g_aInputs[$iCol][$iRow]
		If $iInputID = 0 Then ContinueLoop ; Skips Row 6 ($iR_NDAM) on Old column

		Local $iDec = $g_aRowDecimals[$iRow]
		Local $sSuffix = $g_aRowSuffix[$iRow]
		Local $fScale = ($sSuffix = "%") ? 100 : 1

		Local $fNewRound = Round($aVals[$iRow] * $fScale, $iDec)

		; Format display string with commas and optional % suffix (e.g., 0.654 -> 65.40%)
		Local $sFormatted = _FormatStatValue($fNewRound, $iDec, $sSuffix)
		If $iRow = $iR_NDAM And $fNewRound > 0 Then $sFormatted = "+" & $sFormatted
		GUICtrlSetData($iInputID, $sFormatted)

		; Update comparison arrow and font color for New columns (1..4)
		Local $iLabelID = $g_aDiffLabels[$iCol][$iRow]
		If $iLabelID <> 0 Then
			Local $fBaseRound = ($iRow = $iR_NDAM) ? 0 : Round($aOldVals[$iRow] * $fScale, $iDec)
			Local $sArrow = "="
			Local $iColor = $g_iColorSame

			If $fNewRound > $fBaseRound Then
				$sArrow = ChrW(0x25B2) ; ?
				$iColor = $g_iColorUp
			ElseIf $fNewRound < $fBaseRound Then
				$sArrow = ChrW(0x25BC) ; ?
				$iColor = $g_iColorDown
			EndIf

			GUICtrlSetData($iLabelID, $sArrow)
			GUICtrlSetColor($iLabelID, $iColor)
		EndIf
	Next
EndFunc

; Formats a rounded number with thousands commas and fixed decimal places
Func _FormatStatValue($fVal, $iDec, $sSuffix)
	Local $sNum = StringFormat("%." & $iDec & "f", $fVal)
	; Insert commas into the integer part
	$sNum = StringRegExpReplace($sNum, "(\d)(?=(\d{3})+(?!\d))", "$1,")
	Return $sNum & $sSuffix
EndFunc

