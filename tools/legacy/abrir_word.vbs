Option Explicit

Dim fso, sh, userLocalApp, wpsBase, docPath, scriptDir
Dim latestVer, latestWpsExe, latestIconDll, latestOffice6Dir
Dim baseFolder, subF, candExe, candDll, folderName
Dim pathsToCheck, lnkPath, sc, iconTarget, p, processedPaths
Dim desiredTarget, desiredArgs, desiredDesc, needsSave

Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)

' 1. Determinar o caminho do arquivo WRITE.docx
If WScript.Arguments.Count > 0 Then
    docPath = WScript.Arguments(0)
ElseIf fso.FileExists(scriptDir & "\WRITE.docx") Then
    docPath = scriptDir & "\WRITE.docx"
ElseIf fso.FileExists("C:\ffmpeg\WRITE.docx") Then
    docPath = "C:\ffmpeg\WRITE.docx"
ElseIf fso.FileExists(sh.ExpandEnvironmentStrings("%USERPROFILE%") & "\Documents\WRITE.docx") Then
    docPath = sh.ExpandEnvironmentStrings("%USERPROFILE%") & "\Documents\WRITE.docx"
Else
    docPath = "C:\ffmpeg\WRITE.docx"
End If

' 2. Localizar a pasta mais recente do WPS Office
userLocalApp = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%")
If userLocalApp = "" Or userLocalApp = "%LOCALAPPDATA%" Then
    userLocalApp = "C:\Users\GleideCia\AppData\Local"
End If

wpsBase = userLocalApp & "\Kingsoft\WPS Office"

Function CompareVersions(v1, v2)
    Dim p1, p2, maxLen, i, n1, n2
    p1 = Split(v1, ".")
    p2 = Split(v2, ".")
    maxLen = UBound(p1)
    If UBound(p2) > maxLen Then maxLen = UBound(p2)
    
    For i = 0 To maxLen
        n1 = 0
        n2 = 0
        If i <= UBound(p1) Then
            If IsNumeric(p1(i)) Then n1 = CLng(p1(i))
        End If
        If i <= UBound(p2) Then
            If IsNumeric(p2(i)) Then n2 = CLng(p2(i))
        End If
        If n1 > n2 Then
            CompareVersions = 1
            Exit Function
        ElseIf n1 < n2 Then
            CompareVersions = -1
            Exit Function
        End If
    Next
    CompareVersions = 0
End Function

Function IsVersionString(s)
    IsVersionString = False
    If Len(s) = 0 Then Exit Function
    Dim ch
    ch = Left(s, 1)
    If ch >= "0" And ch <= "9" And InStr(s, ".") > 0 Then
        IsVersionString = True
    End If
End Function

latestVer = ""
latestWpsExe = ""
latestOffice6Dir = ""

If fso.FolderExists(wpsBase) Then
    Set baseFolder = fso.GetFolder(wpsBase)
    For Each subF In baseFolder.SubFolders
        folderName = subF.Name
        If IsVersionString(folderName) Then
            candExe = subF.Path & "\office6\wps.exe"
            If Not fso.FileExists(candExe) Then
                candExe = subF.Path & "\wps.exe"
            End If
            
            ' Verifica se o executavel realmente existe dentro desta versao
            If fso.FileExists(candExe) Then
                If latestVer = "" Then
                    latestVer = folderName
                    latestWpsExe = candExe
                    latestOffice6Dir = subF.Path & "\office6"
                ElseIf CompareVersions(folderName, latestVer) > 0 Then
                    latestVer = folderName
                    latestWpsExe = candExe
                    latestOffice6Dir = subF.Path & "\office6"
                End If
            End If
        End If
    Next
End If

' Fallback caso nao ache em subpastas versionadas
If latestWpsExe = "" Then
    If fso.FileExists(wpsBase & "\office6\wps.exe") Then
        latestWpsExe = wpsBase & "\office6\wps.exe"
        latestOffice6Dir = wpsBase & "\office6"
    ElseIf fso.FileExists(wpsBase & "\wps.exe") Then
        latestWpsExe = wpsBase & "\wps.exe"
        latestOffice6Dir = wpsBase
    End If
End If

If latestWpsExe = "" Or Not fso.FileExists(latestWpsExe) Then
    MsgBox "Nao foi possivel localizar o executavel 'wps.exe' no diretorio do WPS Office:" & vbCrLf & wpsBase, vbCritical, "Erro ao abrir WPS"
    WScript.Quit 1
End If

' Define o icone do WPS Writer atualizado
latestIconDll = latestOffice6Dir & "\wpsofficeicon.dll"
If fso.FileExists(latestIconDll) Then
    iconTarget = latestIconDll & ",1"
Else
    iconTarget = latestWpsExe & ",0"
End If

' 3. Abrir o arquivo WRITE.docx no wps.exe mais recente imediatamente
sh.Run """" & latestWpsExe & """ """ & docPath & """", 1, False

' 4. Auto-reparo do atalho WORD.lnk (atualiza icone e parametros para a versao correta)
On Error Resume Next
pathsToCheck = Array( _
    "C:\ffmpeg\WORD.lnk", _
    sh.ExpandEnvironmentStrings("%USERPROFILE%") & "\Desktop\WORD.lnk", _
    scriptDir & "\WORD.lnk" _
)

Set processedPaths = CreateObject("Scripting.Dictionary")

For Each p In pathsToCheck
    If fso.FileExists(p) And Not processedPaths.Exists(LCase(p)) Then
        processedPaths.Add LCase(p), True
        Set sc = sh.CreateShortcut(p)
        
        needsSave = False
        desiredTarget = "C:\Windows\System32\wscript.exe"
        desiredArgs = """" & scriptDir & "\abrir_word.vbs"""
        desiredDesc = "Abre WRITE.docx no WPS Writer (versao " & latestVer & ")"
        
        If LCase(sc.TargetPath) <> LCase(desiredTarget) Or InStr(LCase(sc.Arguments), "abrir_word.vbs") = 0 Then
            sc.TargetPath = desiredTarget
            sc.Arguments = desiredArgs
            sc.WorkingDirectory = scriptDir
            needsSave = True
        End If
        
        If sc.IconLocation <> iconTarget Then
            sc.IconLocation = iconTarget
            needsSave = True
        End If
        
        If sc.Description <> desiredDesc Then
            sc.Description = desiredDesc
            needsSave = True
        End If
        
        If needsSave Then
            sc.Save
        End If
    End If
Next
On Error GoTo 0
