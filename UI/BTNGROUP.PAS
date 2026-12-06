unit BtnGroup;

interface

uses Crt;

const
  MAX_BTNS_GRP = 12;

  { Variantes estilo Bootstrap }
  BG_PRIMARY   = 1;
  BG_SECONDARY = 2;
  BG_SUCCESS   = 3;
  BG_DANGER    = 4;
  BG_INFO      = 5;
  BG_DARK      = 6;

type
  TBtnGroupItem = record
    Texto: string[20];
    Habilitado: Boolean;
    Activo: Boolean;
  end;

  TButtonGroup = object
    X, Y: Integer;
    Items: array[1..MAX_BTNS_GRP] of TBtnGroupItem;
    CantBotones: Integer;
    FocoIdx: Integer;
    Enfocado: Boolean;
    Variante: Byte;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorActivoFondo: Byte;
    ColorActivoTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorDesFondo: Byte;
    ColorDesTexto: Byte;

    constructor Init(AX, AY: Integer; AVariante: Byte);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetVariante(AVariante: Byte);
    function AgregarBoton(ATexto: string): Integer;
    procedure LimpiarBotones;
    procedure SetHabilitado(Idx: Integer; AHabilitado: Boolean);
    procedure SetActivo(Idx: Integer; AActivo: Boolean);
    procedure SetSoloActivo(Idx: Integer);
    procedure SetFoco(Idx: Integer);
    function GetTexto(Idx: Integer): string;
    procedure Dibujar; virtual;
    function Ejecutar: Integer; virtual;
  end;

implementation

{ ======================== TButtonGroup ======================== }

constructor TButtonGroup.Init(AX, AY: Integer; AVariante: Byte);
begin
  X := AX;
  Y := AY;
  CantBotones := 0;
  FocoIdx := 1;
  Enfocado := False;
  ColorDesFondo := LightGray;
  ColorDesTexto := DarkGray;
  SetVariante(AVariante);
end;

destructor TButtonGroup.Done;
begin
end;

procedure TButtonGroup.SetPosicion(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
end;

procedure TButtonGroup.SetVariante(AVariante: Byte);
begin
  Variante := AVariante;
  case Variante of
    BG_PRIMARY:
      begin
        ColorFondo := Blue;
        ColorTexto := LightGray;
        ColorActivoFondo := Cyan;
        ColorActivoTexto := White;
        ColorFocoFondo := Blue;
        ColorFocoTexto := Yellow;
      end;
    BG_SECONDARY:
      begin
        ColorFondo := LightGray;
        ColorTexto := Black;
        ColorActivoFondo := Cyan;
        ColorActivoTexto := White;
        ColorFocoFondo := LightGray;
        ColorFocoTexto := White;
      end;
    BG_SUCCESS:
      begin
        ColorFondo := Green;
        ColorTexto := LightGray;
        ColorActivoFondo := Cyan;
        ColorActivoTexto := White;
        ColorFocoFondo := Green;
        ColorFocoTexto := Yellow;
      end;
    BG_DANGER:
      begin
        ColorFondo := Red;
        ColorTexto := LightGray;
        ColorActivoFondo := Brown;
        ColorActivoTexto := Yellow;
        ColorFocoFondo := Red;
        ColorFocoTexto := Yellow;
      end;
    BG_INFO:
      begin
        ColorFondo := Cyan;
        ColorTexto := Black;
        ColorActivoFondo := Blue;
        ColorActivoTexto := White;
        ColorFocoFondo := Cyan;
        ColorFocoTexto := White;
      end;
    BG_DARK:
      begin
        ColorFondo := Black;
        ColorTexto := LightGray;
        ColorActivoFondo := Blue;
        ColorActivoTexto := White;
        ColorFocoFondo := Black;
        ColorFocoTexto := Yellow;
      end;
  else
    begin
      Variante := BG_PRIMARY;
      ColorFondo := Blue;
      ColorTexto := LightGray;
      ColorActivoFondo := Cyan;
      ColorActivoTexto := White;
      ColorFocoFondo := Blue;
      ColorFocoTexto := Yellow;
    end;
  end;
end;

function TButtonGroup.AgregarBoton(ATexto: string): Integer;
begin
  if CantBotones < MAX_BTNS_GRP then
  begin
    Inc(CantBotones);
    Items[CantBotones].Texto := ATexto;
    Items[CantBotones].Habilitado := True;
    Items[CantBotones].Activo := False;
    AgregarBoton := CantBotones;
  end
  else
    AgregarBoton := 0;
end;

procedure TButtonGroup.LimpiarBotones;
begin
  CantBotones := 0;
  FocoIdx := 1;
end;

procedure TButtonGroup.SetHabilitado(Idx: Integer; AHabilitado: Boolean);
begin
  if (Idx >= 1) and (Idx <= CantBotones) then
    Items[Idx].Habilitado := AHabilitado;
end;

procedure TButtonGroup.SetActivo(Idx: Integer; AActivo: Boolean);
begin
  if (Idx >= 1) and (Idx <= CantBotones) then
    Items[Idx].Activo := AActivo;
end;

procedure TButtonGroup.SetSoloActivo(Idx: Integer);
var
  I: Integer;
begin
  for I := 1 to CantBotones do
    Items[I].Activo := (I = Idx);
end;

procedure TButtonGroup.SetFoco(Idx: Integer);
begin
  if (Idx >= 1) and (Idx <= CantBotones) then
    FocoIdx := Idx;
end;

function TButtonGroup.GetTexto(Idx: Integer): string;
begin
  if (Idx >= 1) and (Idx <= CantBotones) then
    GetTexto := Items[Idx].Texto
  else
    GetTexto := '';
end;

procedure TButtonGroup.Dibujar;
var
  AttrAnt: Byte;
  I, CurX: Integer;
  Etiq: string;
begin
  AttrAnt := TextAttr;
  CurX := X;

  for I := 1 to CantBotones do
  begin
    Etiq := ' ' + Items[I].Texto + ' ';
    GotoXY(CurX, Y);

    if not Items[I].Habilitado then
    begin
      TextBackground(ColorDesFondo);
      TextColor(ColorDesTexto);
    end
    else if Enfocado and (I = FocoIdx) then
    begin
      TextBackground(ColorFocoFondo);
      TextColor(ColorFocoTexto);
      Etiq := '[' + Items[I].Texto + ']';
    end
    else if Items[I].Activo then
    begin
      TextBackground(ColorActivoFondo);
      TextColor(ColorActivoTexto);
    end
    else
    begin
      TextBackground(ColorFondo);
      TextColor(ColorTexto);
    end;

    Write(Etiq);
    CurX := CurX + Length(Etiq);

    if I < CantBotones then
    begin
      TextAttr := AttrAnt;
      Write(#179); { │ separador entre botones }
      Inc(CurX);
    end;
  end;

  TextAttr := AttrAnt;
end;

function TButtonGroup.Ejecutar: Integer;
var
  I, Sig: Integer;
  HayHabilitado: Boolean;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  HayHabilitado := False;
  for I := 1 to CantBotones do
    if Items[I].Habilitado then
      HayHabilitado := True;

  if (CantBotones = 0) or (not HayHabilitado) then
  begin
    Ejecutar := 0;
    Exit;
  end;

  if (FocoIdx < 1) or (FocoIdx > CantBotones) or
     (not Items[FocoIdx].Habilitado) then
  begin
    for I := 1 to CantBotones do
      if Items[I].Habilitado then
      begin
        FocoIdx := I;
        Break;
      end;
  end;

  Enfocado := True;
  Terminado := False;
  Confirmado := False;

  repeat
    Dibujar;

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #75: { Izquierda }
          begin
            Sig := FocoIdx - 1;
            while (Sig >= 1) and (not Items[Sig].Habilitado) do
              Dec(Sig);
            if Sig >= 1 then
              FocoIdx := Sig;
          end;
        #77: { Derecha }
          begin
            Sig := FocoIdx + 1;
            while (Sig <= CantBotones) and (not Items[Sig].Habilitado) do
              Inc(Sig);
            if Sig <= CantBotones then
              FocoIdx := Sig;
          end;
        #71: { Home }
          begin
            Sig := 1;
            while (Sig <= CantBotones) and (not Items[Sig].Habilitado) do
              Inc(Sig);
            if Sig <= CantBotones then
              FocoIdx := Sig;
          end;
        #79: { End }
          begin
            Sig := CantBotones;
            while (Sig >= 1) and (not Items[Sig].Habilitado) do
              Dec(Sig);
            if Sig >= 1 then
              FocoIdx := Sig;
          end;
      end;
    end
    else
    begin
      case Tecla of
        #13, #32: { Enter o Espacio }
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc }
          begin
            Terminado := True;
            Confirmado := False;
          end;
      end;
    end;
  until Terminado;

  Enfocado := False;
  Dibujar;

  if Confirmado then
    Ejecutar := FocoIdx
  else
    Ejecutar := 0;
end;

end.
