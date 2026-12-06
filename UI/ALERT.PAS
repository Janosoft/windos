unit Alert;

interface

uses Crt;

const
  { Variantes estilo Bootstrap }
  ALR_SUCCESS   = 1;
  ALR_DANGER    = 2;
  ALR_WARNING   = 3;
  ALR_INFO      = 4;
  ALR_PRIMARY   = 5;
  ALR_SECONDARY = 6;

  { Bordes simples (iguales en CP437 y CP850) }
  ALR_VERT   = #179;
  ALR_ESQ_SD = #191;
  ALR_ESQ_II = #192;
  ALR_HORIZ  = #196;
  ALR_ESQ_ID = #217;
  ALR_ESQ_SI = #218;

type
  TAlert = object
    X, Y: Integer;
    Ancho, Alto: Integer;
    PosAuto: Boolean;
    Mensaje: string;
    Variante: Byte;
    ColorFondo: Byte;
    ColorTexto: Byte;

    constructor Init(AMensaje: string; AVariante: Byte);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetMensaje(AMensaje: string);
    procedure SetVariante(AVariante: Byte);
    procedure SetColores(AFondo, ATexto: Byte);
    procedure CalcularDimensiones;
    procedure Dibujar; virtual;
    procedure Mostrar(DuracionMs: Word); virtual;
    procedure Ejecutar; virtual;
  end;

implementation

type
  TPantallaBuf = array[0..1999] of Word;
  PPantallaBuf = ^TPantallaBuf;

function MaxInt(A, B: Integer): Integer;
begin
  if A > B then MaxInt := A else MaxInt := B;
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

{ ======================== TAlert ======================== }

constructor TAlert.Init(AMensaje: string; AVariante: Byte);
begin
  X := 1;
  Y := 1;
  PosAuto := True;
  Ancho := 20;
  Alto := 3;
  Mensaje := AMensaje;
  SetVariante(AVariante);
end;

destructor TAlert.Done;
begin
end;

procedure TAlert.SetPosicion(AX, AY: Integer);
begin
  X := MaxInt(1, AX);
  Y := MaxInt(1, AY);
  PosAuto := False;
end;

procedure TAlert.SetMensaje(AMensaje: string);
begin
  Mensaje := AMensaje;
end;

procedure TAlert.SetVariante(AVariante: Byte);
begin
  Variante := AVariante;
  case Variante of
    ALR_SUCCESS:
      begin
        ColorFondo := Green;
        ColorTexto := White;
      end;
    ALR_DANGER:
      begin
        ColorFondo := Red;
        ColorTexto := White;
      end;
    ALR_WARNING:
      begin
        ColorFondo := Brown;
        ColorTexto := Yellow;
      end;
    ALR_INFO:
      begin
        ColorFondo := Cyan;
        ColorTexto := Black;
      end;
    ALR_PRIMARY:
      begin
        ColorFondo := Blue;
        ColorTexto := White;
      end;
    ALR_SECONDARY:
      begin
        ColorFondo := LightGray;
        ColorTexto := Black;
      end;
  else
    begin
      Variante := ALR_INFO;
      ColorFondo := Cyan;
      ColorTexto := Black;
    end;
  end;
end;

procedure TAlert.SetColores(AFondo, ATexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
end;

procedure TAlert.CalcularDimensiones;
var
  AnchoPant, MaxAncho: Integer;
begin
  AnchoPant := Lo(WindMax) + 1;
  if PosAuto then
  begin
    MaxAncho := MaxInt(10, AnchoPant);
    Ancho := MinInt(MaxAncho, MaxInt(14, Length(Mensaje) + 4));
    X := MaxInt(1, AnchoPant - Ancho + 1);
    Y := 1;
  end
  else
  begin
    MaxAncho := MaxInt(10, AnchoPant - X + 1);
    Ancho := MinInt(MaxAncho, MaxInt(14, Length(Mensaje) + 4));
  end;
  Alto := 3;
end;

procedure TAlert.Dibujar;
var
  AttrAnt: Byte;
  TextoVis: string;
begin
  AttrAnt := TextAttr;
  CalcularDimensiones;

  TextoVis := Copy(Mensaje, 1, Ancho - 4);
  if Length(TextoVis) < Ancho - 4 then
    TextoVis := TextoVis + RepetirChar(' ', (Ancho - 4) - Length(TextoVis));

  TextBackground(ColorFondo);
  TextColor(ColorTexto);

  GotoXY(X, Y);
  Write(ALR_ESQ_SI, RepetirChar(ALR_HORIZ, Ancho - 2), ALR_ESQ_SD);

  GotoXY(X, Y + 1);
  Write(ALR_VERT, ' ', TextoVis, ' ', ALR_VERT);

  GotoXY(X, Y + 2);
  Write(ALR_ESQ_II, RepetirChar(ALR_HORIZ, Ancho - 2), ALR_ESQ_ID);

  TextAttr := AttrAnt;
end;

procedure TAlert.Mostrar(DuracionMs: Word);
var
  Buf: PPantallaBuf;
  Transcurrido: Word;
begin
  CalcularDimensiones;
  Buf := GuardarRectangulo(X, Y, Ancho, Alto);
  Dibujar;

  Transcurrido := 0;
  while (Transcurrido < DuracionMs) and (not KeyPressed) do
  begin
    Delay(50);
    Inc(Transcurrido, 50);
  end;
  if KeyPressed then
    if ReadKey = #0 then ReadKey;

  RestaurarRectangulo(X, Y, Ancho, Alto, Buf);
end;

procedure TAlert.Ejecutar;
var
  Buf: PPantallaBuf;
begin
  CalcularDimensiones;
  Buf := GuardarRectangulo(X, Y, Ancho, Alto);
  Dibujar;
  if ReadKey = #0 then ReadKey;
  RestaurarRectangulo(X, Y, Ancho, Alto, Buf);
end;

end.
