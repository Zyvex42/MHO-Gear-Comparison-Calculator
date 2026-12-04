#RequireAdmin
#pragma compile(x64, true)
#pragma compile(Icon, "Zylli.ico")
#include <WinAPI.au3>
#include <WinAPIProc.au3>
#include <Misc.au3>
#include "MHO_GearCompare_v2_GUI.au3"
#include "MHO_GearCompare_v2_GCRead.au3"
	
Global $aStatsOld = 0	; equipped column
Global $aStatsRead = 0	; buffer for reading items and changes in hero stats
Global $g_aHoveredStats = 0 ; array for storing mouse-over item, arrays are assigned zero for handling cases when a comparison can't be made (not equippable, already equipped, etc)
Global $g_pLastHovered = 0 ;
Global $g_aComp1Stats = 0 ; array for storing compared item 1 or artifact 1
Global $g_aComp2Stats = 0 ; arrays for storing artifacts 2, 3, 4
Global $g_aComp3Stats = 0 ;
Global $g_aComp4Stats = 0 ;
Global $hPollTimer = TimerInit()
Global $iPollInterval = 150 
Global $g_iItemType  = 0 ; artifacts (1) and team-up gear (2) require additional logic
Global $bIsEquipped = False ; need to know if a mouse-over item is equipped
Global $g_bArtifactCacheDirty = True
Global $g_aCachedArtEntities[4] = [0, 0, 0, 0]


; single instance only to prevent excessive CPU use
If _Singleton("Zyllis_Gear_Comparison_Calc_Mutex", 1) = 0 Then
	MsgBox(0, "Already Running!", "Press Ctrl + Shift + Z to cycle transparency of other window.")
	Exit
EndIf


_guiCreate()
GUISetState(@SW_SHOWNORMAL)
WinSetOnTop($hGUI, "", 1)

While 1
    Switch GUIGetMsg()
        Case $GUI_EVENT_CLOSE
            ExitLoop
		Case $Checkbox_ph, $Checkbox_en, $Checkbox_me, $Checkbox_ml, $Checkbox_ra, $Checkbox_ar, $Checkbox_bi, $Checkbox_summon, $Checkbox_aspd
			_UpdateEquipped()
			_UpdateCompared()
		Case $Button_sm
			If $gui_scale > 0 Then
				$gui_scale -= 1
				_guiScale($g_aScales[$gui_scale])
				If $gui_scale = 0 Then
					GUICtrlSetState($Button_sm, $GUI_DISABLE)
				EndIf
				GUICtrlSetState($Button_lg, $GUI_ENABLE)
			EndIf
		Case $Button_lg
			If $gui_scale < UBound($g_aScales) - 1 Then
				$gui_scale += 1
				_guiScale($g_aScales[$gui_scale])
				If $gui_scale = UBound($g_aScales) - 1 Then
					GUICtrlSetState($Button_lg, $GUI_DISABLE)
				EndIf
				GUICtrlSetState($Button_sm, $GUI_ENABLE)
			EndIf
	EndSwitch
	
	; checks if stats changed and updates equipped column
    If TimerDiff($hPollTimer) >= $iPollInterval Then
        $hPollTimer = TimerInit()
		
		; Read character stats and update calculations and UI
        $aStatsRead = _GetCharacterStats()
        Switch @error
            Case 0 ; Success: Game detected and reading stats
				If Not (GUICtrlRead($Label_status) == "Comparing items:") Then
					GUICtrlSetData($Label_status, "Comparing items:")
				EndIf
				If _ArraysDiffer($aStatsOld, $aStatsRead) Then
					If IsArray($aStatsRead) and IsArray($aStatsOld) Then
						If $aStatsRead[$STAT_ID] <> $aStatsOld[$STAT_ID] Then  ;swapping heroes triggers artifact cache refresh
							$g_bArtifactCacheDirty = True
						EndIf
					EndIf
					$aStatsOld = $aStatsRead
					_UpdateEquipped()
					_UpdateCompared()
				EndIf
					

            Case 1 ; ProcessExists() = 0 (Game hasn't started yet or was closed)
                GUICtrlSetData($Label_status, "Game not detected...")
				If IsArray($aStatsOld) Then
					$aStatsOld = 0 ; Reset so UI refreshes immediately when game relaunches
					_UpdateEquipped()
					$artifactRead = False
					_UpdateCompared()
				EndIf

            Case 4, 5 ; Game is open, but on Login / Character Select / Loading Screen
                GUICtrlSetData($Label_status, "Loading screen")
                ; Keep previous stats on screen or clear them here depending on preference

            Case Else ; Handle open failed (e.g., not running as Admin)
                GUICtrlSetData($Label_status, "Error " & @error)
		EndSwitch
		
		If IsArray($aStatsOld) And $g_hProc <> 0 Then
			If $aStatsOld[$STAT_ID] <> 0 Then
				_ProcessMouseOver($g_hProc, $g_pExeBase, $aStatsOld[$STAT_ID])
			EndIf
		EndIf
		
		
    EndIf
WEnd

GUIDelete($hGUI)
Exit

Func _ArraysDiffer(ByRef $a1, ByRef $a2)
	If Not IsArray($a1) Or Not IsArray($a2) Then Return True
	Local $iLen = UBound($a1)
	If $iLen <> UBound($a2) Then Return True
	For $i = 0 To $iLen - 1
		If $a1[$i] <> $a2[$i] Then Return True
	Next
	Return False
EndFunc

Func _ProcessMouseOver($hProc, $pExeBase, $iHeroOwnerID)
	; Get pointer for hovered item
	; Pass $g_iItemType by reference so it gets populated automatically
	Local $pHovered = _GetHoveredItemEntity($hProc, $pExeBase, $g_iItemType)

	; Skip if hovering over the exact same item as the previous tick
	If $pHovered = $g_pLastHovered Then Return
	$g_pLastHovered = $pHovered

	; Case 1: Nothing valid under mouse, OR item is already equipped on Hero/Team-Up
	If $pHovered = 0 Or _IsItemEquipped($hProc, $pHovered) Then
		$g_iItemType = 0
		$g_aHoveredStats = 0
		$g_aComp1Stats = 0
		$g_aComp2Stats = 0
		$g_aComp3Stats = 0
		$g_aComp4Stats = 0
		_UpdateCompared() ; Sees non-arrays and calls _ClearColumn(1..4)
		Return
	EndIf

	; Populate Hovered Item Array
	Local $aTmpHov[$STAT_COUNT]
	_GetItemStats($hProc, $pHovered, $aTmpHov)
	$g_aHoveredStats = $aTmpHov

	; Case 2: Unequipped Artifact ($g_iItemType = 1) -> Populate all 4 equipped artifact arrays
	If $g_iItemType = 1 Then
		Local $aArts = _GetEquippedArtifactStats($iHeroOwnerID)
		If IsArray($aArts) Then
			$g_aComp1Stats = $aArts[0]
			$g_aComp2Stats = $aArts[1]
			$g_aComp3Stats = $aArts[2]
			$g_aComp4Stats = $aArts[3]
		Else
			Local $aZero[$STAT_COUNT]
			For $d = 0 To $STAT_COUNT - 1
				$aZero[$d] = 0
			Next
			$g_aComp1Stats = $aZero
			$g_aComp2Stats = $aZero
			$g_aComp3Stats = $aZero
			$g_aComp4Stats = $aZero
		EndIf

	; Case 3: Unequipped Hero Gear ($g_iItemType = 0) or Team-Up Gear ($g_iItemType = 2)
	Else
		Local $pComp = _GetComparedItemEntity($hProc, $pExeBase)
		Local $aTmpComp[$STAT_COUNT]
		_GetItemStats($hProc, $pComp, $aTmpComp) ; Safely fills with 0s if $pComp = 0

		$g_aComp1Stats = $aTmpComp
		$g_aComp2Stats = 0
		$g_aComp3Stats = 0
		$g_aComp4Stats = 0
	EndIf

	_UpdateCompared()
EndFunc

; updates equipped (current stats) column
Func _UpdateEquipped()
	If Not IsArray($aStatsOld) Then
		_ClearColumn(0)
		Return
	EndIf

	Local $aEquipped = _ComputeGuiRowArray($aStatsOld, 0)
	$aEquipped[$iR_NDAM] = 0 ; Old column has no DPS % comparison row
	_UpdateColumn(0, $aEquipped, $aEquipped)
EndFunc

; ==============================================================================
; Updates all 4 "New" comparison columns (Columns 1..4)
; ==============================================================================
Func _UpdateCompared()
	If Not IsArray($aStatsOld) Or Not IsArray($g_aHoveredStats) Then
		For $c = 1 To 4
			_ClearColumn($c)
		Next
		Return
	EndIf

	; Compute baseline Old GUI array & Old DPS (stored temporarily in index $iR_NDAM when $fOldDps = 0)
	Local $aOldGui = _ComputeGuiRowArray($aStatsOld, 0)
	Local $fOldDps = $aOldGui[$iR_NDAM]
	$aOldGui[$iR_NDAM] = 0

	Local $aCompSlots[4] = [$g_aComp1Stats, $g_aComp2Stats, $g_aComp3Stats, $g_aComp4Stats]

	For $iSlot = 0 To 3
		Local $iGuiCol = $iSlot + 1
		Local $aComp = $aCompSlots[$iSlot]

		If Not IsArray($aComp) Then
			_ClearColumn($iGuiCol)
			ContinueLoop
		EndIf

		Local $aAdjustedHero = _BuildAdjustedHeroStats($aStatsOld, $aComp, $g_aHoveredStats, $g_iItemType)
		Local $aNewGui = _ComputeGuiRowArray($aAdjustedHero, $fOldDps)
		_UpdateColumn($iGuiCol, $aNewGui, $aOldGui)
	Next
	
	If $g_iItemType = 1 Then
		GUICtrlSetData($label_new, "Artifact 1")
	Else
		GUICtrlSetData($label_new, "New")
	EndIf
	

EndFunc

; ==============================================================================
; Shared Formula Engine:
;   Takes a $STAT_COUNT array ($aS) and returns the 13-element GUI display array.
;   Also usable inside _UpdateEquipped() by calling _ComputeGuiRowArray($aStatsOld, 0)
;   and setting $aOldGui[$iR_NDAM] = 0 before calling _UpdateColumn(0, $aOldGui, $aOldGui).
; ==============================================================================
Func _ComputeGuiRowArray(ByRef $aS, $fOldDps = 0)
	Local $bPh   = BitAND(GUICtrlRead($Checkbox_ph), $GUI_CHECKED) ? 1 : 0
	Local $bEn   = BitAND(GUICtrlRead($Checkbox_en), $GUI_CHECKED) ? 1 : 0
	Local $bMe   = BitAND(GUICtrlRead($Checkbox_me), $GUI_CHECKED) ? 1 : 0
	Local $bMl   = BitAND(GUICtrlRead($Checkbox_ml), $GUI_CHECKED) ? 1 : 0
	Local $bRa   = BitAND(GUICtrlRead($Checkbox_ra), $GUI_CHECKED) ? 1 : 0
	Local $bAr   = BitAND(GUICtrlRead($Checkbox_ar), $GUI_CHECKED) ? 1 : 0
	Local $bBi   = BitAND(GUICtrlRead($Checkbox_bi), $GUI_CHECKED) ? 1 : 0
	Local $bSum  = BitAND(GUICtrlRead($Checkbox_summon), $GUI_CHECKED) ? 1 : 0
	Local $bAspd = Not BitAND(GUICtrlRead($Checkbox_aspd), $GUI_CHECKED) ? 1 : 0

	Local $fLvl = ($aS[$STAT_LVL] > 0) ? $aS[$STAT_LVL] : 60

	; 1. Survival / Mitigation / EHP
	Local $fDef = ($aS[$STAT_DEF_ALL] + (($aS[$STAT_DEF_PH] + $aS[$STAT_DEF_EN] + $aS[$STAT_DEF_ME]) / 3)) * (1 + $aS[$STAT_DEF_BON])
	Local $fDefDr = (0.4 * $fDef) / ($fDef + (200 * $fLvl))

	Local $fBlk = $aS[$STAT_BLK_ALL] * (1 + $aS[$STAT_BLK_BON])
	Local $fBlkDr = $aS[$STAT_BLK_ADD] + ((0.9 * $fBlk) / ($fBlk + (250 * $fLvl)))

	Local $fDod = $aS[$STAT_DOD_ALL] * (1 + $aS[$STAT_DOD_BON])
	Local $fDodDr = $aS[$STAT_DOD_ADD] + ((0.45 * $fDod) / ($fDod + (250 * $fLvl)))

	; Total mitigation: $STAT_BLK_DR (PropID 159) adds on top of the 20% base deflected reduction
	Local $fBlkMitRatio = 0.2 - $aS[$STAT_BLK_DR]
	Local $fDr = $fDefDr + ($fBlkMitRatio * $fBlkDr) + (0.4 * $fDodDr) + $aS[$STAT_DEF_DR]
	If $fDr > 0.9 Then $fDr = 0.9
	$fDr = 1 - ((1 - $fDr) * (1 - $fDodDr) * (1 - (0.5 * $fBlkDr)))

	Local $fEhp = ($fDr < 1) ? ($aS[$STAT_HP_MAX] / (1 - $fDr)) : $aS[$STAT_HP_MAX]

	; 2. Base Damage (includes $STAT_DR_ALL from items + Summon checkbox toggle)
	Local $fBase = ( _
		($bPh * $aS[$STAT_DR_PH]) + ($bEn * $aS[$STAT_DR_EN]) + ($bMe * $aS[$STAT_DR_ME]) + _
		($bMl * $aS[$STAT_DR_ML]) + ($bRa * $aS[$STAT_DR_RA]) + ($bAr * $aS[$STAT_DR_AR]) + _
		($bSum * $aS[$STAT_SUM_DR]) + $aS[$STAT_DR_BOS]) / 4000

	$fBase += $aS[$STAT_BD_ALL] + $aS[$STAT_BD_BOS] + ($bSum * $aS[$STAT_SUM_BAS]) + _
		($bPh * $aS[$STAT_BD_PH]) + ($bEn * $aS[$STAT_BD_EN]) + ($bMe * $aS[$STAT_BD_ME]) + _
		($bMl * $aS[$STAT_BD_ML]) + ($bRa * $aS[$STAT_BD_RA]) + ($bAr * $aS[$STAT_BD_AR])

	; 3. Attack Speed
	Local $fAs = 0.40 * (1 - Exp(-3 * ($aS[$STAT_AS_ALL] + _
		($bPh * $aS[$STAT_AS_PH]) + ($bEn * $aS[$STAT_AS_EN]) + ($bMe * $aS[$STAT_AS_ME]) + _
		($bMl * $aS[$STAT_AS_ML]) + ($bRa * $aS[$STAT_AS_RA]))))

	; 4. Crit & Brutal
	Local $fCc = ($aS[$STAT_CR_ALL] + ($bPh * $aS[$STAT_CR_PH]) + ($bEn * $aS[$STAT_CR_EN]) + _
		($bMe * $aS[$STAT_CR_ME]) + ($bMl * $aS[$STAT_CR_ML]) + ($bRa * $aS[$STAT_CR_RA]) + ($bAr * $aS[$STAT_CR_AR])) * _
		(1 + $aS[$STAT_CB_SYN] + ($bPh * $aS[$STAT_CB_PH]) + ($bEn * $aS[$STAT_CB_EN]) + ($bMe * $aS[$STAT_CB_ME]))
	$fCc = ((0.89 * $fCc) / ($fCc + (80 * $fLvl))) + 0.1 + $aS[$STAT_CB_ADD]

	Local $fCd = ($aS[$STAT_CD_ALL] / 8000) + $aS[$STAT_CD_BAS]

	Local $fSc = (((0.89 * $aS[$STAT_SC_ALL]) / ($aS[$STAT_SC_ALL] + (80 * $fLvl))) + $aS[$STAT_SC_BON]) * (1 - $bBi)
	Local $fSd = (($aS[$STAT_SD_ALL] / 8000) + $aS[$STAT_SD_BON] + $fCd) * (1 - $bBi)

	Local $fCcReal = $fCc * (1 - $fSc)
	Local $fScReal = $fCc * $fSc
	Local $fNonCritReal = 1 - $fCc

	; 5. Overall Effective DPS Multiplier (for Row 6 % change)
	Local $fCritMult = ($fNonCritReal * 1) + ($fCcReal * $fCd) + ($fScReal * $fSd)
	Local $fAsMult = $bAspd ? (1 + $fAs) : 1
	Local $fDps = (1 + $fBase) * $fCritMult * $fAsMult
	Local $fDpsPctChange = ($fOldDps > 0) ? (($fDps - $fOldDps) / $fOldDps) : $fDps

	Local $aOut[$g_iRowCount] = [ _
		$aS[$STAT_HP_MAX], $fDef, $fBlk, $fDod, $fDr, $fEhp, _
		$fDpsPctChange, $fBase, $fAs, $fCcReal, $fCd, $fScReal, $fSd]
	Return $aOut
EndFunc

; ==============================================================================
; Builds a modified $STAT_COUNT array: $aBaseHero - $aCompItem + $aNewItem
; ==============================================================================
Func _BuildAdjustedHeroStats(ByRef $aBaseHero, ByRef $aCompItem, ByRef $aNewItem, $iItemType)
	Local $aMod = $aBaseHero
	Local $fLvl = ($aBaseHero[$STAT_LVL] > 0) ? $aBaseHero[$STAT_LVL] : 60

	; 1. Direct stat deltas (skip non-additive hero fields & DR_ALL which is folded into BD_ALL below)
	For $i = $STAT_DEF_ALL To $STAT_SD_ADD
		If $i = $STAT_CD_BAS Or $i = $STAT_SD_BON Or $i = $STAT_DR_ALL Then ContinueLoop
		; On Team-Up gear ($iItemType = 2), skip top-line Team-Up-only stats
		If $iItemType = 2 And ($i = $STAT_BD_ALL Or $i = $STAT_CB_ADD Or $i = $STAT_DEF_DR) Then ContinueLoop
		$aMod[$i] += ($aNewItem[$i] - $aCompItem[$i])
	Next

	; Summon stats
	$aMod[$STAT_SUM_DR]  += ($aNewItem[$STAT_SUM_DR]  - $aCompItem[$STAT_SUM_DR])
	$aMod[$STAT_SUM_BAS] += ($aNewItem[$STAT_SUM_BAS] - $aCompItem[$STAT_SUM_BAS])

	; 2. Primary Attribute Deltas ($STAT_DUR..$STAT_ALL)
	Local $dAll = $aNewItem[$STAT_ALL] - $aCompItem[$STAT_ALL]
	Local $dDur = ($aNewItem[$STAT_DUR] - $aCompItem[$STAT_DUR]) + $dAll
	Local $dStr = ($aNewItem[$STAT_STR] - $aCompItem[$STAT_STR]) + $dAll
	Local $dFig = ($aNewItem[$STAT_FIG] - $aCompItem[$STAT_FIG]) + $dAll
	Local $dSpd = ($aNewItem[$STAT_SPD] - $aCompItem[$STAT_SPD]) + $dAll
	Local $dEne = ($aNewItem[$STAT_ENE] - $aCompItem[$STAT_ENE]) + $dAll
	Local $dInt = ($aNewItem[$STAT_INT] - $aCompItem[$STAT_INT]) + $dAll

	; Base damage scaling from primary attributes
	$aMod[$STAT_BD_ALL] += ($dDur * $aBaseHero[$STAT_DUR_BD]) + ($dStr * $aBaseHero[$STAT_STR_BD]) + _
		($dFig * $aBaseHero[$STAT_FIG_BD]) + ($dSpd * $aBaseHero[$STAT_SPD_BD]) + _
		($dEne * $aBaseHero[$STAT_ENE_BD]) + ($dInt * $aBaseHero[$STAT_INT_BD]) + _
		(($dDur + $dStr + $dFig + $dSpd + $dEne + $dInt) * $aBaseHero[$STAT_ALL_BD])

	; Fold item flat Damage Rating (Prop 308) delta directly into BD_ALL
	$aMod[$STAT_BD_ALL] += ($aNewItem[$STAT_DR_ALL] - $aCompItem[$STAT_DR_ALL]) / 4000

	; Secondary effects from primary attributes:
	;   Durability: +1% defense rating (341) and Level * Durability max health
	$aMod[$STAT_DEF_BON] += ($dDur * 0.01)
	$aMod[$STAT_HP_MAX]  += ($aNewItem[$STAT_HP_BON] - $aCompItem[$STAT_HP_BON]) + ($dDur * $fLvl)

	;   Strength: +1% deflect rating (161) and +0.1% deflected attack damage reduction (159)
	$aMod[$STAT_BLK_BON] += ($dStr * 0.01)
	$aMod[$STAT_BLK_DR]  -= ($dStr * 0.001)

	;   Fighting: +0.5% crit rating multiplier (229)
	$aMod[$STAT_CB_SYN]  += ($dFig * 0.005)

	;   Speed: +1% dodge rating multiplier (365)
	$aMod[$STAT_DOD_BON] += ($dSpd * 0.01)

	;   Intelligence: INT * Level added to crit damage rating (226)
	$aMod[$STAT_CD_ALL]  += ($dInt * $fLvl)

	Return $aMod
EndFunc


