#include-once
#include <WinAPI.au3>
#include <WinAPIProc.au3>
#include <StaticConstants.au3>

Global Const $g_sProcessName = "MarvelHeroesOmega.exe"
Global Const $g_iInvMgrOffset = 0x02C4C660
Global $g_iBaseOffset  = 0x02C25220 
Global $g_aOffsets[5]  = [0x744, 0x734, 0x248, 0x8, 0xE0]
Global $g_hProc = 0, $g_pExeBase = 0, $g_iLastPID = 0

; Each Enum slot: [PropID, "int64" | "sub_int64" | "hybrid_int64" | "float" | "sub_float" | "hybrid_float" , SubKey (0 if none)]
Enum $STAT_HP_MAX, $STAT_LVL, $STAT_HP_BON, _
	$STAT_DEF_ALL, $STAT_DEF_PH, $STAT_DEF_EN, $STAT_DEF_ME, $STAT_DEF_BON, $STAT_DEF_DR, _  ; defense stats
	$STAT_BLK_ALL, $STAT_BLK_BON, $STAT_BLK_ADD, $STAT_BLK_DR, _ ; block - called deflect in client interface
	$STAT_DOD_ALL, $STAT_DOD_BON, $STAT_DOD_ADD, _ ; dodge
	$STAT_AS_ALL, $STAT_AS_PH, $STAT_AS_EN, $STAT_AS_ME, $STAT_AS_ML, $STAT_AS_RA, _ ; attack speed
	$STAT_DR_PH, $STAT_DR_EN, $STAT_DR_ME, $STAT_DR_ML, $STAT_DR_RA, $STAT_DR_AR, $STAT_DR_BOS, _  ; damage rating
	$STAT_BD_ALL, $STAT_BD_PH, $STAT_BD_EN, $STAT_BD_ME, $STAT_BD_ML, $STAT_BD_RA, $STAT_BD_AR, $STAT_BD_BOS, $STAT_DR_ALL, _ ; base damage
	$STAT_CR_ALL, $STAT_CR_PH, $STAT_CR_EN, $STAT_CR_ME, $STAT_CR_ML, $STAT_CR_RA, $STAT_CR_AR, _ ; crit rating
	$STAT_CB_ADD, $STAT_CB_SYN, $STAT_CB_PH, $STAT_CB_EN, $STAT_CB_ME, _ ; crit rating percent bonuses
	$STAT_CD_ALL, $STAT_CD_BAS, _ ; crit damage
	$STAT_SC_ALL, $STAT_SC_BON, _ ; super crit - called brutal in client interface
	$STAT_SD_ALL, $STAT_SD_BON, $STAT_SD_ADD, _ ; brutal damage and bonuses	
	$STAT_DUR_BD, $STAT_STR_BD, $STAT_FIG_BD, $STAT_SPD_BD, $STAT_ENE_BD, $STAT_INT_BD, $STAT_ALL_BD, _
	$STAT_DUR, $STAT_STR, $STAT_FIG, $STAT_SPD, $STAT_ENE, $STAT_INT, $STAT_ALL, _ ; hero stats on gear only
	$STAT_SUM_DR, $STAT_SUM_BAS, _ ; summon damage
	$STAT_ID, _ ; hero ID
	$STAT_COUNT
		
; Each Enum slot: [PropID, "int64" | "sub_int64" | "hybrid_int64" | "float" | "sub_float" | "hybrid_float" , SubKey (0 if none)]
Global $g_aStatDefs[$STAT_COUNT][3] = [ _
	[481, "int64", 0], _	 						; HP_MAX
	[196, "int64", 0], _							; LVL character level
	[474, "int64", 0], _							; health bonus on items
	[340, "sub_float", 0x2A900000], _		; DEF_ALL rating before bonuses
	[340, "hybrid_float", 0x26A00000], _ 	; DEF_PH physical
	[340, "sub_float", 0x2A840000], _ 		; DEF_EN energy
	[340, "sub_float", 0x2A880000], _ 		; DEF_ME mental
	[341, "sub_float", 0x2AB00000], _ 		; DEF_BON percent bonus to defense
	[323, "float", 0], _								; DEF_DR damage reduction from gear
	[160, "float", 0], _ 							; BLK_ALL deflect rating
	[161, "float", 0], _ 							; BLK_BON deflect rating multiplier
	[156, "float", 0], _								; BLK_ADD deflect chance additive
	[159, "float", 0], _								; BLK_DR deflected attacks extra damage reduction
	[364, "float", 0], _								; DOD_ALL dodge rating
	[365, "float", 0], _								; DOD_BON dodge rating multiplier
	[362, "float", 0], _								; DOD_ADD dodge chance additive
	[182, "float", 0], _								; AS_ALL attack speed before diminishing returns
	[183, "hybrid_float", 0x16EC3400], _	; AS_PH physical attack speed
	[183, "sub_float", 0x16E86400], _		; AS_EN energy
	[183, "sub_float", 0x16E0CC00], _		; AS_ME mental
	[183, "sub_float", 0x16EF2C00], _		; AS_ML melee
	[183, "sub_float", 0x16E65C00], _		; AS_RA range
	[309, "hybrid_float", 0x26A00000], _  ; DR_PH physical damage rating
	[309, "sub_float", 0x26A40000], _  	; DR_EN energy
	[309, "sub_float", 0x26A80000], _  	; DR_ME mental
	[309, "sub_float", 0x276F2C00], _ 		; DR_ML melee
	[309, "sub_float", 0x27665C00], _		; DR_RA range
	[309, "sub_float", 0x276A2400], _	  	; DR_AR area
	[319, "float", 0], _  							; DR_BOS boss
	[283, "float", 0], _								; BD_ALL base damage - includes bonus from damage rating and character stats (STR, INT, DUR, etc)
	[284, "hybrid_float", 0x23800000], _	; BD_PH physical
	[284, "sub_float", 0x23840000], _  	; BD_EN energy
	[284, "sub_float", 0x23880000], _  	; BD_ME mental
	[288, "sub_float", 0x240F2C00], _		; BD_ML melee
	[288, "sub_float", 0x24065C00], _		; BD_RA range
	[288, "sub_float", 0x240A2400], _		; BD_AR area
	[290, "float", 0], _								; BD_BOS boss
	[308, "float", 0], _								; DR_ALL damage rating on items
	[228, "float", 0], _								; CR_ALL crit rating
	[230, "hybrid_float", 0x1CCC3400], _	; CR_PH physical
	[230, "sub_float", 0x1CC86400], _		; CR_EN energy
	[230, "sub_float", 0x1CC0CC00], _		; CR_ME mental
	[230, "sub_float", 0x1CCF2C00], _		; CR_ML melee
	[230, "sub_float", 0x1CC65C00], _		; CR_RA range
	[230, "sub_float", 0x1CCA2400], _		; CR_AR area
	[223, "float", 0], _								; CB_ADD additive crit chance bonuses including mind gem
	[229, "float", 0], _								; CB_SYN synergy crit rating multipliers
	[231, "hybrid_float", 0x1CEC3400], _	; CB_PH physical crit rating multipliers
	[231, "sub_float", 0x1CE86400], _		; CB_EN energy
	[231, "sub_float", 0x1CE0CC00], _		; CB_ME mental
	[226, "float", 0], _								; CD_ALL crit damage rating
	[225, "float", 0], _								; CD_BAS base crit base damage - includes infinity 
	[921, "float", 0], _								; SC_ALL brutal strike rating
	[916, "float", 0], _								; SC_BON brutal strike chance additive bonus
	[919, "float", 0], _								; SD_ALL brutal damage rating
	[918, "float", 0], _								; SD_BON brutal damage base bonus - includes infinity
	[923, "float", 0], _								; SD_ADD additive brutal damage percent
	[875, "float", 0], _								; $STAT_DUR_BD durability modifier to base damage
	[890, "float", 0], _								; strength
	[881, "float", 0], _								; fighting
	[887, "float", 0], _								; speed
	[878, "float", 0], _								; energy
	[884, "float", 0], _								; intelligence
	[872, "float", 0], _								; all (rogue/tasky)
	[876, "int64", 0], _							; $STAT_DUR durability on items
	[891, "int64", 0], _							; strength
	[882, "int64", 0], _							; fighting
	[888, "int64", 0], _							; speed
	[879, "int64", 0], _							; energy
	[885, "int64", 0], _							; intelligence
	[873, "int64", 0], _							; bonus to all stats
	[315, "sub_float", 0x27684000], _ 		; summon damage rating
	[712, "float", 0], _								; summon percent damage
	[970, "int64", 0] _								; ID = active hero id number needed for reading inventory
]

; =========================================================================
; Reads player avatar stats
; =========================================================================
Func _GetCharacterStats()
	Local $iPID = ProcessExists($g_sProcessName)
	If Not $iPID Then
		If $g_hProc <> 0 Then
			_WinAPI_CloseHandle($g_hProc)
			$g_hProc = 0
			$g_pExeBase = 0
			$g_iLastPID = 0
		EndIf
		Return SetError(1, 0, 0)
	EndIf

	If $iPID <> $g_iLastPID Or $g_hProc = 0 Then
		If $g_hProc <> 0 Then _WinAPI_CloseHandle($g_hProc)
		$g_hProc = _WinAPI_OpenProcess(0x0410, False, $iPID)
		If Not $g_hProc Then Return SetError(2, 0, 0)

		Local $aModules = _WinAPI_EnumProcessModules($iPID)
		If @error Or UBound($aModules) < 2 Then Return SetError(3, 0, 0)
		Local $iRow = 1, $iCol = 0
		$g_pExeBase = Number($aModules[$iRow][$iCol])
		$g_iLastPID = $iPID
	EndIf

	Local $pCurrent = _ReadUint64($g_hProc, $g_pExeBase + $g_iBaseOffset)
	Local $iLastIdx = UBound($g_aOffsets) - 1
	For $i = 0 To $iLastIdx - 1
		If $pCurrent = 0 Then Return SetError(4, 0, 0)
		$pCurrent = _ReadUint64($g_hProc, $pCurrent + $g_aOffsets[$i])
	Next

	Local $pRBX = ($pCurrent = 0) ? 0 : ($pCurrent + $g_aOffsets[$iLastIdx])
	If $pRBX = 0 Then Return SetError(4, 0, 0)

	Local $aStats[$STAT_COUNT]
	For $d = 0 To $STAT_COUNT - 1
		$aStats[$d] = 0
	Next

	Local $bOk2 = _ParseBucketRange($g_hProc, _ReadUint64($g_hProc, $pRBX - 0x48), _ReadUint64($g_hProc, $pRBX - 0x40), $aStats)
	Local $bOk1 = _ParseBucketRange($g_hProc, _ReadUint64($g_hProc, $pRBX + 0x08), _ReadUint64($g_hProc, $pRBX + 0x10), $aStats)

	If Not $bOk1 And Not $bOk2 Then Return SetError(5, 0, 0)
	Return $aStats
EndFunc

; Always returns the item currently under the mouse cursor (or 0 if invalid/non-equipment)
Func _GetHoveredItemEntity($hProc, $pExeBase, ByRef $iOutItemType)
	$iOutItemType = -1
	Local $pTooltip = _GetTooltipStructPtr($hProc, $pExeBase)
	If $pTooltip = 0 Then Return 0

	Local $p80 = _ReadUint64($hProc, $pTooltip + 0x80)
	Local $pHoveredEntity = ($p80 <> 0) ? $p80 : _ReadUint64($hProc, $pTooltip + 0x58)

	If $pHoveredEntity <= 0x10000 Or $pHoveredEntity > 0x00007FFFFFFFFFFF Then Return 0

	; Capture 0, 1, or 2 directly into $iOutItemType instead of discarding it
	$iOutItemType = _GetEquippableItemType($hProc, $pHoveredEntity)
	If $iOutItemType = -1 Then Return 0

	Return $pHoveredEntity
EndFunc

; Returns the equipped comparison item ONLY when a side-by-side comparison is active (otherwise 0)
Func _GetComparedItemEntity($hProc, $pExeBase)
	Local $pTooltip = _GetTooltipStructPtr($hProc, $pExeBase)
	If $pTooltip = 0 Then Return 0

	; A comparison only exists when +0x80 (hovered) is non-zero AND +0x58 (equipped) is non-zero
	Local $p80 = _ReadUint64($hProc, $pTooltip + 0x80)
	If $p80 <= 0x10000 Or $p80 > 0x00007FFFFFFFFFFF Then Return 0

	Local $pComparedEntity = _ReadUint64($hProc, $pTooltip + 0x58)
	If $pComparedEntity <= 0x10000 Or $pComparedEntity > 0x00007FFFFFFFFFFF Then Return 0
	If _GetEquippableItemType($hProc, $pComparedEntity) = -1 Then Return 0

	Return $pComparedEntity
EndFunc

; populates array with item stats
Func _GetItemStats($hProc, $pEntity, ByRef $aOutStats)
	For $d = 0 To $STAT_COUNT - 1
		$aOutStats[$d] = 0
	Next

	If $pEntity <= 0x10000 Or $pEntity > 0x00007FFFFFFFFFFF Then Return False

	Local $pAggStart = _ReadUint64($hProc, $pEntity + 0xE8)
	Local $pAggEnd   = _ReadUint64($hProc, $pEntity + 0xF0)
	Return _ParseBucketRange($hProc, $pAggStart, $pAggEnd, $aOutStats)
EndFunc

; returns the item location - 0 if equipped on hero, 1 if equipped on team-up, 2 for all other locations
; comparing an equipped item against itself doesn't make sense.
Func _ItemEquipped($hProc, $pExeBase, $pEntity)
	Local $pContainer = _ReadUint64($hProc, $pEntity + 0x318)
	If $pContainer <= 0x10000 Or $pContainer > 0x00007FFFFFFFFFFF Then Return "Unknown"

	Local $iProtoGUID = _ReadUint64($hProc, $pContainer + 0x10)
	Local $iSlotIdx = _ReadUint32($hProc, $pEntity + 0x320)

	Switch Hex($iProtoGUID, 16)
		Case "BC31D04912770EE9" ; Main Inventory (10 slots per row)
			Local $iRow = Int($iSlotIdx / 10) + 1
			Local $iCol = Mod($iSlotIdx, 10) + 1
			Return StringFormat("Main Inventory | Slot %d (Row %d, Col %d)", $iSlotIdx, $iRow, $iCol)

		Case "4339D2F873B02A18" ; S.T.A.S.H. Tab (6 slots per row)
			Local $iTargetTabGUID = _ReadUint64($hProc, $pContainer + 0x08)
			Local $sTabName = _GetStashTabNameByGUID($hProc, $pExeBase, $iTargetTabGUID)
			Local $iRow = Int($iSlotIdx / 6) + 1
			Local $iCol = Mod($iSlotIdx, 6) + 1
			Return StringFormat("Stash (%s) | Slot %d (Row %d, Col %d)", $sTabName, $iSlotIdx, $iRow, $iCol)

		Case "32406B5CB8EC1FA5" ; Equipped on Hero
			Local $iHeroOwner = _ReadUint32($hProc, $pEntity + 0x310)
			Local $artSlot = _GetEquippedArtifactSlotNum($hProc, $pEntity)
			Return "Equipped (HeroOwner: " & $iHeroOwner & ")  Slot: " & $artSlot

		Case Else
			Return StringFormat("Other Container (0x%s) | Slot %d", Hex($iProtoGUID, 16), $iSlotIdx)
	EndSwitch
EndFunc

; =========================================================================
; Helper Functions
; =========================================================================
Func _ParseBucketRange($hProc, $pBegin, $pEnd, ByRef $aStats)
    Local $iByteSize = $pEnd - $pBegin
    If $iByteSize <= 0 Or $iByteSize > 65536 Then Return False

    Local $tRawBuffer = DllStructCreate("byte[" & $iByteSize & "]")
    Local $pRawBuffer = DllStructGetPtr($tRawBuffer)
    Local $iBytesRead = 0
    If Not _WinAPI_ReadProcessMemory($hProc, $pBegin, $pRawBuffer, $iByteSize, $iBytesRead) Or $iBytesRead <> $iByteSize Then
        Return False
    EndIf

    Local $iColID = 0, $iColType = 1, $iColSub = 2
    Local $iBuckets = Int($iByteSize / 12)

    For $i = 0 To $iBuckets - 1
        Local $pBucket = $pRawBuffer + ($i * 12)
        Local $tHeader = DllStructCreate("ushort", $pBucket + 0x02)
        Local $iPropID = BitAND(DllStructGetData($tHeader, 1), 0x7FF)
        If $iPropID = 0x7FF Then ContinueLoop

        For $d = 0 To $STAT_COUNT - 1
            If $iPropID = $g_aStatDefs[$d][$iColID] Then
                Switch $g_aStatDefs[$d][$iColType]
                    Case "sub_float"
                        Local $tPtr = DllStructCreate("uint64", $pBucket + 0x04)
                        $aStats[$d] = _ReadCompoundSubKey($hProc, DllStructGetData($tPtr, 1), $g_aStatDefs[$d][$iColSub])

                    Case "hybrid_float"
                        Local $tRaw64 = DllStructCreate("uint64", $pBucket + 0x04)
                        Local $iVal64 = DllStructGetData($tRaw64, 1)
                        If $iVal64 > 0x10000000000 And $iVal64 < 0x7FFFFFFFFFFF Then
                            $aStats[$d] = _ReadCompoundSubKey($hProc, $iVal64, $g_aStatDefs[$d][$iColSub])
                        Else
                            Local $tDirectFlt = DllStructCreate("float", $pBucket + 0x04)
                            $aStats[$d] = DllStructGetData($tDirectFlt, 1)
                        EndIf

                    Case Else ; "int64" or "float"
                        Local $tVal = DllStructCreate($g_aStatDefs[$d][$iColType], $pBucket + 0x04)
                        $aStats[$d] = DllStructGetData($tVal, 1)
                EndSwitch
            EndIf
        Next
    Next

    Return True
EndFunc

Func _ReadCompoundSubKey($hProc, $pSubStruct, $iTargetSubKey)
    If $pSubStruct <= 0x10000000000 Or $pSubStruct >= 0x7FFFFFFFFFFF Then Return 0

    Local $tCount = DllStructCreate("ushort")
    Local $iRead = 0
    If Not _WinAPI_ReadProcessMemory($hProc, $pSubStruct + 0x02, DllStructGetPtr($tCount), 2, $iRead) Or $iRead <> 2 Then Return 0
    Local $iCount = DllStructGetData($tCount, 1)
    If $iCount = 0 Or $iCount > 32 Then Return 0

    Local $iBytes = $iCount * 16
    Local $tBuf = DllStructCreate("byte[" & $iBytes & "]")
    Local $pBuf = DllStructGetPtr($tBuf)
    If Not _WinAPI_ReadProcessMemory($hProc, $pSubStruct + 0x08, $pBuf, $iBytes, $iRead) Or $iRead <> $iBytes Then Return 0

    For $i = 0 To $iCount - 1
        Local $pEntry = $pBuf + ($i * 16)
        Local $tKey = DllStructCreate("uint", $pEntry + 0x00)
        If DllStructGetData($tKey, 1) = $iTargetSubKey Then
            Local $tVal = DllStructCreate("float", $pEntry + 0x04)
            Return DllStructGetData($tVal, 1)
        EndIf
    Next

    Return 0
EndFunc

Func _StatsChanged($aOld, $aNew)
    If Not IsArray($aOld) Or Not IsArray($aNew) Then Return True
    For $i = 0 To $STAT_COUNT - 1
        If $aOld[$i] <> $aNew[$i] Then 
			Return True
		EndIf
    Next
    Return False
EndFunc

Func _ReadUint64($hProc, $pAddr)
    Local $tBuf = DllStructCreate("uint64")
    Local $iRead = 0
    If Not _WinAPI_ReadProcessMemory($hProc, $pAddr, DllStructGetPtr($tBuf), 8, $iRead) Or $iRead <> 8 Then Return 0
    Return DllStructGetData($tBuf, 1)
EndFunc

Func _ReadUint32($hProc, $pAddress)
	If $pAddress <= 0 Then Return 0
	Local $tBuf = DllStructCreate("uint")
	Local $iRead = 0
	_WinAPI_ReadProcessMemory($hProc, $pAddress, DllStructGetPtr($tBuf), 4, $iRead)
	If @error Or $iRead <> 4 Then Return 0
	Return DllStructGetData($tBuf, 1)
EndFunc


; Resolves the active TooltipStruct pointer ($pPtr)
Func _GetTooltipStructPtr($hProc, $pExeBase)
	Local $pPtr = _ReadUint64($hProc, $pExeBase + $g_iInvMgrOffset)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0x88)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0xA8)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0xF8)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0x20)
	If $pPtr <= 0x10000 Or $pPtr > 0x00007FFFFFFFFFFF Then Return 0

	Return $pPtr
EndFunc

; Fast numeric check for Hero Equipped (0x32406B5CB8EC1FA5) or Team-Up Equipped (0xF121D1B1602E21CE)
Func _IsItemEquipped($hProc, $pEntity)
	Local $pContainer = _ReadUint64($hProc, $pEntity + 0x318)
	If $pContainer <= 0x10000 Or $pContainer > 0x00007FFFFFFFFFFF Then Return False

	Local $iProtoGUID = _ReadUint64($hProc, $pContainer + 0x10)
	If $iProtoGUID = 0x32406B5CB8EC1FA5 Or $iProtoGUID = 0xF121D1B1602E21CE Then Return True

	Return False
EndFunc

; Fast check for artifact or team-up gear
; ==============================================================================
; Resolves an entity's equippable category directly in one pass:
;   -1 = Not equippable / skip (Flourish, Costume, Avatar, consumables, unknown)
;    0 = Standard Hero Gear (Armor 1-5, Ring, Medallion, Relic, Uru, Leg, Cat, Insig, Pet)
;    1 = Artifact
;    2 = Team-Up Gear (Communicator, Defense Screen, Unit Tracker, Biometrics)
; ==============================================================================
Func _GetEquippableItemType($hProc, $pEntity)
	Local $iType = -1

	; 1. Check active container tags first (resolves immediately for equipped items)
	Local $sContainerTags = _GetItemTags($hProc, $pEntity)
	If $sContainerTags <> "" Then
		Local $aParts = StringSplit($sContainerTags, "|", 2)
		For $sTag In $aParts
			If $sTag = "" Then ContinueLoop
			$iType = _TagStringToType($sTag)
			If $iType <> -1 Then Return $iType
		Next
	EndIf

	; 2. Read the item's intrinsic Prototype TagSet at $pEntity + 0x348 -> +0x20
	Local $pProto = _ReadUint64($hProc, $pEntity + 0x348)
	If $pProto <= 0x10000 Or $pProto >= 0x00007FFFFFFFFFFF Then Return -1

	Local $pTagSet = _ReadUint64($hProc, $pProto + 0x20)
	If $pTagSet <= 0x10000 Or $pTagSet >= 0x00007FFFFFFFFFFF Then Return -1

	; Check primary inline TagGUID at +0x08
	$iType = _TagStringToType(Hex(_ReadUint64($hProc, $pTagSet + 0x08), 16))
	If $iType <> -1 Then Return $iType

	; Check multi-tag overflow object at +0x10 -> +0x00
	Local $pOverflow = _ReadUint64($hProc, $pTagSet + 0x10)
	If $pOverflow <= 0x10000 Or $pOverflow >= 0x00007FFFFFFFFFFF Then Return -1

	Local $pSub0 = _ReadUint64($hProc, $pOverflow + 0x00)
	If $pSub0 <= 0x10000 Or $pSub0 >= 0x00007FFFFFFFFFFF Then Return -1

	; Check overflow primary tag at +0x18 (Flourish & Costume explicitly return -1)
	Local $sSub18 = Hex(_ReadUint64($hProc, $pSub0 + 0x18), 16)
	If $sSub18 = "6C5DCF5F62C22742" Or $sSub18 = "958700763A330FD0" Then Return -1
	$iType = _TagStringToType($sSub18)
	If $iType <> -1 Then Return $iType

	; Check overflow extra tag array at +0x50 (count at +0x58)
	Local $pExtraArr = _ReadUint64($hProc, $pSub0 + 0x50)
	Local $iExtraCnt = _ReadUint32($hProc, $pSub0 + 0x58)
	If $pExtraArr > 0x10000 And $pExtraArr < 0x00007FFFFFFFFFFF And $iExtraCnt > 0 And $iExtraCnt <= 16 Then
		For $i = 0 To $iExtraCnt - 1
			Local $iElem = _ReadUint64($hProc, $pExtraArr + ($i * 8))
			$iType = _TagStringToType(Hex($iElem, 16))
			If $iType <> -1 Then Return $iType

			; Fallback for pointer-wrapped GameplayTag entries (e.g., Medallion)
			If $iElem > 0x10000 And $iElem < 0x00007FFFFFFFFFFF Then
				$iType = _TagStringToType(Hex(_ReadUint64($hProc, $iElem + 0x10), 16))
				If $iType <> -1 Then Return $iType
				$iType = _TagStringToType(Hex(_ReadUint64($hProc, $iElem + 0x18), 16))
				If $iType <> -1 Then Return $iType
			EndIf
		Next
	EndIf

	Return -1
EndFunc

Func _TagStringToType($sHexTag)
	Switch $sHexTag
		Case "16914FAA56F8106C" ; Artifact
			Return 1

		Case "F668648C975A16F0", "6F8A028D976516F1", "AE04DD4D977016F2", "873FC8CE977B16F3", "09FA8BF5673E10CC" ; Team-Up Gear
			Return 2

		Case "9482C003B2901788", "1BA0701B363B0F92", _ ; Armor Slot 1
			 "C7189B87B2A11789", "8242161A36460F93", _ ; Armor Slot 2
			 "40BE50C4B2B2178A", "43CCC9DA36510F94", _ ; Armor Slot 3
			 "602C2C8FB2C3178B", "6AF7DC59365C0F95", _ ; Armor Slot 4
			 "E78AE7CCB2D4178C", "AB79039936670F96", _ ; Armor Slot 5
			 "F9802B116A591105", "BAFAFA7CF7E90DD6", "728FCAA5F99D0DEE", "31B2C2531BE914E1", "DD8617FED486134A", _ ; Ring, Medallion, Relic, Uru, Legendary
			 "2BD5CC0E736C1A9C", "7FB31DE657F41074", "90FB316BFB4E0E11" ; Catalyst, Insignia, Pet
			Return 0

		Case Else
			Return -1
	EndSwitch
EndFunc

Func _GetItemTags($hProc, $pEntity)
	Local $pSlotObj = _ReadUint64($hProc, $pEntity + 0x318)
	If $pSlotObj = 0 Then Return ""
	Local $pSlots = _ReadUint64($hProc, $pSlotObj + 0x28)
	If $pSlots = 0 Then Return ""
	Local $pSlotReq2 = _ReadUint64($hProc, $pSlots + 0x08)
	If $pSlotReq2 = 0 Then Return ""
	Local $pHead2 = _ReadUint64($hProc, $pSlotReq2 + 0x00)
	If $pHead2 = 0 Then Return ""

	Local $pCur2 = _ReadUint64($hProc, $pHead2 + 0x08)
	Local $sOut = ""
	For $i = 1 To 6
		If $pCur2 = 0 Or $pCur2 = $pHead2 Then ExitLoop
		Local $iTag = _ReadUint64($hProc, $pCur2 + 0x10)
		If $iTag <> 0 Then $sOut &= Hex($iTag, 16) & "|"
		$pCur2 = _ReadUint64($hProc, $pCur2 + 0x08)
	Next
	Return $sOut
EndFunc

; ==============================================================================
; Reads the 4 equipped artifacts for $iHeroOwnerID into 4 separate $STAT_COUNT
; arrays ordered by UI Slot 1..4 (returned as a 4-element array of arrays).
; Reuses Global $g_hProc and $g_pExeBase.
; ==============================================================================
Func _GetEquippedArtifactStats($iHeroOwnerID)
	If $g_hProc = 0 Or $g_pExeBase <= 0x10000 Then Return SetError(1, 0, 0)

	; Fast check: verify if all 4 cached pointers are still equipped in their slots
	Local $bNeedsRefresh = False
	For $s = 0 To 3
		Local $pCached = $g_aCachedArtEntities[$s]
		If $pCached <= 0x10000 Then
			$bNeedsRefresh = True
			ExitLoop
		EndIf
		If _ReadUint32($g_hProc, $pCached + 0x310) <> $iHeroOwnerID Or _
		   _GetEquippedArtifactSlotNum($g_hProc, $pCached) <> ($s + 1) Then
			$bNeedsRefresh = True
			ExitLoop
		EndIf
	Next

	If $bNeedsRefresh Then
		_RefreshArtifactEntityCache($iHeroOwnerID)
	EndIf

	; Read stats from the 4 cached artifact entities
	Local $iCap = 4
	Local $aResult[$iCap]
	For $s = 0 To 3
		Local $aSlotStats[$STAT_COUNT]
		For $d = 0 To $STAT_COUNT - 1
			$aSlotStats[$d] = 0
		Next

		Local $pEntity = $g_aCachedArtEntities[$s]
		If $pEntity > 0x10000 Then
			Local $pAggStart = _ReadUint64($g_hProc, $pEntity + 0xE8)
			Local $pAggEnd   = _ReadUint64($g_hProc, $pEntity + 0xF0)
			_ParseBucketRange($g_hProc, $pAggStart, $pAggEnd, $aSlotStats)
		EndIf
		$aResult[$s] = $aSlotStats
	Next

	Return $aResult
EndFunc

Func _RefreshArtifactEntityCache($iHeroOwnerID)
	For $s = 0 To 3
		$g_aCachedArtEntities[$s] = 0
	Next

	Local $pInvMgr = _ReadUint64($g_hProc, $g_pExeBase + $g_iInvMgrOffset)
	Local $pEntityMgr = _ReadUint64($g_hProc, $pInvMgr + 0x98)
	Local $pBucketStart = _ReadUint64($g_hProc, $pEntityMgr + 0x168)
	Local $pBucketEnd   = _ReadUint64($g_hProc, $pEntityMgr + 0x170)
	Local $iTableBytes  = $pBucketEnd - $pBucketStart
	If $pBucketStart <= 0x10000 Or $iTableBytes <= 0 Or $iTableBytes > 0x100000 Then Return

	; Bulk-read the entire bucket array in a single kernel call
	Local $tBuckets = DllStructCreate("byte[" & $iTableBytes & "]")
	Local $pBuf = DllStructGetPtr($tBuckets)
	Local $iRead = 0
	If Not _WinAPI_ReadProcessMemory($g_hProc, $pBucketStart, $pBuf, $iTableBytes, $iRead) Or $iRead <> $iTableBytes Then Return

	Local $sSeen = "|"
	Local $iFound = 0

	For $iOff = 0 To $iTableBytes - 0x10 Step 0x10
		Local $tHead = DllStructCreate("uint64", $pBuf + $iOff)
		Local $pHead = DllStructGetData($tHead, 1)
		Local $pNode = $pHead
		Local $iSafety = 0

		While $pNode <> 0 And $iSafety < 256
			Local $pEntity = _ReadUint64($g_hProc, $pNode + 0x18)
			Local $sHexEnt = Hex($pEntity, 16)

			If $pEntity > 0x10000 And Not StringInStr($sSeen, "|" & $sHexEnt & "|") Then
				$sSeen &= $sHexEnt & "|"

				If _ReadUint32($g_hProc, $pEntity + 0x310) = $iHeroOwnerID Then
					Local $iSlotNum = _GetEquippedArtifactSlotNum($g_hProc, $pEntity)
					If $iSlotNum >= 1 And Not ($iSlotNum > 4) Then
						$g_aCachedArtEntities[$iSlotNum - 1] = $pEntity
						$iFound += 1
						If $iFound = 4 Then
							$g_bArtifactCacheDirty = False
							Return
						EndIf
					EndIf
				EndIf
			EndIf

			$pNode = _ReadUint64($g_hProc, $pNode + 0x08)
			If $pNode = $pHead Then ExitLoop
			$iSafety += 1
		WEnd
	Next

	$g_bArtifactCacheDirty = False
EndFunc

Func _GetEquippedArtifactSlotNum($hProc, $pEntity)
	Local $pContainer = _ReadUint64($hProc, $pEntity + 0x318)
	If $pContainer <= 0x10000 Or $pContainer > 0x00007FFFFFFFFFFF Then Return 0

	; Verify container is Equipped on Hero (0x32406B5CB8EC1FA5)
	If _ReadUint64($hProc, $pContainer + 0x10) <> 0x32406B5CB8EC1FA5 Then Return 0

	Local $iSlotGUID = _ReadUint64($hProc, $pContainer + 0x08)
	Switch Hex($iSlotGUID, 16)
		Case "9EC901DA9E1E1B22"
			Return 2
		Case "072B67DB9E291B23"
			Return 3
		Case "C6A5B81B9E341B24"
			Return 1
		Case "EF9EAD989E3F1B25"
			Return 4
		Case Else
			Return 0
	EndSwitch
EndFunc