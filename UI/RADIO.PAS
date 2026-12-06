unit Radio;

interface

uses Crt;

const
  MAX_OPCIONES_RAD = 15;

  RAD_EST_NORMAL   = 0;
  RAD_EST_VALIDO   = 1;
  RAD_EST_INVALIDO = 2;

type
  PRadio = ^TRadio;
  TRadio = object
    X, Y: Integer;
    Etiqueta: string[40];
    Opciones: array[1..MAX_OPCIONES_RAD] of string[40];
    CantOpciones: Integer;
    Indice: Integer;
    Estado: Byte;
    Habilitado: Boolean;
    Enfocado: Boolean;
    CursorIdx: Integer;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorDesTexto: Byte;
    ColorEtiqueta: Byte;

    constructor Init(AX, AY: Integer; AEtiqueta: string);
    destructor Done; virtual;
    procedure AgregarOpcion(AOpcion: string);
    procedure LimpiarOpciones;
    procedure SetIndice(AIndice: Integer);
    function GetIndice: Integer;
    function GetValor: string;
    procedure SetEstado(AEstado: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function FilaInicio: Integer;
    function Validar: Boolean; virtual;
    procedure Dibujar; virtual;
    function Editar: Boolean; virtual;
  end;

implementation

{ ======================== TRadio ======================== }

constructor TRadio.Init(AX, AY: Integer; AEtiqueta: string);
begin
  X := AX;
  Y := AY;
  Etiqueta := AEtiqueta;
  CantOpciones := 0;
  Indice := 0;
  CursorIdx := 1;
  Estado := RAD_EST_NORMAL;
  Habilitado := True;
  Enfocado := False;

  ColorFondo := Black;
  ColorTexto := LightGray;
  ColorFocoFondo := Cyan;
  ColorFocoTexto := Black;
  ColorDesTexto := DarkGray;
  ColorEtiqueta := LightGray;
end;

destructor TRadio.Done;
begin
end;

procedure TRadio.AgregarOpcion(AOpcion: string);
begin
  if CantOpciones < MAX_OPCIONES_RAD then
  begin
    Inc(CantOpciones);
    Opciones[CantOpciones] := AOpcion;
  end;
end;

procedure TRadio.LimpiarOpciones;
begin
  CantOpciones := 0;
  Indice := 0;
  CursorIdx := 1;
end;

procedure TRadio.SetIndice(AIndice: Integer);
begin
  if (AIndice >= 0) and (AIndice <= CantOpciones) then
    Indice := AIndice;
end;

function TRadio.GetIndice: Integer;
begin
  GetIndice := Indice;
end;

function TRadio.GetValor: string;
begin
  if (Indice >= 1) and (Indice <= CantOpciones) then
    GetValor := Opciones[Indice]
  else
    GetValor := '';
end;

procedure TRadio.SetEstado(AEstado: Byte);
begin
  if (AEstado >= RAD_EST_NORMAL) and (AEstado <= RAD_EST_INVALIDO) then
    Estado := AEstado;
end;

procedure TRadio.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TRadio.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TRadio.FilaInicio: Integer;
begin
  if Etiqueta <> '' then
    FilaInicio := Y + 1
  else
    FilaInicio := Y;
end;

function TRadio.Validar: Boolean;
var
  Ok: Boolean;
begin
  Ok := (Indice >= 1) and (Indice <= CantOpciones);
  if Ok then
    Estado := RAD_EST_VALIDO
  else
    Estado := RAD_EST_INVALIDO;
  Dibujar;
  Validar := Ok;
end;

procedure TRadio.Dibujar;
var
  AttrAnt: Byte;
  YOp, I: Integer;
  Marca: Char;
begin
  AttrAnt := TextAttr;

  if Etiqueta <> '' then
  begin
    GotoXY(X, Y);
    if not Habilitado then
      TextColor(ColorDesTexto)
    else if Estado = RAD_EST_VALIDO then
      TextColor(LightGreen)
    else if Estado = RAD_EST_INVALIDO then
      TextColor(LightRed)
    else
      TextColor(ColorEtiqueta);
    Write(Etiqueta);
  end;

  YOp := FilaInicio;
  for I := 1 to CantOpciones do
  begin
    if I = Indice then
      Marca := '*'
    else
      Marca := ' ';

    GotoXY(X, YOp + I - 1);
    if not Habilitado then
    begin
      TextBackground(ColorFondo);
      TextColor(ColorDesTexto);
    end
    else if Enfocado and (I = CursorIdx) then
    begin
      TextBackground(ColorFocoFondo);
      TextColor(ColorFocoTexto);
    end
    else if (Estado = RAD_EST_VALIDO) and (I = Indice) then
    begin
      TextBackground(Green);
      TextColor(White);
    end
    else if Estado = RAD_EST_INVALIDO then
    begin
      TextBackground(Red);
      TextColor(White);
    end
    else
    begin
      TextBackground(ColorFondo);
      TextColor(ColorTexto);
    end;

    Write('(', Marca, ') ', Opciones[I]);
  end;

  TextAttr := AttrAnt;
end;

function TRadio.Editar: Boolean;
var
  IndiceAnt, YOp: Integer;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  if (not Habilitado) or (CantOpciones = 0) then
  begin
    Editar := False;
    Exit;
  end;

  IndiceAnt := Indice;
  if Indice >= 1 then
    CursorIdx := Indice
  else
    CursorIdx := 1;

  Enfocado := True;
  YOp := FilaInicio;
  Terminado := False;
  Confirmado := False;

  repeat
    Dibujar;
    GotoXY(X + 1, YOp + CursorIdx - 1);

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #72, #75: { Arriba / Izquierda }
          if CursorIdx > 1 then Dec(CursorIdx);
        #80, #77: { Abajo / Derecha }
          if CursorIdx < CantOpciones then Inc(CursorIdx);
      end;
    end
    else
    begin
      case Tecla of
        #32: { Espacio: seleccionar opcion actual }
          Indice := CursorIdx;
        #13, #9: { Enter o Tab: confirmar }
          begin
            if Indice = 0 then
              Indice := CursorIdx;
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc: cancelar }
          begin
            Indice := IndiceAnt;
            Terminado := True;
            Confirmado := False;
          end;
      end;
    end;
  until Terminado;

  Enfocado := False;
  Dibujar;
  Editar := Confirmado;
end;

end.
