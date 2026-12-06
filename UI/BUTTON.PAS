unit Button;

interface

uses Crt;

const
  { Variantes estilo Bootstrap }
  BTN_PRIMARY   = 1;
  BTN_SECONDARY = 2;
  BTN_SUCCESS   = 3;
  BTN_DANGER    = 4;
  BTN_WARNING   = 5;
  BTN_INFO      = 6;
  BTN_DARK      = 7;
  BTN_LIGHT     = 8;

  { Posicion del icono }
  ICONO_IZQ     = 0;
  ICONO_DER     = 1;

  { Algunos iconos ASCII / CP437 utiles }
  ICO_NINGUNO    = #0;
  ICO_FLECHA_DER = #16;  { ► }
  ICO_FLECHA_IZQ = #17;  { ◄ }
  ICO_CUADRO     = #254; { ■ }
  ICO_MAS        = '+';
  ICO_MENOS      = '-';
  ICO_CRUZ       = 'X';
  ICO_ALERTA     = '!';
  ICO_INFO       = 'i';

type
  PButton = ^TButton;
  TButton = object
    X, Y: Integer;
    Texto: string[40];
    Variante: Byte;
    Icono: Char;
    PosIcono: Byte;
    Habilitado: Boolean;
    Enfocado: Boolean;
    AnchoMin: Integer;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorDesFondo: Byte;
    ColorDesTexto: Byte;

    constructor Init(AX, AY: Integer; ATexto: string; AVariante: Byte);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetTexto(ATexto: string);
    procedure SetVariante(AVariante: Byte);
    procedure SetIcono(AIcono: Char; APosicion: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetEnfocado(AEnfocado: Boolean);
    procedure SetAnchoMin(AAncho: Integer);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function TextoFormateado: string;
    function AnchoTotal: Integer;
    procedure Dibujar; virtual;
    function Ejecutar: Boolean; virtual;
  end;

implementation

function RepetirEspacios(N: Integer): string;
var
  S: string;
  I: Integer;
begin
  if N <= 0 then
  begin
    RepetirEspacios := '';
    Exit;
  end;
  if N > 255 then N := 255;
  S[0] := Chr(N);
  for I := 1 to N do
    S[I] := ' ';
  RepetirEspacios := S;
end;

{ ======================== TButton ======================== }

constructor TButton.Init(AX, AY: Integer; ATexto: string; AVariante: Byte);
begin
  X := AX;
  Y := AY;
  Texto := ATexto;
  Icono := ICO_NINGUNO;
  PosIcono := ICONO_IZQ;
  Habilitado := True;
  Enfocado := False;
  AnchoMin := 0;
  ColorDesFondo := LightGray;
  ColorDesTexto := DarkGray;
  SetVariante(AVariante);
end;

destructor TButton.Done;
begin
end;

procedure TButton.SetPosicion(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
end;

procedure TButton.SetTexto(ATexto: string);
begin
  Texto := ATexto;
end;

procedure TButton.SetVariante(AVariante: Byte);
begin
  Variante := AVariante;
  case Variante of
    BTN_PRIMARY:
      begin
        ColorFondo := Blue;
        ColorTexto := White;
        ColorFocoFondo := Blue;
        ColorFocoTexto := Yellow;
      end;
    BTN_SECONDARY:
      begin
        ColorFondo := LightGray;
        ColorTexto := Black;
        ColorFocoFondo := LightGray;
        ColorFocoTexto := White;
      end;
    BTN_SUCCESS:
      begin
        ColorFondo := Green;
        ColorTexto := White;
        ColorFocoFondo := Green;
        ColorFocoTexto := Yellow;
      end;
    BTN_DANGER:
      begin
        ColorFondo := Red;
        ColorTexto := White;
        ColorFocoFondo := Red;
        ColorFocoTexto := Yellow;
      end;
    BTN_WARNING:
      begin
        ColorFondo := Brown;
        ColorTexto := Yellow;
        ColorFocoFondo := Brown;
        ColorFocoTexto := White;
      end;
    BTN_INFO:
      begin
        ColorFondo := Cyan;
        ColorTexto := Black;
        ColorFocoFondo := Cyan;
        ColorFocoTexto := White;
      end;
    BTN_DARK:
      begin
        ColorFondo := Black;
        ColorTexto := LightGray;
        ColorFocoFondo := Black;
        ColorFocoTexto := White;
      end;
    BTN_LIGHT:
      begin
        ColorFondo := LightGray;
        ColorTexto := DarkGray;
        ColorFocoFondo := LightGray;
        ColorFocoTexto := Black;
      end;
  else
    begin
      Variante := BTN_PRIMARY;
      ColorFondo := Blue;
      ColorTexto := White;
      ColorFocoFondo := Blue;
      ColorFocoTexto := Yellow;
    end;
  end;
end;

procedure TButton.SetIcono(AIcono: Char; APosicion: Byte);
begin
  Icono := AIcono;
  if (APosicion = ICONO_IZQ) or (APosicion = ICONO_DER) then
    PosIcono := APosicion;
end;

procedure TButton.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TButton.SetEnfocado(AEnfocado: Boolean);
begin
  if Habilitado then
    Enfocado := AEnfocado
  else
    Enfocado := False;
end;

procedure TButton.SetAnchoMin(AAncho: Integer);
begin
  AnchoMin := AAncho;
end;

procedure TButton.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TButton.TextoFormateado: string;
var
  Contenido, Etiqueta: string;
  Faltan, Izq, Der: Integer;
begin
  Contenido := Texto;
  if Icono <> ICO_NINGUNO then
  begin
    if Contenido = '' then
      Contenido := Icono
    else if PosIcono = ICONO_IZQ then
      Contenido := Icono + ' ' + Contenido
    else
      Contenido := Contenido + ' ' + Icono;
  end;

  if Enfocado and Habilitado then
    Etiqueta := ICO_FLECHA_DER + ' ' + Contenido + ' ' + ICO_FLECHA_IZQ
  else
    Etiqueta := '  ' + Contenido + '  ';

  if AnchoMin > Length(Etiqueta) then
  begin
    Faltan := AnchoMin - Length(Etiqueta);
    Izq := Faltan div 2;
    Der := Faltan - Izq;
    Etiqueta := RepetirEspacios(Izq) + Etiqueta + RepetirEspacios(Der);
  end;

  TextoFormateado := Etiqueta;
end;

function TButton.AnchoTotal: Integer;
begin
  AnchoTotal := Length(TextoFormateado);
end;

procedure TButton.Dibujar;
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;

  GotoXY(X, Y);
  if not Habilitado then
  begin
    TextBackground(ColorDesFondo);
    TextColor(ColorDesTexto);
  end
  else if Enfocado then
  begin
    TextBackground(ColorFocoFondo);
    TextColor(ColorFocoTexto);
  end
  else
  begin
    TextBackground(ColorFondo);
    TextColor(ColorTexto);
  end;

  Write(TextoFormateado);
  TextAttr := AttrAnt;
end;

function TButton.Ejecutar: Boolean;
var
  Tecla: Char;
  FocoAnt: Boolean;
begin
  if not Habilitado then
  begin
    Ejecutar := False;
    Exit;
  end;

  FocoAnt := Enfocado;
  Enfocado := True;
  Dibujar;

  repeat
    Tecla := ReadKey;
    if Tecla = #0 then
      Tecla := ReadKey;
  until (Tecla = #13) or (Tecla = #32) or (Tecla = #27);

  Enfocado := FocoAnt;
  Dibujar;

  Ejecutar := (Tecla <> #27);
end;

end.
