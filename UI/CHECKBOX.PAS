unit CheckBox;

interface

uses Crt;

const
  CB_EST_NORMAL   = 0;
  CB_EST_VALIDO   = 1;
  CB_EST_INVALIDO = 2;

type
  PCheckBox = ^TCheckBox;
  TCheckBox = object
    X, Y: Integer;
    Etiqueta: string[60];
    Marcado: Boolean;
    Requerido: Boolean;
    Estado: Byte;
    Habilitado: Boolean;
    Enfocado: Boolean;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorDesTexto: Byte;

    constructor Init(AX, AY: Integer; AEtiqueta: string);
    destructor Done; virtual;
    procedure SetMarcado(AMarcado: Boolean);
    function GetMarcado: Boolean;
    procedure SetRequerido(ARequerido: Boolean);
    procedure Alternar;
    procedure SetEstado(AEstado: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function Validar: Boolean; virtual;
    procedure Dibujar; virtual;
    function Editar: Boolean; virtual;
  end;

implementation

{ ======================== TCheckBox ======================== }

constructor TCheckBox.Init(AX, AY: Integer; AEtiqueta: string);
begin
  X := AX;
  Y := AY;
  Etiqueta := AEtiqueta;
  Marcado := False;
  Requerido := True;
  Estado := CB_EST_NORMAL;
  Habilitado := True;
  Enfocado := False;

  ColorFondo := Black;
  ColorTexto := LightGray;
  ColorFocoFondo := Cyan;
  ColorFocoTexto := Black;
  ColorDesTexto := DarkGray;
end;

destructor TCheckBox.Done;
begin
end;

procedure TCheckBox.SetMarcado(AMarcado: Boolean);
begin
  Marcado := AMarcado;
end;

function TCheckBox.GetMarcado: Boolean;
begin
  GetMarcado := Marcado;
end;

procedure TCheckBox.SetRequerido(ARequerido: Boolean);
begin
  Requerido := ARequerido;
end;

procedure TCheckBox.Alternar;
begin
  if Habilitado then
    Marcado := not Marcado;
end;

procedure TCheckBox.SetEstado(AEstado: Byte);
begin
  if (AEstado >= CB_EST_NORMAL) and (AEstado <= CB_EST_INVALIDO) then
    Estado := AEstado;
end;

procedure TCheckBox.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TCheckBox.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TCheckBox.Validar: Boolean;
begin
  if (not Requerido) or Marcado then
  begin
    Estado := CB_EST_VALIDO;
    Validar := True;
  end
  else
  begin
    Estado := CB_EST_INVALIDO;
    Validar := False;
  end;
  Dibujar;
end;

procedure TCheckBox.Dibujar;
var
  AttrAnt: Byte;
  Marca: Char;
begin
  AttrAnt := TextAttr;

  if Marcado then
    Marca := 'X'
  else
    Marca := ' ';

  GotoXY(X, Y);
  if not Habilitado then
  begin
    TextBackground(ColorFondo);
    TextColor(ColorDesTexto);
  end
  else if Enfocado then
  begin
    TextBackground(ColorFocoFondo);
    TextColor(ColorFocoTexto);
  end
  else if Estado = CB_EST_VALIDO then
  begin
    TextBackground(Green);
    TextColor(White);
  end
  else if Estado = CB_EST_INVALIDO then
  begin
    TextBackground(Red);
    TextColor(White);
  end
  else
  begin
    TextBackground(ColorFondo);
    TextColor(ColorTexto);
  end;

  Write('[', Marca, '] ', Etiqueta);
  TextAttr := AttrAnt;
end;

function TCheckBox.Editar: Boolean;
var
  MarcaAnt: Boolean;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  if not Habilitado then
  begin
    Editar := False;
    Exit;
  end;

  MarcaAnt := Marcado;
  Enfocado := True;
  Terminado := False;
  Confirmado := False;

  repeat
    Dibujar;
    GotoXY(X + 1, Y);

    Tecla := ReadKey;
    if Tecla = #0 then
      Tecla := ReadKey
    else
    begin
      case Tecla of
        #32: { Espacio: marcar/desmarcar }
          Marcado := not Marcado;
        #13, #9: { Enter o Tab: confirmar }
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc: cancelar }
          begin
            Marcado := MarcaAnt;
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
