; sbWebServer - Windows-only local static HTTP preview, Phase 0.2.2.1
; PureBasic 6.50 x86/x64. One owner calls Start, Pump and Stop.
; Experimental local development server; not public-facing.
DeclareModule sbWebServer
  Declare.i Start(RootPath.s, RequestedPort.i = 19080, RuntimePath.s = "")
  Declare Pump()
  Declare Stop(ServerID.i)
  Declare StopAll()
  Declare.i IsRunning(ServerID.i)
  Declare.i GetPort(ServerID.i)
  Declare.s GetURL(ServerID.i)
  Declare.s OriginForURL(URL.s)
  Declare.s GetLastError(ServerID.i)
EndDeclareModule

Module sbWebServer
  EnableExplicit

  CompilerIf #PB_Compiler_OS <> #PB_OS_Windows
    CompilerError "sbWebServer currently supports Windows only."
  CompilerEndIf

  #BufferSize = 16384
  #MaxClients = 32
  #HeaderTimeout = 10000
  #SendTimeout = 30000
  #MaxFileSize = 128 * 1024 * 1024
  #AutoFirstPort = 19080
  #AutoLastPort = 19111
  #RuntimeNamespace = "spiderbasic\"
  #RuntimeAlias = "spiderbasic\libraries\javascript\"
  ; Win32 FILE_FLAG_OPEN_REPARSE_POINT (explicit for PB WinAPI constant compatibility).
  #OpenReparsePointFlag = $00200000

  Structure ClientState
    ServerID.i
    Connection.i
    *Buffer
    Used.i
    Sent.i
    Reply.i
    FileHandle.i
    Remaining.q
    Stamp.q
  EndStructure

  Structure StaticRoot
    Handle.i
    Prefix.s
  EndStructure

  Structure ServerState
    Server.i
    ActivePort.i
    DocumentRoot.StaticRoot
    JavaScriptRoot.StaticRoot
    LastError.s
  EndStructure

  ; Pointer-width handles, fixed-width Win32 DWORDs. API pointer is shared.
  Prototype.l FinalPathFunction(Handle.i, *Buffer, Count.l, Flags.l)
  Global FinalPath.FinalPathFunction
  Global KernelLibrary.i, NextServerID.i = 1
  Global LastError.s, LastStartError.s
  Global NewMap Servers.ServerState()
  Global NewMap Clients.ClientState()

  Procedure.s CanonicalPath(Handle.i)
    Protected Result.s = Space(32767)
    Protected Count.l = FinalPath(Handle, @Result, 32768, 0)
    If Count <= 0 Or Count >= 32768
      ProcedureReturn ""
    EndIf
    ProcedureReturn PeekS(@Result, Count, #PB_Unicode)
  EndProcedure

  Procedure CloseRoot(*Root.StaticRoot)
    If *Root\Handle And *Root\Handle <> -1
      CloseHandle_(*Root\Handle)
    EndIf
    *Root\Handle = 0
    *Root\Prefix = ""
  EndProcedure

  Procedure.i OpenRoot(Path.s, Kind.s, *Root.StaticRoot)
    Protected Info.BY_HANDLE_FILE_INFORMATION
    If Len(Path) < 4 Or Mid(Path, 2, 2) <> ":\"
      LastError = Kind + ": use an absolute local directory path."
      ProcedureReturn #False
    EndIf
    While Right(Path, 1) = "\" And Len(Path) > 3
      Path = Left(Path, Len(Path) - 1)
    Wend
    ; Keep each root open without delete sharing for the server lifetime.
    *Root\Handle = CreateFile_(Path, #FILE_READ_ATTRIBUTES, #FILE_SHARE_READ | #FILE_SHARE_WRITE, 0, #OPEN_EXISTING, #FILE_FLAG_BACKUP_SEMANTICS | #OpenReparsePointFlag, 0)
    If *Root\Handle = -1
      LastError = Kind + ": cannot open directory."
      ProcedureReturn #False
    EndIf
    If GetFileType_(*Root\Handle) <> #FILE_TYPE_DISK Or Not GetFileInformationByHandle_(*Root\Handle, @Info)
      LastError = Kind + ": cannot inspect directory."
      ProcedureReturn #False
    EndIf
    If Not (Info\dwFileAttributes & #FILE_ATTRIBUTE_DIRECTORY) Or (Info\dwFileAttributes & #FILE_ATTRIBUTE_REPARSE_POINT)
      LastError = Kind + ": regular directory required, not a reparse point."
      ProcedureReturn #False
    EndIf
    *Root\Prefix = CanonicalPath(*Root\Handle)
    If Left(*Root\Prefix, 4) <> "\\?\" Or Mid(*Root\Prefix, 6, 2) <> ":\" Or Len(*Root\Prefix) <= 7
      LastError = Kind + ": invalid canonical directory (drive roots and UNC excluded)."
      ProcedureReturn #False
    EndIf
    If Right(*Root\Prefix, 1) <> "\"
      *Root\Prefix + "\"
    EndIf
    ProcedureReturn #True
  EndProcedure

  Procedure.i ValidateRuntime(*Instance.ServerState)
    Protected AppPrefixLower.s = LCase(*Instance\DocumentRoot\Prefix)
    Protected RuntimePrefixLower.s = LCase(*Instance\JavaScriptRoot\Prefix)
    Protected Marker.s, Attributes.l, Index.i
    Protected IsAppRuntime.i, IsInstalledRuntime.i

    ; The public URL alias is /spiderbasic/libraries/javascript/.
    ; Accept either that directory inside the export or the explicit
    ; Libraries\JavaScript directory of the matching SpiderBasic installation.
    If Left(RuntimePrefixLower, Len(AppPrefixLower)) = AppPrefixLower
      If Mid(RuntimePrefixLower, Len(AppPrefixLower) + 1) = "spiderbasic\libraries\javascript\"
        IsAppRuntime = #True
      EndIf
    Else
      ; The installation runtime must be a separate, non-ancestor directory.
      If Right(RuntimePrefixLower, Len("\libraries\javascript\")) = "\libraries\javascript\" And
         Left(AppPrefixLower, Len(RuntimePrefixLower)) <> RuntimePrefixLower
        IsInstalledRuntime = #True
      EndIf
    EndIf

    If Not (IsAppRuntime Or IsInstalledRuntime)
      LastError = "Runtime root must be the app spiderbasic\libraries\javascript directory or an installed Libraries\JavaScript directory."
      ProcedureReturn #False
    EndIf

    For Index = 1 To 4
      Marker = StringField("platform.js|init.js|main.js|dojo\dojo.js", Index, "|")
      Attributes = GetFileAttributes_(*Instance\JavaScriptRoot\Prefix + Marker)
      If Attributes = -1 Or (Attributes & (#FILE_ATTRIBUTE_DIRECTORY | #FILE_ATTRIBUTE_REPARSE_POINT))
        LastError = "Missing or invalid SpiderBasic runtime asset: " + Marker
        ProcedureReturn #False
      EndIf
    Next
    ProcedureReturn #True
  EndProcedure

  Procedure.i CountClientsForServer(ServerID.i)
    Protected Count.i
    ForEach Clients()
      If Clients()\ServerID = ServerID
        Count + 1
      EndIf
    Next
    ProcedureReturn Count
  EndProcedure

  Procedure DropClient(CloseConnection.i)
    If CloseConnection
      CloseNetworkConnection(Clients()\Connection)
    EndIf
    If Clients()\FileHandle
      CloseHandle_(Clients()\FileHandle)
    EndIf
    If Clients()\Buffer
      FreeMemory(Clients()\Buffer)
    EndIf
    DeleteMapElement(Clients())
  EndProcedure

  Procedure Stop(ServerID.i)
    If Not FindMapElement(Servers(), Str(ServerID))
      ProcedureReturn
    EndIf
    ForEach Clients()
      If Clients()\ServerID = ServerID
        DropClient(#True)
      EndIf
    Next
    If Servers()\Server
      CloseNetworkServer(Servers()\Server)
    EndIf
    CloseRoot(@Servers()\DocumentRoot)
    CloseRoot(@Servers()\JavaScriptRoot)
    DeleteMapElement(Servers(), Str(ServerID))
    If MapSize(Servers()) = 0 And KernelLibrary
      CloseLibrary(KernelLibrary)
      KernelLibrary = 0
      FinalPath = 0
    EndIf
  EndProcedure

  Procedure StopAll()
    Protected ServerID.i
    While MapSize(Servers()) > 0
      ServerID = 0
      ForEach Servers()
        ServerID = Val(MapKey(Servers()))
        Break
      Next
      If ServerID = 0
        Break
      EndIf
      Stop(ServerID)
    Wend
  EndProcedure

  Procedure ReleaseKernelIfIdle()
    If MapSize(Servers()) = 0 And KernelLibrary
      CloseLibrary(KernelLibrary)
      KernelLibrary = 0
      FinalPath = 0
    EndIf
  EndProcedure

  Procedure.i Start(RootPath.s, RequestedPort.i = 19080, RuntimePath.s = "")
    Protected FirstPort.i, LastPort.i, Candidate.i, ServerID.i, Key.s
    Protected *Instance.ServerState
    LastStartError = ""
    If RequestedPort < 0 Or RequestedPort > 65000
      LastStartError = "Port must be 0 (automatic) or 1-65000."
      ProcedureReturn 0
    EndIf

    If Not FinalPath
      KernelLibrary = OpenLibrary(#PB_Any, "kernel32.dll")
      If KernelLibrary
        FinalPath = GetFunction(KernelLibrary, "GetFinalPathNameByHandleW")
      EndIf
    EndIf
    If Not FinalPath
      LastStartError = "Cannot resolve Windows canonical path API."
      If KernelLibrary
        CloseLibrary(KernelLibrary)
        KernelLibrary = 0
      EndIf
      ProcedureReturn 0
    EndIf

    ServerID = NextServerID
    NextServerID + 1
    Key = Str(ServerID)
    If Not AddMapElement(Servers(), Key)
      LastStartError = "Cannot allocate server instance."
      ReleaseKernelIfIdle()
      ProcedureReturn 0
    EndIf
    *Instance = @Servers()
    If Not OpenRoot(RootPath, "Document root", @*Instance\DocumentRoot)
      LastStartError = LastError
      CloseRoot(@*Instance\DocumentRoot)
      DeleteMapElement(Servers(), Key)
      ReleaseKernelIfIdle()
      ProcedureReturn 0
    EndIf
    If RuntimePath <> ""
      If Not OpenRoot(RuntimePath, "Runtime root", @*Instance\JavaScriptRoot)
        LastStartError = LastError
        CloseRoot(@*Instance\DocumentRoot)
        CloseRoot(@*Instance\JavaScriptRoot)
        DeleteMapElement(Servers(), Key)
        ReleaseKernelIfIdle()
        ProcedureReturn 0
      EndIf
      If Not ValidateRuntime(*Instance)
        LastStartError = LastError
        CloseRoot(@*Instance\DocumentRoot)
        CloseRoot(@*Instance\JavaScriptRoot)
        DeleteMapElement(Servers(), Key)
        ReleaseKernelIfIdle()
        ProcedureReturn 0
      EndIf
    EndIf

    FirstPort = RequestedPort
    LastPort = RequestedPort
    If RequestedPort = 0
      FirstPort = #AutoFirstPort
      LastPort = #AutoLastPort
    EndIf
    For Candidate = FirstPort To LastPort
      *Instance\Server = CreateNetworkServer(#PB_Any, Candidate, #PB_Network_TCP | #PB_Network_IPv4, "127.0.0.1")
      If *Instance\Server
        *Instance\ActivePort = Candidate
        ProcedureReturn ServerID
      EndIf
    Next
    LastStartError = "Cannot bind 127.0.0.1:" + Str(FirstPort) + "-" + Str(LastPort)
    CloseRoot(@*Instance\DocumentRoot)
    CloseRoot(@*Instance\JavaScriptRoot)
    DeleteMapElement(Servers(), Key)
    ReleaseKernelIfIdle()
    ProcedureReturn 0
  EndProcedure

  Procedure.i IsRunning(ServerID.i)
    If FindMapElement(Servers(), Str(ServerID))
      ProcedureReturn Bool(Servers()\Server <> 0)
    EndIf
    ProcedureReturn #False
  EndProcedure

  Procedure.i GetPort(ServerID.i)
    If FindMapElement(Servers(), Str(ServerID))
      ProcedureReturn Servers()\ActivePort
    EndIf
    ProcedureReturn 0
  EndProcedure

  Procedure.s GetURL(ServerID.i)
    If FindMapElement(Servers(), Str(ServerID)) And Servers()\Server
      ProcedureReturn "http://127.0.0.1:" + Str(Servers()\ActivePort) + "/"
    EndIf
    ProcedureReturn ""
  EndProcedure

  Procedure.s OriginForURL(URL.s)
    Protected Base.s
    ForEach Servers()
      If Servers()\Server
        Base = "http://127.0.0.1:" + Str(Servers()\ActivePort) + "/"
        If Left(URL, Len(Base)) = Base
          ProcedureReturn Left(Base, Len(Base) - 1)
        EndIf
      EndIf
    Next
    ProcedureReturn ""
  EndProcedure

  Procedure.s GetLastError(ServerID.i)
    If FindMapElement(Servers(), Str(ServerID))
      ProcedureReturn Servers()\LastError
    EndIf
    ProcedureReturn LastStartError
  EndProcedure

  Procedure.i HexDigit(Value.s)
    ProcedureReturn FindString("0123456789ABCDEF", UCase(Value)) - 1
  EndProcedure

  ; Deliberately limited URI path grammar in this baseline. Decode once,
  ; refuse encoded delimiters, Windows special names and dot/hidden segments.
  ; The local document root itself is Unicode; URL segments are ASCII.
  Procedure.s RelativePath(Target.s)
    Protected Path.s, Decoded.s, Segment.s, Base.s, Result.s
    Protected Pos.i, Code.i, Hi.i, Lo.i, Count.i
    Path = StringField(Target, 1, "?")
    If Left(Path, 1) <> "/" Or Left(Path, 2) = "//"
      ProcedureReturn ""
    EndIf
    If Right(Path, 1) = "/"
      Path + "index.html"
    EndIf
    Pos = 2
    While Pos <= Len(Path)
      Code = Asc(Mid(Path, Pos, 1))
      If Code = 37
        If Pos + 2 > Len(Path)
          ProcedureReturn ""
        EndIf
        Hi = HexDigit(Mid(Path, Pos + 1, 1))
        Lo = HexDigit(Mid(Path, Pos + 2, 1))
        If Hi < 0 Or Lo < 0
          ProcedureReturn ""
        EndIf
        Code = Hi * 16 + Lo
        If Code = 47 ; encoded slash
          ProcedureReturn ""
        EndIf
        Pos + 2
      EndIf
      If Code < 32 Or Code > 126
        ProcedureReturn ""
      EndIf
      If Not FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.~ ()+@,=/", Chr(Code))
        ProcedureReturn ""
      EndIf
      Decoded + Chr(Code)
      Pos + 1
    Wend
    Count = CountString(Decoded, "/") + 1
    For Pos = 1 To Count
      Segment = StringField(Decoded, Pos, "/")
      If Segment = "" Or Left(Segment, 1) = "." Or Left(Segment, 1) = " " Or Right(Segment, 1) = "." Or Right(Segment, 1) = " "
        ProcedureReturn ""
      EndIf
      Base = UCase(RTrim(StringField(Segment, 1, ".")))
      Select Base
        Case "CON", "PRN", "AUX", "NUL", "COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9", "LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9"
          ProcedureReturn ""
      EndSelect
      If Result <> ""
        Result + "\"
      EndIf
      Result + Segment
    Next
    ProcedureReturn Result
  EndProcedure

  Procedure.s MimeType(Filename.s)
    Select LCase(GetExtensionPart(Filename))
      Case "html", "htm": ProcedureReturn "text/html; charset=utf-8"
      Case "js", "mjs": ProcedureReturn "text/javascript; charset=utf-8"
      Case "css": ProcedureReturn "text/css; charset=utf-8"
      Case "json", "map": ProcedureReturn "application/json"
      Case "webmanifest": ProcedureReturn "application/manifest+json"
      Case "wasm": ProcedureReturn "application/wasm"
      Case "svg": ProcedureReturn "image/svg+xml"
      Case "png": ProcedureReturn "image/png"
      Case "jpg", "jpeg": ProcedureReturn "image/jpeg"
      Case "webp": ProcedureReturn "image/webp"
      Case "gif": ProcedureReturn "image/gif"
      Case "ico", "cur": ProcedureReturn "image/x-icon"
      Case "eot": ProcedureReturn "application/vnd.ms-fontobject"
      Case "woff": ProcedureReturn "font/woff"
      Case "woff2": ProcedureReturn "font/woff2"
      Case "ttf": ProcedureReturn "font/ttf"
      Case "otf": ProcedureReturn "font/otf"
      Case "mp3": ProcedureReturn "audio/mpeg"
      Case "ogg": ProcedureReturn "audio/ogg"
      Case "wav": ProcedureReturn "audio/wav"
      Case "mp4": ProcedureReturn "video/mp4"
      Case "webm": ProcedureReturn "video/webm"
      Case "bin", "data": ProcedureReturn "application/octet-stream"
      Case "txt": ProcedureReturn "text/plain; charset=utf-8"
    EndSelect
    ProcedureReturn ""
  EndProcedure

  Procedure QueueReply(Status.s, ContentType.s, Length.q)
    Protected Header.s
    Header = "HTTP/1.1 " + Status + #CRLF$ +
             "Content-Type: " + ContentType + #CRLF$ +
             "Content-Length: " + Str(Length) + #CRLF$ +
             "Connection: close" + #CRLF$ +
             "Cache-Control: no-store" + #CRLF$ +
             "X-Content-Type-Options: nosniff" + #CRLF$ +
             "Cross-Origin-Resource-Policy: same-origin" + #CRLF$
    If Status = "405 Method Not Allowed"
      Header + "Allow: GET, HEAD" + #CRLF$
    EndIf
    Header + #CRLF$
    PokeS(Clients()\Buffer, Header, -1, #PB_Ascii)
    Clients()\Used = Len(Header)
    Clients()\Sent = 0
    Clients()\Reply = #True
    Clients()\Stamp = ElapsedMilliseconds()
  EndProcedure

  Procedure ErrorReply(Status.s)
    QueueReply(Status, "text/plain", 0)
  EndProcedure

  Procedure ServeFile(Target.s, HeadOnly.i)
    Protected Relative.s = RelativePath(Target)
    Protected Mime.s, Actual.s, Expected.s, Prefix.s, Handle.i, Length.q
    Protected Info.BY_HANDLE_FILE_INFORMATION
    If Relative = ""
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf
    ; A complete SpiderBasic export already contains its runtime below
    ; the app root (for example /spiderbasic/platform.js). Serve that tree
    ; directly. Use the explicit runtime alias only for legacy HTML exports
    ; whose /spiderbasic/libraries/javascript/ assets come from the IDE install.
    Prefix = Servers()\DocumentRoot\Prefix
    If LCase(Left(Relative, Len(#RuntimeNamespace))) = #RuntimeNamespace And Servers()\JavaScriptRoot\Prefix <> ""
      If LCase(Left(Relative, Len(#RuntimeAlias))) <> #RuntimeAlias
        ErrorReply("404 Not Found")
        ProcedureReturn
      EndIf
      Relative = Mid(Relative, Len(#RuntimeAlias) + 1)
      If Relative = ""
        ErrorReply("404 Not Found")
        ProcedureReturn
      EndIf
      Prefix = Servers()\JavaScriptRoot\Prefix
    EndIf
    Mime = MimeType(Relative)
    If Mime = ""
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf

    ; Open once, validate and read the SAME handle. No reopen by path.
    ; Deny final reparse points, non-disk files, and multi-linked files.
    Expected = Prefix + Relative
    Handle = CreateFile_(Expected, #GENERIC_READ, #FILE_SHARE_READ, 0, #OPEN_EXISTING, #OpenReparsePointFlag, 0)
    If Handle = -1
      ErrorReply("404 Not Found")
      ProcedureReturn
    EndIf
    If GetFileType_(Handle) <> #FILE_TYPE_DISK Or Not GetFileInformationByHandle_(Handle, @Info)
      CloseHandle_(Handle)
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf
    Actual = CanonicalPath(Handle)
    ; Require the exact normalized path, not just a lexical prefix. This
    ; also denies short-name aliases and redirects to other directories.
    ; Requests must use the actual filename casing in this baseline.
    If Actual = ""
      CloseHandle_(Handle)
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf
    If CompareMemoryString(@Actual, @Expected, #PB_String_CaseSensitive) <> #PB_String_Equal
      CloseHandle_(Handle)
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf
    If (Info\dwFileAttributes & (#FILE_ATTRIBUTE_REPARSE_POINT | #FILE_ATTRIBUTE_DIRECTORY | #FILE_ATTRIBUTE_HIDDEN | #FILE_ATTRIBUTE_SYSTEM)) Or Info\nNumberOfLinks <> 1
      CloseHandle_(Handle)
      ErrorReply("403 Forbidden")
      ProcedureReturn
    EndIf
    If Info\nFileSizeHigh <> 0 Or Info\nFileSizeLow < 0 Or Info\nFileSizeLow > #MaxFileSize
      CloseHandle_(Handle)
      ErrorReply("413 Content Too Large")
      ProcedureReturn
    EndIf
    Length = Info\nFileSizeLow
    QueueReply("200 OK", Mime, Length)
    If HeadOnly Or Length = 0
      CloseHandle_(Handle)
    Else
      Clients()\FileHandle = Handle
      Clients()\Remaining = Length
    EndIf
  EndProcedure

  Procedure.i HeaderNameValid(Name.s)
    Protected Pos.i
    If Name = ""
      ProcedureReturn #False
    EndIf
    For Pos = 1 To Len(Name)
      If Not FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!#$%&'*+-.^_`|~", Mid(Name, Pos, 1))
        ProcedureReturn #False
      EndIf
    Next
    ProcedureReturn #True
  EndProcedure

  Procedure HandleRequest(Raw.s)
    Protected Line.s, Method.s, Target.s, Version.s, Name.s, Value.s, Host.s
    Protected Colon.i, Index.i, HostCount.i, LengthCount.i, InvalidBody.i
    Line = StringField(Raw, 1, #CRLF$)
    Method = StringField(Line, 1, " ")
    Target = StringField(Line, 2, " ")
    Version = StringField(Line, 3, " ")
    If Target = "" Or CountString(Line, " ") <> 2 Or (Version <> "HTTP/1.1" And Version <> "HTTP/1.0")
      ErrorReply("400 Bad Request")
      ProcedureReturn
    EndIf
    If FindString(Line, Chr(9)) Or FindString(Line, Chr(13)) Or FindString(Line, Chr(10))
      ErrorReply("400 Bad Request")
      ProcedureReturn
    EndIf
    For Index = 2 To CountString(Raw, #CRLF$)
      Line = StringField(Raw, Index, #CRLF$)
      Colon = FindString(Line, ":")
      If Colon <= 1 Or FindString(Line, Chr(13)) Or FindString(Line, Chr(10))
        ErrorReply("400 Bad Request")
        ProcedureReturn
      EndIf
      Name = Left(Line, Colon - 1)
      If Not HeaderNameValid(Name)
        ErrorReply("400 Bad Request")
        ProcedureReturn
      EndIf
      Value = Trim(ReplaceString(Mid(Line, Colon + 1), Chr(9), " "))
      Select LCase(Name)
        Case "host"
          HostCount + 1
          Host = Value
        Case "content-length"
          LengthCount + 1
          If Value <> "0"
            InvalidBody = #True
          EndIf
        Case "transfer-encoding"
          InvalidBody = #True
      EndSelect
    Next
    ; Restrict the Host (including port), even for HTTP/1.0, to prevent
    ; serving requests addressed to arbitrary DNS names.
    If HostCount <> 1 Or Host <> "127.0.0.1:" + Str(Servers()\ActivePort) Or InvalidBody Or LengthCount > 1
      ErrorReply("400 Bad Request")
      ProcedureReturn
    EndIf
    If Method <> "GET" And Method <> "HEAD"
      ErrorReply("405 Method Not Allowed")
      ProcedureReturn
    EndIf
    ServeFile(Target, Bool(Method = "HEAD"))
  EndProcedure

  Procedure ReceiveRequest()
    Protected Received.i, Pos.i, Code.i, HeaderEnd.i, Raw.s
    If Clients()\Reply
      ; No pipelining, upgrades, or request body.
      DropClient(#True)
      ProcedureReturn
    EndIf
    Received = ReceiveNetworkData(Clients()\Connection, Clients()\Buffer + Clients()\Used, #BufferSize - Clients()\Used)
    If Received <= 0
      DropClient(#True)
      ProcedureReturn
    EndIf
    For Pos = Clients()\Used To Clients()\Used + Received - 1
      Code = PeekA(Clients()\Buffer + Pos)
      If (Code < 32 And Code <> 9 And Code <> 10 And Code <> 13) Or Code > 126
        ErrorReply("400 Bad Request")
        ProcedureReturn
      EndIf
    Next
    Clients()\Used + Received
    Raw = PeekS(Clients()\Buffer, Clients()\Used, #PB_Ascii)
    HeaderEnd = FindString(Raw, #CRLF$ + #CRLF$)
    If HeaderEnd
      If HeaderEnd + 3 <> Len(Raw)
        ErrorReply("400 Bad Request")
      Else
        HandleRequest(Left(Raw, HeaderEnd + 1))
      EndIf
    ElseIf Clients()\Used = #BufferSize
      ErrorReply("431 Request Header Fields Too Large")
    EndIf
  EndProcedure

  Procedure SendReply()
    Protected Count.i, Want.l, ReadCount.l
    If Clients()\Sent = Clients()\Used
      If Clients()\Remaining = 0
        DropClient(#True)
        ProcedureReturn
      EndIf
      Want = #BufferSize
      If Clients()\Remaining < Want
        Want = Clients()\Remaining
      EndIf
      ReadCount = 0
      If Not ReadFile_(Clients()\FileHandle, Clients()\Buffer, Want, @ReadCount, 0) Or ReadCount <= 0 Or ReadCount > Want
        DropClient(#True)
        ProcedureReturn
      EndIf
      Clients()\Remaining - ReadCount
      Clients()\Used = ReadCount
      Clients()\Sent = 0
    EndIf
    Count = SendNetworkData(Clients()\Connection, Clients()\Buffer + Clients()\Sent, Clients()\Used - Clients()\Sent)
    If Count < 0
      DropClient(#True)
      ProcedureReturn
    EndIf
    If Count > 0
      Clients()\Sent + Count
      Clients()\Stamp = ElapsedMilliseconds()
    EndIf
  EndProcedure

  Procedure Pump()
    Protected Event.i, Connection.i, Key.s, Index.i, Now.q, ServerID.i
    ; Process each listener separately. Client keys include the server ID because
    ; PureBasic connection handles are not assumed to be globally unique.
    ForEach Servers()
      If Servers()\Server
        ServerID = Val(MapKey(Servers()))
        For Index = 1 To 32
          Event = NetworkServerEvent(Servers()\Server)
          If Event = #PB_NetworkEvent_None
            Break
          EndIf
          Connection = EventClient()
          Key = Str(ServerID) + "_" + Str(Connection)
          Select Event
            Case #PB_NetworkEvent_Connect
              If FindMapElement(Clients(), Key)
                DropClient(#False)
              EndIf
              If CountClientsForServer(ServerID) >= #MaxClients
                CloseNetworkConnection(Connection)
              ElseIf AddMapElement(Clients(), Key)
                Clients()\ServerID = ServerID
                Clients()\Connection = Connection
                Clients()\Buffer = AllocateMemory(#BufferSize)
                Clients()\Stamp = ElapsedMilliseconds()
                If Not Clients()\Buffer
                  DropClient(#True)
                EndIf
              Else
                CloseNetworkConnection(Connection)
              EndIf
            Case #PB_NetworkEvent_Data
              If FindMapElement(Clients(), Key)
                ReceiveRequest()
              EndIf
            Case #PB_NetworkEvent_Disconnect
              If FindMapElement(Clients(), Key)
                DropClient(#False)
              EndIf
          EndSelect
        Next
        Now = ElapsedMilliseconds()
        ForEach Clients()
          If Clients()\ServerID = ServerID
            If Clients()\Reply
              If Now - Clients()\Stamp >= #SendTimeout
                DropClient(#True)
              Else
                SendReply()
              EndIf
            ElseIf Now - Clients()\Stamp >= #HeaderTimeout
              DropClient(#True)
            EndIf
          EndIf
        Next
      EndIf
    Next
  EndProcedure
EndModule

; IDE Options = PureBasic 6.50 (Windows - x86)
; CursorPosition = 91
; FirstLine = 66
; Folding = ----
; EnableXP
; DPIAware
; Executable = ..\WebServer.exe