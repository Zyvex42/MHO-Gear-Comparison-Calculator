#RequireAdmin
#AutoIt3Wrapper_UseX64=y
#include <WinAPI.au3>
#include <WinAPIProc.au3>
#include <ProcessConstants.au3>

Global Const $g_sProcessName = "MarvelHeroesOmega.exe"
Global Const $g_iInvMgrOffset = 0x02C4C660

ControlSetText("[CLASS:SciTEWindow]", "", "Scintilla2", "")

Local $iPID = ProcessExists($g_sProcessName)
If Not $iPID Then
	ConsoleWrite("Error: " & $g_sProcessName & " is not running." & @CRLF)
	Exit
EndIf

Local $hProc = _WinAPI_OpenProcess($PROCESS_VM_READ + $PROCESS_QUERY_INFORMATION, False, $iPID)
If Not $hProc Then
	ConsoleWrite("Error: Failed to open process handle." & @CRLF)
	Exit
EndIf

Local $pExeBase = _GetModuleBase($hProc)
If $pExeBase = 0 Then
	ConsoleWrite("Error: Could not find module base for " & $g_sProcessName & @CRLF)
	_WinAPI_CloseHandle($hProc)
	Exit
EndIf

ConsoleWrite("Attached to " & $g_sProcessName & " (Base: 0x" & Hex($pExeBase, 16) & ")" & @CRLF)
ConsoleWrite("Hover over an item in-game to inspect its stats & location... (Press ESC to exit)" & @CRLF)

HotKeySet("{ESC}", "_ExitScript")

Local $pLastHovered = 0

While ProcessExists($iPID)
	Local $pCurHovered = _GetHoveredItemEntity($hProc, $pExeBase)

	If $pCurHovered <> 0 And $pCurHovered <> $pLastHovered Then
		$pLastHovered = $pCurHovered
		ControlSetText("[CLASS:SciTEWindow]", "", "Scintilla2", "")

		Local $iOwner = _ReadUint32($hProc, $pCurHovered + 0x310)
		Local $sTags = _GetItemTags($hProc, $pCurHovered)
		Local $sSlotName = _GetIntrinsicSlotName($hProc, $pCurHovered)
		Local $sLocation = _GetItemLocationText($hProc, $pExeBase, $pCurHovered)

		ConsoleWrite("=== HOVERED ITEM | Slot: " & $sSlotName & " | Owner: " & $iOwner & " | Entity: 0x" & Hex($pCurHovered, 16) & " ===" & @CRLF)
		ConsoleWrite("Location: " & $sLocation & @CRLF)
		ConsoleWrite("Tags: " & $sTags & @CRLF)
		;_DumpEntityProps($hProc, $pCurHovered, 0x98, 0xA0) ; do not use, determined to not be related or duplicate
		_DumpEntityProps($hProc, $pCurHovered, 0xE8, 0xF0)
		ConsoleWrite("Extra Info? " & @CRLF)
		_DumpEntityProps($hProc, $pCurHovered, 0x160, 0x168)
		_DumpEntityProps($hProc, $pCurHovered, 0x1A0, 0x1A8)
		;;ConsoleWrite("Troubleshooting Data: " & @CRLF)
		;_FindSubkeyBuckets($hProc, $pCurHovered)
		;_FindAllItemBucketPairs($hProc, $pCurHovered)
		;ConsoleWrite("DATA Troubleshooting :" & @CRLF)
		;_InspectRolledAffixes($hProc, $pCurHovered)
		;_DumpTooltipStruct($hProc, $pExeBase)
		ConsoleWrite(@CRLF)
		;ConsoleWrite("Data analysis: " & @CRLF)
		;_InspectArtifactSlotTags($hProc, $pCurHovered)
		;_FindAllItemBucketPairs($hProc, $pCurHovered)
	EndIf
	
	Sleep(100)
WEnd

_ExitScript()

Func _ExitScript()
	If IsDeclared("hProc") And $hProc Then _WinAPI_CloseHandle($hProc)
	Exit
EndFunc

Func _GetHoveredItemEntity($hProc, $pExeBase)
	Local $pPtr = _ReadUint64($hProc, $pExeBase + $g_iInvMgrOffset)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0x88)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0xA8)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0xF8)
	If $pPtr <= 0x10000 Then Return 0

	$pPtr = _ReadUint64($hProc, $pPtr + 0x20)
	If $pPtr <= 0x10000 Then Return 0
	
	
	; offset 80 check first. populated when there is no item comparison on mouse over
	; offset 58 works but references the compared item instead of item under mouse if there is a comparison
	Local $pHoveredEntity = _ReadUint64($hProc, $pPtr + 0x80)
	If $pHoveredEntity = 0 Then
		$pHoveredEntity = _ReadUint64($hProc, $pPtr + 0x58)
	EndIf

	If $pHoveredEntity <= 0x10000 Or $pHoveredEntity > 0x00007FFFFFFFFFFF Then Return 0

	; Allows all 16 equippable slots (including Flourish & Costume) while blocking Avatar/consumables
	If _GetIntrinsicSlotName($hProc, $pHoveredEntity) = "Unknown" Then Return 0

	Return $pHoveredEntity
EndFunc

Func _GetItemLocationText($hProc, $pExeBase, $pEntity)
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

Func _GetStashTabNameByGUID($hProc, $pExeBase, $iTargetTabGUID)
	Local $pInvMgr = _ReadUint64($hProc, $pExeBase + $g_iInvMgrOffset)
	If $pInvMgr <= 0x10000 Then Return "Unknown Tab"

	Local $pStep1 = _ReadUint64($hProc, $pInvMgr + 0xC8)
	If $pStep1 <= 0x10000 Then Return "Unknown Tab"

	Local $pStep2 = _ReadUint64($hProc, $pStep1 + 0x100)
	If $pStep2 <= 0x10000 Then Return "Unknown Tab"

	Local $pArr40 = _ReadUint64($hProc, $pStep2 + 0x40)
	If $pArr40 <= 0x10000 Then Return "Unknown Tab"

	Local $pNode = _ReadUint64($hProc, $pArr40 + 0x60)
	If $pNode <= 0x10000 Or $pNode > 0x00007FFFFFFFFFFF Then Return "Unknown Tab"

	; Walk backward via +0x00 to ensure we start at the true head after tab reordering
	Local $iSafety = 0
	While $iSafety < 128
		Local $pPrev = _ReadUint64($hProc, $pNode + 0x00)
		If $pPrev <= 0x10000 Or $pPrev > 0x00007FFFFFFFFFFF Then ExitLoop
		$pNode = $pPrev
		$iSafety += 1
	WEnd

	; Walk forward via +0x08 to find the matching Tab GUID at +0x10
	$iSafety = 0
	While $pNode > 0x10000 And $pNode < 0x00007FFFFFFFFFFF And $iSafety < 128
		Local $iNodeGUID = _ReadUint64($hProc, $pNode + 0x10)
		If $iNodeGUID = $iTargetTabGUID Then
			Local $sRawName = _ReadAsciiStr($hProc, $pNode + 0x28, 64)
			If $sRawName = "" Then Return "Unnamed Tab"
			Return _UrlDecodeBasic($sRawName)
		EndIf

		$pNode = _ReadUint64($hProc, $pNode + 0x08)
		$iSafety += 1
	WEnd

	Return "Unknown Tab"
EndFunc

Func _UrlDecodeBasic($sText)
	Local $sOut = StringReplace($sText, "%20", " ")
	$sOut = StringReplace($sOut, "%2D", "-")
	$sOut = StringReplace($sOut, "%5F", "_")
	Return $sOut
EndFunc

Func _ResolveSlotName($sTags)
	If StringInStr($sTags, "9482C003B2901788") Or StringInStr($sTags, "1BA0701B363B0F92") Then Return "Armor Slot 1"
	If StringInStr($sTags, "C7189B87B2A11789") Or StringInStr($sTags, "8242161A36460F93") Then Return "Armor Slot 2"
	If StringInStr($sTags, "40BE50C4B2B2178A") Or StringInStr($sTags, "43CCC9DA36510F94") Then Return "Armor Slot 3"
	If StringInStr($sTags, "602C2C8FB2C3178B") Or StringInStr($sTags, "6AF7DC59365C0F95") Then Return "Armor Slot 4"
	If StringInStr($sTags, "E78AE7CCB2D4178C") Or StringInStr($sTags, "AB79039936670F96") Then Return "Armor Slot 5"
	If StringInStr($sTags, "F9802B116A591105") Then Return "Ring"
	If StringInStr($sTags, "16914FAA56F8106C") Then Return "Artifact"
	If StringInStr($sTags, "BAFAFA7CF7E90DD6") Then Return "Medallion"
	If StringInStr($sTags, "728FCAA5F99D0DEE") Then Return "Relic"
	If StringInStr($sTags, "31B2C2531BE914E1") Then Return "Uru-Forged"
	If StringInStr($sTags, "DD8617FED486134A") Then Return "Legendary"
	If StringInStr($sTags, "2BD5CC0E736C1A9C") Then Return "Catalyst"
	If StringInStr($sTags, "7FB31DE657F41074") Then Return "Insignia"
	If StringInStr($sTags, "90FB316BFB4E0E11") Then Return "Pet"
	If StringInStr($sTags, "6C5DCF5F62C22742") Then Return "Flourish"
	If StringInStr($sTags, "958700763A330FD0") Then Return "Costume"
	If StringInStr($sTags, "F668648C975A16F0") Then Return "Communicator"
	If StringInStr($sTags, "6F8A028D976516F1") Then Return "Portable Defense Screen"
	If StringInStr($sTags, "AE04DD4D977016F2") Then Return "Hostile Unit Tracker"
	If StringInStr($sTags, "873FC8CE977B16F3") Then Return "Biometrics Enhancer"
	Return "Unknown"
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

Func _DumpEntityProps($hProc, $pEntity, $iOffStart, $iOffEnd)
	Local $pStart = _ReadUint64($hProc, $pEntity + $iOffStart)
	Local $pEnd = _ReadUint64($hProc, $pEntity + $iOffEnd)
	If $pStart <= 0x10000 Or $pEnd <= $pStart Or ($pEnd - $pStart) > 0x10000 Then Return

	For $pEntry = $pStart To $pEnd - 0x0C Step 0x0C
		Local $iRawHead = _ReadUint32($hProc, $pEntry + 0x00)
		Local $iPropID = BitAND(BitShift($iRawHead, 16), 0x7FF)
		If $iPropID = 0x000 Or $iPropID = 0x7FF Then ContinueLoop

		; Read full 8 bytes at +0x04..+0x0B to detect Compound Stat Block pointers
		Local $iVal64 = _ReadUint64($hProc, $pEntry + 0x04)

		If $iVal64 > 0x10000000000 And $iVal64 < 0x00007FFFFFFFFFFF Then
			ConsoleWrite(StringFormat("  PropID: 0x%03X (%4d) | [COMPOUND PTR: 0x%s]", $iPropID, $iPropID, Hex($iVal64, 16)) & @CRLF)
			_DumpCompoundSubKeys($hProc, $iVal64)
		Else
			Local $fVal = _ReadFloat($hProc, $pEntry + 0x04)
			Local $iVal = _ReadUint32($hProc, $pEntry + 0x04)
			Local $iSub = _ReadUint32($hProc, $pEntry + 0x08)
			ConsoleWrite(StringFormat("  PropID: 0x%03X (%4d) | Float: %10.2f | Int: %10u | SubKey: 0x%08X", $iPropID, $iPropID, $fVal, $iVal, $iSub) & @CRLF)
		EndIf
	Next
EndFunc

Func _DumpCompoundSubKeys($hProc, $pCompound)
	; Exact match to _ReadCompoundSubKey: ushort count is at +0x02
	Local $iHead = _ReadUint32($hProc, $pCompound + 0x00)
	Local $iCount = BitAND(BitShift($iHead, 16), 0xFFFF)
	If $iCount = 0 Or $iCount > 32 Then Return

	For $i = 0 To $iCount - 1
		Local $pSubEntry = $pCompound + 0x08 + ($i * 0x10)
		Local $iSubKey = _ReadUint32($hProc, $pSubEntry + 0x00)
		If $iSubKey = 0 Or $iSubKey = 0xFFFFFFFF Then ContinueLoop

		Local $fSubVal = _ReadFloat($hProc, $pSubEntry + 0x04)
		Local $iSubInt = _ReadUint32($hProc, $pSubEntry + 0x04)
		ConsoleWrite(StringFormat("      -> SubKey: 0x%08X | Float: %10.2f | Int: %10u", $iSubKey, $fSubVal, $iSubInt) & @CRLF)
	Next
EndFunc

Func _CheckAttachedAffixProps($hProc, $pEntity)
	; Check +0x1B0 (count +0x1B8) and +0x258 (count +0x260) for attached modifier PropertyCollections
	_DumpAffixArrayAt($hProc, $pEntity, 0x1B0, 0x1B8)
	_DumpAffixArrayAt($hProc, $pEntity, 0x258, 0x260)
EndFunc

Func _DumpAffixArrayAt($hProc, $pEntity, $iPtrOff, $iCntOff)
	Local $pArr = _ReadUint64($hProc, $pEntity + $iPtrOff)
	Local $iCnt = _ReadUint32($hProc, $pEntity + $iCntOff)
	If $pArr <= 0x10000 Or $pArr >= 0x00007FFFFFFFFFFF Or $iCnt = 0 Or $iCnt > 16 Then Return

	ConsoleWrite(StringFormat("  Attached Modifiers at +0x%03X (Count: %u):", $iPtrOff, $iCnt) & @CRLF)
	For $i = 0 To $iCnt - 1
		Local $pMod = _ReadUint64($hProc, $pArr + ($i * 8))
		If $pMod <= 0x10000 Or $pMod >= 0x00007FFFFFFFFFFF Then ContinueLoop
		ConsoleWrite(StringFormat("    Mod(%d): 0x%s", $i, Hex($pMod, 16)) & @CRLF)
		; Check standard PropertyCollection offsets (+0x28..+0x30 and +0x98..+0xA0) on each modifier
		_DumpEntityProps($hProc, $pMod, 0x28, 0x30)
		_DumpEntityProps($hProc, $pMod, 0x98, 0xA0)
	Next
EndFunc

Func _GetModuleBase($hProc)
	Local $tModules = DllStructCreate("ptr hMod")
	Local $tNeeded = DllStructCreate("dword")
	Local $aCall = DllCall("psapi.dll", "bool", "EnumProcessModules", _
			"handle", $hProc, _
			"ptr", DllStructGetPtr($tModules), _
			"dword", DllStructGetSize($tModules), _
			"ptr", DllStructGetPtr($tNeeded))
	If @error Then Return 0
	Return Number(DllStructGetData($tModules, "hMod", 1))
EndFunc

Func _ReadAsciiStr($hProc, $pAddr, $iMaxLen = 64)
	If $pAddr <= 0x10000 Or $pAddr >= 0x00007FFFFFFFFFFF Then Return ""
	Local $tBuf = DllStructCreate("char str(" & $iMaxLen & ")")
	; Note: Replace parentheses in DllStructCreate above with square brackets if needed
	$tBuf = DllStructCreate("char str" & Chr(91) & $iMaxLen & Chr(93))
	Local $iRead = 0
	_WinAPI_ReadProcessMemory($hProc, $pAddr, DllStructGetPtr($tBuf), $iMaxLen, $iRead)
	If @error Or $iRead <= 0 Then Return ""
	Local $s = DllStructGetData($tBuf, "str")
	If StringLen($s) >= 1 And StringRegExp($s, "^[\x20-\x7E]+$") Then Return $s
	Return ""
EndFunc

Func _ReadUint64($hProc, $pAddress)
	If $pAddress <= 0 Then Return 0
	Local $tBuf = DllStructCreate("uint64")
	Local $iRead = 0
	_WinAPI_ReadProcessMemory($hProc, $pAddress, DllStructGetPtr($tBuf), 8, $iRead)
	If @error Or $iRead <> 8 Then Return 0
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

Func _ReadFloat($hProc, $pAddress)
	If $pAddress <= 0 Then Return 0
Local $tBuf = DllStructCreate("float")
Local $iRead = 0
_WinAPI_ReadProcessMemory($hProc, $pAddress, DllStructGetPtr($tBuf), 4, $iRead)
If @error Or $iRead <> 4 Then Return 0
Return DllStructGetData($tBuf, 1)
EndFunc


Func _GetIntrinsicSlotName($hProc, $pEntity)
	; 1. Check active container tags first (resolves immediately for equipped items)
	Local $sContainerTags = _GetItemTags($hProc, $pEntity)
	Local $sSlot = _ResolveSlotName($sContainerTags)
	If $sSlot <> "Unknown" Then Return $sSlot

	; 2. Read the item's intrinsic Prototype TagSet at $pEntity + 0x348 -> +0x20
	Local $pProto = _ReadUint64($hProc, $pEntity + 0x348)
	If $pProto <= 0x10000 Or $pProto >= 0x00007FFFFFFFFFFF Then Return "Unknown"

	Local $pTagSet = _ReadUint64($hProc, $pProto + 0x20)
	If $pTagSet <= 0x10000 Or $pTagSet >= 0x00007FFFFFFFFFFF Then Return "Unknown"

	; Check primary inline TagGUID at +0x08
	Local $iTag0 = _ReadUint64($hProc, $pTagSet + 0x08)
	$sSlot = _ResolveSlotName(Hex($iTag0, 16))
	If $sSlot <> "Unknown" Then Return $sSlot

	; Check multi-tag overflow object at +0x10 -> +0x00
	Local $pOverflow = _ReadUint64($hProc, $pTagSet + 0x10)
	If $pOverflow <= 0x10000 Or $pOverflow >= 0x00007FFFFFFFFFFF Then Return "Unknown"

	Local $pSub0 = _ReadUint64($hProc, $pOverflow + 0x00)
	If $pSub0 <= 0x10000 Or $pSub0 >= 0x00007FFFFFFFFFFF Then Return "Unknown"

	; Check overflow primary tag at +0x18 (catches Flourish 6C5DCF5F62C22742 and Costume 958700763A330FD0)
	Local $iSubTag18 = _ReadUint64($hProc, $pSub0 + 0x18)
	$sSlot = _ResolveSlotName(Hex($iSubTag18, 16))
	If $sSlot <> "Unknown" Then Return $sSlot

	; Check overflow extra tag array at +0x50 (count at +0x58)
	Local $pExtraArr = _ReadUint64($hProc, $pSub0 + 0x50)
	Local $iExtraCnt = _ReadUint32($hProc, $pSub0 + 0x58)
	If $pExtraArr > 0x10000 And $pExtraArr < 0x00007FFFFFFFFFFF And $iExtraCnt > 0 And $iExtraCnt <= 16 Then
		For $i = 0 To $iExtraCnt - 1
			Local $iElem = _ReadUint64($hProc, $pExtraArr + ($i * 8))
			$sSlot = _ResolveSlotName(Hex($iElem, 16))
			If $sSlot <> "Unknown" Then Return $sSlot

			; Fallback for pointer-wrapped GameplayTag entries (e.g., Medallion)
			If $iElem > 0x10000 And $iElem < 0x00007FFFFFFFFFFF Then
				Local $iG10 = _ReadUint64($hProc, $iElem + 0x10)
				$sSlot = _ResolveSlotName(Hex($iG10, 16))
				If $sSlot <> "Unknown" Then Return $sSlot
				Local $iG18 = _ReadUint64($hProc, $iElem + 0x18)
				$sSlot = _ResolveSlotName(Hex($iG18, 16))
				If $sSlot <> "Unknown" Then Return $sSlot
			EndIf
		Next
	EndIf
	;_DumpUnknownItemTags($hProc, $pEntity)
	Return "Unknown"
EndFunc



; data testing
; delete everything after
; when done testing

Func _FindSubkeyBuckets($hProc, $pEntity)
	ConsoleWrite("  Inspecting Entity +0x38..+0x90 for subkey/affix tables:" & @CRLF)
	For $iOff = 0x38 To 0x88 Step 0x08
		Local $pVal = _ReadUint64($hProc, $pEntity + $iOff)
		ConsoleWrite(StringFormat("    +0x%02X: 0x%s", $iOff, Hex($pVal, 16)) & @CRLF)
	Next

	; Check if +0x38..+0x40 is a hash bucket array [Start, End] of [Head, Tail] nodes
	Local $pBStart = _ReadUint64($hProc, $pEntity + 0x38)
	Local $pBEnd = _ReadUint64($hProc, $pEntity + 0x40)
	If $pBStart > 0x10000 And $pBEnd > $pBStart And ($pBEnd - $pBStart) <= 0x400 Then
		ConsoleWrite("  Walking +0x38..+0x40 buckets:" & @CRLF)
		For $pB = $pBStart To $pBEnd - 0x08 Step 0x08
			Local $pNode = _ReadUint64($hProc, $pB)
			Local $iSafe = 0
			While $pNode > 0x10000 And $pNode < 0x00007FFFFFFFFFFF And $iSafe < 32
				Local $iProp = _ReadUint32($hProc, $pNode + 0x00)
				Local $fVal = _ReadFloat($hProc, $pNode + 0x04)
				Local $iSub = _ReadUint32($hProc, $pNode + 0x08)
				Local $iNext = _ReadUint64($hProc, $pNode + 0x10)
				ConsoleWrite(StringFormat("    Node 0x%s: +00:0x%08X | Float:%.2f | +08:0x%08X | +10:0x%s", _
						Hex($pNode, 16), $iProp, $fVal, $iSub, Hex($iNext, 16)) & @CRLF)
				$pNode = $iNext
				$iSafe += 1
			WEnd
		Next
	EndIf
EndFunc

Func _ReadItemStats($hProc, $pItemEntity, ByRef $aStats)
	; 1. Read Primary PropertyCollection ($pEntity + 0x98 .. +0xA0)
	Local $pBegin1 = _ReadUint64($hProc, $pItemEntity + 0x98)
	Local $pEnd1 = _ReadUint64($hProc, $pItemEntity + 0xA0)
	If $pBegin1 > 0x10000 And $pEnd1 > $pBegin1 Then
		_ParseBucketRange($hProc, $pBegin1, $pEnd1, $aStats)
	EndIf

	; 2. Also read secondary PropertyList ($pEntity + 0xE8 .. +0xF0) if populated
	Local $pBegin2 = _ReadUint64($hProc, $pItemEntity + 0xE8)
	Local $pEnd2 = _ReadUint64($hProc, $pItemEntity + 0xF0)
	If $pBegin2 > 0x10000 And $pEnd2 > $pBegin2 Then
		_ParseBucketRange($hProc, $pBegin2, $pEnd2, $aStats)
	EndIf
EndFunc


Func _FindAllItemBucketPairs($hProc, $pEntity)
	ConsoleWrite("  Scanning ItemEntity for all [Start, End] PropertyCollection pairs:" & @CRLF)
	For $iOff = 0x08 To 0x378 Step 0x08
		Local $pStart = _ReadUint64($hProc, $pEntity + $iOff)
		Local $pEnd = _ReadUint64($hProc, $pEntity + $iOff + 0x08)
		If $pStart > 0x10000 And $pStart < 0x00007FFFFFFFFFFF And $pEnd > $pStart And ($pEnd - $pStart) <= 0x1000 Then
			If Mod($pEnd - $pStart, 12) = 0 Then
				ConsoleWrite(StringFormat("  === Bucket Pair +0x%03X .. +0x%03X (0x%s -> 0x%s, %d entries) ===", _
						$iOff, $iOff + 0x08, Hex($pStart, 16), Hex($pEnd, 16), ($pEnd - $pStart) / 12) & @CRLF)
				_DumpEntityProps($hProc, $pEntity, $iOff, $iOff + 0x08)
			EndIf
		EndIf
	Next
EndFunc

Func _InspectRolledAffixes($hProc, $pEntity)
	Local $pStart = _ReadUint64($hProc, $pEntity + 0xE8)
	Local $pEnd = _ReadUint64($hProc, $pEntity + 0xF0)
	ConsoleWrite(StringFormat("  Entity: 0x%s | +0xE8: 0x%s | +0xF0: 0x%s | Diff: 0x%X", _
			Hex($pEntity, 16), Hex($pStart, 16), Hex($pEnd, 16), $pEnd - $pStart) & @CRLF)

	If $pStart <= 0x10000 Or $pEnd <= $pStart Or ($pEnd - $pStart) > 0x400 Then Return

	Local $iIdx = 0
	For $pSlot = $pStart To $pEnd - 0x08 Step 0x08
		Local $pAffix = _ReadUint64($hProc, $pSlot)
		If $pAffix <= 0x10000 Or $pAffix >= 0x00007FFFFFFFFFFF Then ContinueLoop
		ConsoleWrite(StringFormat("    Affix(%d): 0x%s", $iIdx, Hex($pAffix, 16)) & @CRLF)
		For $iOff = 0x58 To 0x88 Step 0x08
			Local $iVal64 = _ReadUint64($hProc, $pAffix + $iOff)
			Local $iPropID = BitAND(_ReadUint32($hProc, $pAffix + $iOff), 0x7FF)
			Local $fVal = _ReadFloat($hProc, $pAffix + $iOff)
			ConsoleWrite(StringFormat("      +%02X: 0x%s (Low11:%u / Float:%.2f)", $iOff, Hex($iVal64, 16), $iPropID, $fVal) & @CRLF)
		Next
		$iIdx += 1
	Next
EndFunc

Func _DumpTooltipStruct($hProc, $pExeBase)
	Local $pPtr = _ReadUint64($hProc, $pExeBase + $g_iInvMgrOffset)
	$pPtr = _ReadUint64($hProc, $pPtr + 0x88)
	$pPtr = _ReadUint64($hProc, $pPtr + 0xA8)
	$pPtr = _ReadUint64($hProc, $pPtr + 0xF8)
	$pPtr = _ReadUint64($hProc, $pPtr + 0x20)

	ConsoleWrite("TooltipStruct (0x" & Hex($pPtr, 16) & "):" & @CRLF)
	For $iOff = 0x38 To 0x80 Step 0x08
		Local $iVal = _ReadUint64($hProc, $pPtr + $iOff)
		Local $sExtra = ""
		If $iVal > 0x10000 And $iVal < 0x00007FFFFFFFFFFF Then
			Local $iOwner = _ReadUint32($hProc, $iVal + 0x310)
			Local $sSlot = _GetIntrinsicSlotName($hProc, $iVal)
			$sExtra = StringFormat("  --> Owner:%u | Slot:%s", $iOwner, $sSlot)
		EndIf
		ConsoleWrite(StringFormat("  +%02X: 0x%s%s", $iOff, Hex($iVal, 16), $sExtra) & @CRLF)
	Next
EndFunc

Func _GetEquippedArtifactSlotNum($hProc, $pEntity)
	Local $pContainer = _ReadUint64($hProc, $pEntity + 0x318)
	If $pContainer <= 0x10000 Or $pContainer > 0x00007FFFFFFFFFFF Then Return 0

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


; data analysis - delete later
;
; 
; 
; 

Func _InspectArtifactSlotTags($hProc, $pEntity)
	Local $pContainer = _ReadUint64($hProc, $pEntity + 0x318)
	If $pContainer <= 0x10000 Then Return

	ConsoleWrite("=== ARTIFACT CONTAINER: 0x" & Hex($pContainer, 16) & " ===" & @CRLF)
	ConsoleWrite("  +0x08 (SubGUID):  0x" & Hex(_ReadUint64($hProc, $pContainer + 0x08), 16) & @CRLF)
	ConsoleWrite("  +0x10 (ProtoGUID):0x" & Hex(_ReadUint64($hProc, $pContainer + 0x10), 16) & @CRLF)
	ConsoleWrite("  +0x18 (SlotVal):  0x" & Hex(_ReadUint64($hProc, $pContainer + 0x18), 16) & @CRLF)

	Local $pArr = _ReadUint64($hProc, $pContainer + 0x28)
	Local $pEnd = _ReadUint64($hProc, $pContainer + 0x30)
	Local $iCount = Int(($pEnd - $pArr) / 8)
	ConsoleWrite("  +0x28 Array Count: " & $iCount & @CRLF)
	For $i = 0 To $iCount - 1
		Local $iEntry = _ReadUint64($hProc, $pArr + ($i * 8))
		ConsoleWrite(StringFormat("    [%d] = 0x%s", $i, Hex($iEntry, 16)) & @CRLF)
		If $iEntry > 0x10000 And $iEntry < 0x00007FFFFFFFFFFF Then
			ConsoleWrite("        -> +0x00: 0x" & Hex(_ReadUint64($hProc, $iEntry + 0x00), 16) & @CRLF)
			ConsoleWrite("        -> +0x08: 0x" & Hex(_ReadUint64($hProc, $iEntry + 0x08), 16) & @CRLF)
			ConsoleWrite("        -> +0x10: 0x" & Hex(_ReadUint64($hProc, $iEntry + 0x10), 16) & @CRLF)
		EndIf
	Next
EndFunc

Func _DumpUnknownItemTags($hProc, $pEntity)
	ConsoleWrite("=== UNKNOWN ITEM TAGS | Entity: 0x" & Hex($pEntity, 16) & " ===" & @CRLF)
	ConsoleWrite("  ContainerTags: " & _GetItemTags($hProc, $pEntity) & @CRLF)

	Local $pProto = _ReadUint64($hProc, $pEntity + 0x348)
	If $pProto <= 0x10000 Or $pProto >= 0x00007FFFFFFFFFFF Then Return

	Local $pTagSet = _ReadUint64($hProc, $pProto + 0x20)
	If $pTagSet <= 0x10000 Or $pTagSet >= 0x00007FFFFFFFFFFF Then Return

	ConsoleWrite("  Tag0 (+0x08):  0x" & Hex(_ReadUint64($hProc, $pTagSet + 0x08), 16) & @CRLF)

	Local $pOverflow = _ReadUint64($hProc, $pTagSet + 0x10)
	If $pOverflow <= 0x10000 Or $pOverflow >= 0x00007FFFFFFFFFFF Then Return

	Local $pSub0 = _ReadUint64($hProc, $pOverflow + 0x00)
	If $pSub0 <= 0x10000 Or $pSub0 >= 0x00007FFFFFFFFFFF Then Return

	ConsoleWrite("  SubTag18:      0x" & Hex(_ReadUint64($hProc, $pSub0 + 0x18), 16) & @CRLF)

	Local $pExtraArr = _ReadUint64($hProc, $pSub0 + 0x50)
	Local $iExtraCnt = _ReadUint32($hProc, $pSub0 + 0x58)
	If $pExtraArr > 0x10000 And $pExtraArr < 0x00007FFFFFFFFFFF And $iExtraCnt > 0 And $iExtraCnt <= 16 Then
		For $i = 0 To $iExtraCnt - 1
			Local $iElem = _ReadUint64($hProc, $pExtraArr + ($i * 8))
			ConsoleWrite(StringFormat("  Extra[%d]:      0x%s", $i, Hex($iElem, 16)) & @CRLF)
			If $iElem > 0x10000 And $iElem < 0x00007FFFFFFFFFFF Then
				ConsoleWrite("      -> +0x10:  0x" & Hex(_ReadUint64($hProc, $iElem + 0x10), 16) & @CRLF)
				ConsoleWrite("      -> +0x18:  0x" & Hex(_ReadUint64($hProc, $iElem + 0x18), 16) & @CRLF)
			EndIf
		Next
	EndIf
EndFunc