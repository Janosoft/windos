unit Form;

interface

uses Crt, Field, Select, TextArea, CheckBox, Radio, Button;

const
  MAX_CONTROLES_FRM = 20;

  FRM_FIELD    = 1;
  FRM_SELECT   = 2;
  FRM_TEXTAREA = 3;
  FRM_CHECKBOX = 4;
  FRM_RADIO    = 5;
  FRM_BUTTON   = 6;

type
  TControlRef = record
    Tipo: Byte;
    Ptr: Pointer;
  end;

  TForm = object
    Controles: array[1..MAX_CONTROLES_FRM] of TControlRef;
    CantControles: Integer;
    IndiceActual: Integer;

    constructor Init;
    destructor Done; virtual;
    procedure Limpiar;
    function AgregarField(var C: TField): Integer;
    function AgregarSelect(var C: TSelect): Integer;
    function AgregarTextArea(var C: TTextArea): Integer;
    function AgregarCheckBox(var C: TCheckBox): Integer;
    function AgregarRadio(var C: TRadio): Integer;
    function AgregarButton(var C: TButton): Integer;
    procedure SetIndiceActual(Idx: Integer);
    procedure DibujarTodos; virtual;
    function ValidarTodos: Boolean; virtual;
    function Ejecutar: Integer; virtual;
  end;

implementation

function AgregarControl(var F: TForm; ATipo: Byte; APtr: Pointer): Integer;
begin
  if F.CantControles < MAX_CONTROLES_FRM then
  begin
    Inc(F.CantControles);
    F.Controles[F.CantControles].Tipo := ATipo;
    F.Controles[F.CantControles].Ptr := APtr;
    AgregarControl := F.CantControles;
  end
  else
    AgregarControl := 0;
end;

function EstaHabilitado(const Ref: TControlRef): Boolean;
begin
  case Ref.Tipo of
    FRM_FIELD:    EstaHabilitado := PField(Ref.Ptr)^.Habilitado;
    FRM_SELECT:   EstaHabilitado := PSelect(Ref.Ptr)^.Habilitado;
    FRM_TEXTAREA: EstaHabilitado := PTextArea(Ref.Ptr)^.Habilitado;
    FRM_CHECKBOX: EstaHabilitado := PCheckBox(Ref.Ptr)^.Habilitado;
    FRM_RADIO:    EstaHabilitado := PRadio(Ref.Ptr)^.Habilitado;
    FRM_BUTTON:   EstaHabilitado := PButton(Ref.Ptr)^.Habilitado;
  else
    EstaHabilitado := False;
  end;
end;

procedure DibujarControl(const Ref: TControlRef);
begin
  case Ref.Tipo of
    FRM_FIELD:    PField(Ref.Ptr)^.Dibujar;
    FRM_SELECT:   PSelect(Ref.Ptr)^.Dibujar;
    FRM_TEXTAREA: PTextArea(Ref.Ptr)^.Dibujar;
    FRM_CHECKBOX: PCheckBox(Ref.Ptr)^.Dibujar;
    FRM_RADIO:    PRadio(Ref.Ptr)^.Dibujar;
    FRM_BUTTON:   PButton(Ref.Ptr)^.Dibujar;
  end;
end;

function ValidarControl(const Ref: TControlRef): Boolean;
begin
  case Ref.Tipo of
    FRM_FIELD:    ValidarControl := PField(Ref.Ptr)^.Validar;
    FRM_SELECT:   ValidarControl := PSelect(Ref.Ptr)^.Validar;
    FRM_TEXTAREA: ValidarControl := PTextArea(Ref.Ptr)^.Validar;
    FRM_CHECKBOX: ValidarControl := PCheckBox(Ref.Ptr)^.Validar;
    FRM_RADIO:    ValidarControl := PRadio(Ref.Ptr)^.Validar;
  else
    ValidarControl := True;
  end;
end;

{ ======================== TForm ======================== }

constructor TForm.Init;
begin
  CantControles := 0;
  IndiceActual := 1;
end;

destructor TForm.Done;
begin
end;

procedure TForm.Limpiar;
begin
  CantControles := 0;
  IndiceActual := 1;
end;

function TForm.AgregarField(var C: TField): Integer;
begin
  AgregarField := AgregarControl(Self, FRM_FIELD, @C);
end;

function TForm.AgregarSelect(var C: TSelect): Integer;
begin
  AgregarSelect := AgregarControl(Self, FRM_SELECT, @C);
end;

function TForm.AgregarTextArea(var C: TTextArea): Integer;
begin
  AgregarTextArea := AgregarControl(Self, FRM_TEXTAREA, @C);
end;

function TForm.AgregarCheckBox(var C: TCheckBox): Integer;
begin
  AgregarCheckBox := AgregarControl(Self, FRM_CHECKBOX, @C);
end;

function TForm.AgregarRadio(var C: TRadio): Integer;
begin
  AgregarRadio := AgregarControl(Self, FRM_RADIO, @C);
end;

function TForm.AgregarButton(var C: TButton): Integer;
begin
  AgregarButton := AgregarControl(Self, FRM_BUTTON, @C);
end;

procedure TForm.SetIndiceActual(Idx: Integer);
begin
  if (Idx >= 1) and (Idx <= CantControles) then
    IndiceActual := Idx;
end;

procedure TForm.DibujarTodos;
var
  I: Integer;
begin
  for I := 1 to CantControles do
    DibujarControl(Controles[I]);
end;

function TForm.ValidarTodos: Boolean;
var
  I: Integer;
  TodoOk: Boolean;
begin
  TodoOk := True;
  for I := 1 to CantControles do
  begin
    if EstaHabilitado(Controles[I]) then
      if not ValidarControl(Controles[I]) then
        TodoOk := False;
  end;
  ValidarTodos := TodoOk;
end;

function TForm.Ejecutar: Integer;
var
  I, Sig, Ant: Integer;
  HayHabilitado, Ok: Boolean;
begin
  HayHabilitado := False;
  for I := 1 to CantControles do
    if EstaHabilitado(Controles[I]) then
      HayHabilitado := True;

  if (CantControles = 0) or (not HayHabilitado) then
  begin
    Ejecutar := 0;
    Exit;
  end;

  if (IndiceActual < 1) or (IndiceActual > CantControles) or
     (not EstaHabilitado(Controles[IndiceActual])) then
  begin
    for I := 1 to CantControles do
      if EstaHabilitado(Controles[I]) then
      begin
        IndiceActual := I;
        Break;
      end;
  end;

  DibujarTodos;

  while True do
  begin
    case Controles[IndiceActual].Tipo of
      FRM_FIELD:    Ok := PField(Controles[IndiceActual].Ptr)^.Editar;
      FRM_SELECT:   Ok := PSelect(Controles[IndiceActual].Ptr)^.Editar;
      FRM_TEXTAREA: Ok := PTextArea(Controles[IndiceActual].Ptr)^.Editar;
      FRM_CHECKBOX: Ok := PCheckBox(Controles[IndiceActual].Ptr)^.Editar;
      FRM_RADIO:    Ok := PRadio(Controles[IndiceActual].Ptr)^.Editar;
      FRM_BUTTON:
        begin
          Ok := PButton(Controles[IndiceActual].Ptr)^.Ejecutar;
          if Ok then
          begin
            Ejecutar := IndiceActual;
            Exit;
          end;
        end;
    else
      Ok := False;
    end;

    if Ok then
    begin
      { Avanzar al siguiente control habilitado }
      Sig := IndiceActual + 1;
      if Sig > CantControles then Sig := 1;
      while (Sig <> IndiceActual) and (not EstaHabilitado(Controles[Sig])) do
      begin
        Inc(Sig);
        if Sig > CantControles then Sig := 1;
      end;
      IndiceActual := Sig;
    end
    else
    begin
      { Esc: volver al control anterior habilitado; si es el primero, salir }
      Ant := IndiceActual - 1;
      while (Ant >= 1) and (not EstaHabilitado(Controles[Ant])) do
        Dec(Ant);
      if Ant >= 1 then
        IndiceActual := Ant
      else
      begin
        Ejecutar := 0;
        Exit;
      end;
    end;
  end;
end;

end.
