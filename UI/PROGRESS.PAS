unit Progress;

interface

uses Crt;

const
  { Variantes estilo Bootstrap }
  PRG_PRIMARY = 1;
  PRG_SUCCESS = 2;
  PRG_INFO    = 3;
  PRG_WARNING = 4;
  PRG_DANGER  = 5;

  { Caracteres de barra (iguales en CP437 y CP850) }
  PRG_LLENO = #219; { █ }
  PRG_VACIO = #176; { ░ }

type
  TProgress = object
    X, Y: Integer;
    Ancho: Integer;
    Valor, Maximo: LongInt;
    Etiqueta: string[40];
    MostrarPorcentaje: Boolean;
    Variante: Byte;
    ColorLleno: Byte;
    ColorVacio: Byte;
    ColorFondo: Byte;
    ColorTexto: Byte;

    constructor Init(AX, AY, AAncho: Integer; AMaximo: LongInt;
      AVariante: Byte);
    destructor Done; virtual;
    procedure SetEtiqueta(AEtiqueta: string);
    procedure SetMostrarPorcentaje(AMostrar: Boolean);
    procedure SetVariante(AVariante: Byte);
    procedure SetValor(AValor: LongInt);
    procedure Incrementar(APaso: LongInt);
    function Porcentaje: Integer;
    procedure Dibujar; virtual;
  end;

implementation

function MaxInt(A, B: Integer): Integer;
begin
  if A > B then MaxInt := A else MaxInt := B;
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

{ ======================== TProgress ======================== }

constructor TProgress.Init(AX, AY, AAncho: Integer; AMaximo: LongInt;
  AVariante: Byte);
begin
  X := AX;
  Y := AY;
  Ancho := MaxInt(5, AAncho);
  if AMaximo > 0 then
    Maximo := AMaximo
  else
    Maximo := 100;
  Valor := 0;
  Etiqueta := '';
  MostrarPorcentaje := True;
  ColorFondo := Black;
  ColorTexto := LightGray;
  ColorVacio := DarkGray;
  SetVariante(AVariante);
end;

destructor TProgress.Done;
begin
end;

procedure TProgress.SetEtiqueta(AEtiqueta: string);
begin
  Etiqueta := AEtiqueta;
end;

procedure TProgress.SetMostrarPorcentaje(AMostrar: Boolean);
begin
  MostrarPorcentaje := AMostrar;
end;

procedure TProgress.SetVariante(AVariante: Byte);
begin
  Variante := AVariante;
  case Variante of
    PRG_PRIMARY: ColorLleno := LightBlue;
    PRG_SUCCESS: ColorLleno := LightGreen;
    PRG_INFO:    ColorLleno := LightCyan;
    PRG_WARNING: ColorLleno := Yellow;
    PRG_DANGER:  ColorLleno := LightRed;
  else
    begin
      Variante := PRG_PRIMARY;
      ColorLleno := LightBlue;
    end;
  end;
end;

procedure TProgress.SetValor(AValor: LongInt);
begin
  if AValor < 0 then
    Valor := 0
  else if AValor > Maximo then
    Valor := Maximo
  else
    Valor := AValor;
end;

procedure TProgress.Incrementar(APaso: LongInt);
begin
  SetValor(Valor + APaso);
end;

function TProgress.Porcentaje: Integer;
begin
  if Maximo <= 0 then
    Porcentaje := 0
  else
    Porcentaje := Integer((Valor * 100) div Maximo);
end;

procedure TProgress.Dibujar;
var
  AttrAnt: Byte;
  YBar, Llenos, Vacios, Pct: Integer;
begin
  AttrAnt := TextAttr;

  if Etiqueta <> '' then
  begin
    GotoXY(X, Y);
    TextBackground(ColorFondo);
    TextColor(ColorTexto);
    Write(Etiqueta);
    YBar := Y + 1;
  end
  else
    YBar := Y;

  Pct := Porcentaje;
  Llenos := Integer((Valor * Ancho) div Maximo);
  if Llenos < 0 then Llenos := 0;
  if Llenos > Ancho then Llenos := Ancho;
  Vacios := Ancho - Llenos;

  GotoXY(X, YBar);
  TextBackground(ColorFondo);
  TextColor(ColorTexto);
  Write('[');

  TextColor(ColorLleno);
  Write(RepetirChar(PRG_LLENO, Llenos));

  TextColor(ColorVacio);
  Write(RepetirChar(PRG_VACIO, Vacios));

  TextColor(ColorTexto);
  Write(']');

  if MostrarPorcentaje then
    Write(' ', Pct:3, '%');

  TextAttr := AttrAnt;
end;

end.
