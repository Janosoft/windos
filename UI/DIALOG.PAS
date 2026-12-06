unit Dialog;

interface

uses Crt;

const
  { Caracteres ASCII extendido (CP437) - bordes simples }
  CH_VERT       = #179;
  CH_DER_T      = #180;
  CH_ESQ_SD     = #191;
  CH_ESQ_II     = #192;
  CH_ARR_T      = #193;
  CH_ABA_T      = #194;
  CH_IZQ_T      = #195;
  CH_HORIZ      = #196;
  CH_CRUZ       = #197;
  CH_ESQ_ID     = #217;
  CH_ESQ_SI     = #218;

  ANCHO_MIN     = 22;
  ALTO_MIN      = 5;
  ANCHO_DEF_MAX = 50;
  MAX_LINEAS    = 18;

  BTN_NINGUNO   = 0;
  BTN_PRIMERO   = 1;
  BTN_SEGUNDO   = 2;

type
  TCartel = object
    X, Y: Integer;
    Ancho, Alto: Integer;
    AnchoFijo: Integer;
    Titulo: string[60];
    Texto: string;
    Centrado: Boolean;
    ColorBorde: Byte;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorTitulo: Byte;
    Lineas: array[1..MAX_LINEAS] of string[80];
    CantLineas: Integer;

    constructor Init(ATitulo, ATexto: string);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetCentrado(ACentrado: Boolean);
    procedure SetAncho(AAncho: Integer);
    procedure SetColores(ABorde, AFondo, ATexto, ATitulo: Byte);
    function AnchoMinimoRequerido: Integer; virtual;
    function AltoContenidoExtra: Integer; virtual;
    procedure CalcularDimensiones; virtual;
    procedure DibujarContenidoExtra(YInicio: Integer); virtual;
    procedure Dibujar; virtual;
  end;

  TCartelBoton = object(TCartel)
    TextoBtn: string[20];
    ColorBtnFondo: Byte;
    ColorBtnTexto: Byte;

    constructor Init(ATitulo, ATexto: string);
    procedure SetTextoBoton(ATexto: string);
    procedure SetColoresBoton(AFondo, ATexto: Byte);
    function AnchoMinimoRequerido: Integer; virtual;
    function AltoContenidoExtra: Integer; virtual;
    procedure DibujarContenidoExtra(YInicio: Integer); virtual;
    function Ejecutar: Byte; virtual;
  end;

  TCartelDosBotones = object(TCartel)
    TextoBtn1: string[20];
    TextoBtn2: string[20];
    Seleccion: Byte;
    ColorBtnFondo: Byte;
    ColorBtnTexto: Byte;
    ColorBtnSelFondo: Byte;
    ColorBtnSelTexto: Byte;

    constructor Init(ATitulo, ATexto: string);
    procedure SetTextoBotones(ABtn1, ABtn2: string);
    procedure SetSeleccionInicial(ASeleccion: Byte);
    procedure SetColoresBotones(AFondo, ATexto, ASelFondo, ASelTexto: Byte);
    function AnchoMinimoRequerido: Integer; virtual;
    function AltoContenidoExtra: Integer; virtual;
    procedure DibujarContenidoExtra(YInicio: Integer); virtual;
    function Ejecutar: Byte; virtual;
  end;

implementation

function MaxInt(A, B: Integer): Integer;
begin
  if A > B then MaxInt := A else MaxInt := B;
end;

type
  TPantallaBuf = array[0..1999] of Word;
  PPantallaBuf = ^TPantallaBuf;

function GuardarRectangulo(X, Y, Ancho, Alto: Integer): PPantallaBuf;
var
  Buf: PPantallaBuf;
  SegVid, OfsVid: Word;
  AnchoPant, Fila, Col, Idx, Cant: Integer;
begin
  Cant := Ancho * Alto;
  if (Cant <= 0) or (Cant > 2000) then
  begin
    GuardarRectangulo := nil;
    Exit;
  end;
  GetMem(Buf, Cant * SizeOf(Word));
  if LastMode = Mono then SegVid := $B000 else SegVid := $B800;
  AnchoPant := Lo(WindMax) + 1;
  Idx := 0;
  for Fila := 0 to Alto - 1 do
    for Col := 0 to Ancho - 1 do
    begin
      OfsVid := ((Y - 1 + Fila) * AnchoPant + (X - 1 + Col)) * 2;
      Buf^[Idx] := MemW[SegVid:OfsVid];
      Inc(Idx);
    end;
  GuardarRectangulo := Buf;
end;

procedure RestaurarRectangulo(X, Y, Ancho, Alto: Integer;
  var Buf: PPantallaBuf);
var
  SegVid, OfsVid: Word;
  AnchoPant, Fila, Col, Idx: Integer;
begin
  if Buf = nil then Exit;
  if LastMode = Mono then SegVid := $B000 else SegVid := $B800;
  AnchoPant := Lo(WindMax) + 1;
  Idx := 0;
  for Fila := 0 to Alto - 1 do
    for Col := 0 to Ancho - 1 do
    begin
      OfsVid := ((Y - 1 + Fila) * AnchoPant + (X - 1 + Col)) * 2;
      MemW[SegVid:OfsVid] := Buf^[Idx];
      Inc(Idx);
    end;
  FreeMem(Buf, Ancho * Alto * SizeOf(Word));
  Buf := nil;
end;

function MinInt(A, B: Integer): Integer;
begin
  if A < B then MinInt := A else MinInt := B;
end;

function RepetirChar(C: Char; N: Integer): string;
var
  S: string;
  I: Integer;
begin
  if N <= 0 then
  begin
    RepetirChar := '';
    Exit;
  end;
  if N > 255 then N := 255;
  S[0] := Chr(N);
  for I := 1 to N do
    S[I] := C;
  RepetirChar := S;
end;

function RellenarDer(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarDer := Copy(S, 1, Ancho)
  else
    RellenarDer := S + RepetirChar(' ', Ancho - Length(S));
end;

function CentrarTexto(S: string; Ancho: Integer): string;
var
  Izq, Der: Integer;
begin
  if Length(S) >= Ancho then
  begin
    CentrarTexto := Copy(S, 1, Ancho);
    Exit;
  end;
  Izq := (Ancho - Length(S)) div 2;
  Der := Ancho - Length(S) - Izq;
  CentrarTexto := RepetirChar(' ', Izq) + S + RepetirChar(' ', Der);
end;

procedure DibujarFilaMarco(X, Y, Ancho: Integer;
  Izq, Medio, Der: Char; ColorBorde, ColorFondo: Byte);
begin
  GotoXY(X, Y);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(Izq, RepetirChar(Medio, Ancho - 2), Der);
end;

procedure DibujarFilaInterior(X, Y, Ancho: Integer; Contenido: string;
  ColorBorde, ColorFondo, ColorTexto: Byte);
begin
  GotoXY(X, Y);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(CH_VERT);
  TextColor(ColorTexto);
  Write(' ', RellenarDer(Contenido, Ancho - 4), ' ');
  TextColor(ColorBorde);
  Write(CH_VERT);
end;

{ ======================== TCartel ======================== }

constructor TCartel.Init(ATitulo, ATexto: string);
begin
  Titulo := ATitulo;
  Texto := ATexto;
  Centrado := True;
  X := 1;
  Y := 1;
  AnchoFijo := 0;
  Ancho := ANCHO_MIN;
  Alto := ALTO_MIN;
  ColorBorde := White;
  ColorFondo := Blue;
  ColorTexto := LightGray;
  ColorTitulo := Yellow;
  CantLineas := 0;
end;

destructor TCartel.Done;
begin
end;

procedure TCartel.SetPosicion(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
  Centrado := False;
end;

procedure TCartel.SetCentrado(ACentrado: Boolean);
begin
  Centrado := ACentrado;
end;

procedure TCartel.SetAncho(AAncho: Integer);
begin
  AnchoFijo := AAncho;
end;

procedure TCartel.SetColores(ABorde, AFondo, ATexto, ATitulo: Byte);
begin
  ColorBorde := ABorde;
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorTitulo := ATitulo;
end;

function TCartel.AnchoMinimoRequerido: Integer;
var
  MinTitulo: Integer;
begin
  MinTitulo := 0;
  if Titulo <> '' then
    MinTitulo := Length(Titulo) + 4;
  AnchoMinimoRequerido := MaxInt(ANCHO_MIN, MinTitulo);
end;

function TCartel.AltoContenidoExtra: Integer;
begin
  AltoContenidoExtra := 0;
end;

procedure TCartel.CalcularDimensiones;
var
  AnchoPant, AltoPant: Integer;
  AnchoMax, AnchoReq, AnchoInterno: Integer;
  PosActual, LenTexto, Corte, I: Integer;
  LineaTmp: string;
  Ch: Char;
begin
  AnchoPant := Lo(WindMax) + 1;
  AltoPant := Hi(WindMax) + 1;
  AnchoMax := MaxInt(ANCHO_MIN, AnchoPant - 2);

  AnchoReq := AnchoMinimoRequerido;
  if AnchoFijo > 0 then
    Ancho := MaxInt(AnchoReq, AnchoFijo)
  else
  begin
    if Texto <> '' then
      Ancho := MaxInt(AnchoReq, MinInt(ANCHO_DEF_MAX, Length(Texto) + 4))
    else
      Ancho := AnchoReq;
  end;
  Ancho := MinInt(Ancho, AnchoMax);
  AnchoInterno := MaxInt(1, Ancho - 4);

  { Envolver texto en lineas }
  CantLineas := 0;
  LenTexto := Length(Texto);
  PosActual := 1;

  while (PosActual <= LenTexto) and (CantLineas < MAX_LINEAS) do
  begin
    LineaTmp := '';
    while PosActual <= LenTexto do
    begin
      Ch := Texto[PosActual];
      if Ch = #13 then
      begin
        Inc(PosActual);
        if (PosActual <= LenTexto) and (Texto[PosActual] = #10) then
          Inc(PosActual);
        Break;
      end
      else if Ch = #10 then
      begin
        Inc(PosActual);
        Break;
      end;

      LineaTmp := LineaTmp + Ch;
      Inc(PosActual);

      if Length(LineaTmp) > AnchoInterno then
      begin
        Corte := Length(LineaTmp);
        while (Corte > 1) and (LineaTmp[Corte] <> ' ') do
          Dec(Corte);

        if Corte > 1 then
        begin
          { Retroceder PosActual para retomar despues del espacio }
          PosActual := PosActual - (Length(LineaTmp) - Corte);
          LineaTmp := Copy(LineaTmp, 1, Corte - 1);
        end
        else
        begin
          { Palabra mas larga que AnchoInterno: cortar exacto }
          Dec(PosActual);
          LineaTmp := Copy(LineaTmp, 1, AnchoInterno);
        end;
        Break;
      end;
    end;

    { Quitar espacios finales sobrantes }
    I := Length(LineaTmp);
    while (I > 0) and (LineaTmp[I] = ' ') do
      Dec(I);
    LineaTmp := Copy(LineaTmp, 1, I);

    Inc(CantLineas);
    Lineas[CantLineas] := LineaTmp;
  end;

  { Calcular alto total }
  Alto := 2 + MaxInt(1, CantLineas) + AltoContenidoExtra;
  if Titulo <> '' then
    Alto := Alto + 2;
  Alto := MaxInt(ALTO_MIN, Alto);
  Alto := MinInt(Alto, AltoPant);

  { Centrar en pantalla si corresponde }
  if Centrado then
  begin
    X := MaxInt(1, (AnchoPant - Ancho) div 2 + 1);
    Y := MaxInt(1, (AltoPant - Alto) div 2 + 1);
  end
  else
  begin
    X := MaxInt(1, MinInt(X, AnchoPant - Ancho + 1));
    Y := MaxInt(1, MinInt(Y, AltoPant - Alto + 1));
  end;
end;

procedure TCartel.DibujarContenidoExtra(YInicio: Integer);
begin
  { Base: sin contenido extra }
end;

procedure TCartel.Dibujar;
var
  CurY, I, YFinCuerpo: Integer;
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  CalcularDimensiones;

  DibujarFilaMarco(X, Y, Ancho, CH_ESQ_SI, CH_HORIZ, CH_ESQ_SD,
    ColorBorde, ColorFondo);
  CurY := Y + 1;

  if Titulo <> '' then
  begin
    DibujarFilaInterior(X, CurY, Ancho,
      CentrarTexto(Titulo, Ancho - 4),
      ColorBorde, ColorFondo, ColorTitulo);
    Inc(CurY);
    DibujarFilaMarco(X, CurY, Ancho, CH_IZQ_T, CH_HORIZ, CH_DER_T,
      ColorBorde, ColorFondo);
    Inc(CurY);
  end;

  for I := 1 to CantLineas do
  begin
    if CurY < Y + Alto - 1 - AltoContenidoExtra then
    begin
      DibujarFilaInterior(X, CurY, Ancho, Lineas[I],
        ColorBorde, ColorFondo, ColorTexto);
      Inc(CurY);
    end;
  end;

  YFinCuerpo := Y + Alto - 1 - AltoContenidoExtra;
  while CurY < YFinCuerpo do
  begin
    DibujarFilaInterior(X, CurY, Ancho, '',
      ColorBorde, ColorFondo, ColorTexto);
    Inc(CurY);
  end;

  if AltoContenidoExtra > 0 then
    DibujarContenidoExtra(CurY);

  DibujarFilaMarco(X, Y + Alto - 1, Ancho, CH_ESQ_II, CH_HORIZ, CH_ESQ_ID,
    ColorBorde, ColorFondo);
  TextAttr := AttrAnt;
end;

{ ===================== TCartelBoton ====================== }

constructor TCartelBoton.Init(ATitulo, ATexto: string);
begin
  inherited Init(ATitulo, ATexto);
  TextoBtn := 'Aceptar';
  ColorBtnFondo := Cyan;
  ColorBtnTexto := White;
end;

procedure TCartelBoton.SetTextoBoton(ATexto: string);
begin
  if ATexto <> '' then
    TextoBtn := ATexto;
end;

procedure TCartelBoton.SetColoresBoton(AFondo, ATexto: Byte);
begin
  ColorBtnFondo := AFondo;
  ColorBtnTexto := ATexto;
end;

function TCartelBoton.AnchoMinimoRequerido: Integer;
var
  AnchoBtn: Integer;
begin
  AnchoBtn := Length(TextoBtn) + 8; { '[ ' + Texto + ' ]' + margenes }
  AnchoMinimoRequerido := MaxInt(inherited AnchoMinimoRequerido, AnchoBtn);
end;

function TCartelBoton.AltoContenidoExtra: Integer;
begin
  AltoContenidoExtra := 2;
end;

procedure TCartelBoton.DibujarContenidoExtra(YInicio: Integer);
var
  Etiqueta: string;
  AnchoInt, Izq, Der: Integer;
begin
  DibujarFilaInterior(X, YInicio, Ancho, '',
    ColorBorde, ColorFondo, ColorTexto);

  Etiqueta := '[ ' + TextoBtn + ' ]';
  AnchoInt := Ancho - 4;
  Izq := MaxInt(0, (AnchoInt - Length(Etiqueta)) div 2);
  Der := MaxInt(0, AnchoInt - Length(Etiqueta) - Izq);

  GotoXY(X, YInicio + 1);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(CH_VERT, ' ', RepetirChar(' ', Izq));
  TextBackground(ColorBtnFondo);
  TextColor(ColorBtnTexto);
  Write(Etiqueta);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(RepetirChar(' ', Der), ' ', CH_VERT);
end;

function TCartelBoton.Ejecutar: Byte;
var
  Tecla: Char;
  Buf: PPantallaBuf;
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  CalcularDimensiones;
  Buf := GuardarRectangulo(X, Y, Ancho, Alto);
  Dibujar;
  repeat
    Tecla := ReadKey;
    if Tecla = #0 then
      Tecla := ReadKey;
  until (Tecla = #13) or (Tecla = #32) or (Tecla = #27);

  RestaurarRectangulo(X, Y, Ancho, Alto, Buf);
  TextAttr := AttrAnt;

  if Tecla = #27 then
    Ejecutar := BTN_NINGUNO
  else
    Ejecutar := BTN_PRIMERO;
end;

{ =================== TCartelDosBotones =================== }

constructor TCartelDosBotones.Init(ATitulo, ATexto: string);
begin
  inherited Init(ATitulo, ATexto);
  TextoBtn1 := 'No';
  TextoBtn2 := 'Si';
  Seleccion := BTN_SEGUNDO;
  ColorBtnFondo := Blue;
  ColorBtnTexto := LightGray;
  ColorBtnSelFondo := Cyan;
  ColorBtnSelTexto := White;
end;

procedure TCartelDosBotones.SetTextoBotones(ABtn1, ABtn2: string);
begin
  if ABtn1 <> '' then TextoBtn1 := ABtn1;
  if ABtn2 <> '' then TextoBtn2 := ABtn2;
end;

procedure TCartelDosBotones.SetSeleccionInicial(ASeleccion: Byte);
begin
  if (ASeleccion = BTN_PRIMERO) or (ASeleccion = BTN_SEGUNDO) then
    Seleccion := ASeleccion;
end;

procedure TCartelDosBotones.SetColoresBotones(AFondo, ATexto,
  ASelFondo, ASelTexto: Byte);
begin
  ColorBtnFondo := AFondo;
  ColorBtnTexto := ATexto;
  ColorBtnSelFondo := ASelFondo;
  ColorBtnSelTexto := ASelTexto;
end;

function TCartelDosBotones.AnchoMinimoRequerido: Integer;
var
  AnchoBtns: Integer;
begin
  { '[ ' + Btn1 + ' ]   [ ' + Btn2 + ' ]' + 4 de borde/margen }
  AnchoBtns := Length(TextoBtn1) + Length(TextoBtn2) + 15;
  AnchoMinimoRequerido := MaxInt(inherited AnchoMinimoRequerido, AnchoBtns);
end;

function TCartelDosBotones.AltoContenidoExtra: Integer;
begin
  AltoContenidoExtra := 2;
end;

procedure TCartelDosBotones.DibujarContenidoExtra(YInicio: Integer);
var
  Etiq1, Etiq2: string;
  TotalBtns, AnchoInt, Izq, Der: Integer;
begin
  DibujarFilaInterior(X, YInicio, Ancho, '',
    ColorBorde, ColorFondo, ColorTexto);

  Etiq1 := '[ ' + TextoBtn1 + ' ]';
  Etiq2 := '[ ' + TextoBtn2 + ' ]';
  TotalBtns := Length(Etiq1) + 3 + Length(Etiq2);
  AnchoInt := Ancho - 4;
  Izq := MaxInt(0, (AnchoInt - TotalBtns) div 2);
  Der := MaxInt(0, AnchoInt - TotalBtns - Izq);

  GotoXY(X, YInicio + 1);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(CH_VERT, ' ', RepetirChar(' ', Izq));

  if Seleccion = BTN_PRIMERO then
  begin
    TextBackground(ColorBtnSelFondo);
    TextColor(ColorBtnSelTexto);
  end
  else
  begin
    TextBackground(ColorBtnFondo);
    TextColor(ColorBtnTexto);
  end;
  Write(Etiq1);

  TextBackground(ColorFondo);
  Write('   ');

  if Seleccion = BTN_SEGUNDO then
  begin
    TextBackground(ColorBtnSelFondo);
    TextColor(ColorBtnSelTexto);
  end
  else
  begin
    TextBackground(ColorBtnFondo);
    TextColor(ColorBtnTexto);
  end;
  Write(Etiq2);

  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(RepetirChar(' ', Der), ' ', CH_VERT);
end;

function TCartelDosBotones.Ejecutar: Byte;
var
  Tecla: Char;
  YBotones: Integer;
  Buf: PPantallaBuf;
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  CalcularDimensiones;
  Buf := GuardarRectangulo(X, Y, Ancho, Alto);
  Dibujar;
  YBotones := Y + Alto - 3;

  repeat
    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #75, #72: { Izquierda / Arriba }
          begin
            Seleccion := BTN_PRIMERO;
            DibujarContenidoExtra(YBotones);
          end;
        #77, #80: { Derecha / Abajo }
          begin
            Seleccion := BTN_SEGUNDO;
            DibujarContenidoExtra(YBotones);
          end;
      end;
    end
    else if Tecla = #9 then { Tab }
    begin
      if Seleccion = BTN_PRIMERO then
        Seleccion := BTN_SEGUNDO
      else
        Seleccion := BTN_PRIMERO;
      DibujarContenidoExtra(YBotones);
    end;
  until (Tecla = #13) or (Tecla = #32) or (Tecla = #27);

  RestaurarRectangulo(X, Y, Ancho, Alto, Buf);
  TextAttr := AttrAnt;

  if Tecla = #27 then
    Ejecutar := BTN_NINGUNO
  else
    Ejecutar := Seleccion;
end;

end.

