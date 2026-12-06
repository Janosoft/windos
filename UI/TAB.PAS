unit Tab;

interface

uses Crt;

const
  MAX_TABS = 10;

  { Bordes simples (iguales en CP437 y CP850) }
  TAB_VERT  = #179; { │ }
  TAB_ESQSD = #191; { ┐ }
  TAB_ESQII = #192; { └ }
  TAB_ARRT  = #193; { ┴ }
  TAB_HORIZ = #196; { ─ }
  TAB_ESQID = #217; { ┘ }
  TAB_ESQSI = #218; { ┌ }

type
  TTabItem = record
    Titulo: string[24];
    Habilitado: Boolean;
  end;

  TTab = object
    X, Y: Integer;
    Ancho: Integer;
    Items: array[1..MAX_TABS] of TTabItem;
    CantTabs: Integer;
    Activo: Integer;
    Enfocado: Boolean;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorActivoFondo: Byte;
    ColorActivoTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorBorde: Byte;
    ColorDesTexto: Byte;

    constructor Init(AX, AY: Integer);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetAncho(AAncho: Integer);
    function AgregarTab(ATitulo: string): Integer;
    procedure LimpiarTabs;
    procedure SetActivo(Idx: Integer);
    function GetActivo: Integer;
    function GetTitulo(Idx: Integer): string;
    procedure SetHabilitado(Idx: Integer; AHabilitado: Boolean);
    procedure SetColores(AFondo, ATexto, AActFondo, AActTexto, ABorde: Byte);
    function YContenido: Integer;
    procedure Dibujar; virtual;
    function Ejecutar: Integer; virtual;
  end;

implementation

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

{ ======================== TTab ======================== }

constructor TTab.Init(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
  Ancho := 0; { 0 = hasta el borde derecho de la pantalla }
  CantTabs := 0;
  Activo := 1;
  Enfocado := False;

  ColorFondo := Black;
  ColorTexto := LightGray;
  ColorActivoFondo := Blue;
  ColorActivoTexto := White;
  ColorFocoFondo := Cyan;
  ColorFocoTexto := Black;
  ColorBorde := LightGray;
  ColorDesTexto := DarkGray;
end;

destructor TTab.Done;
begin
end;

procedure TTab.SetPosicion(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
end;

procedure TTab.SetAncho(AAncho: Integer);
begin
  Ancho := AAncho;
end;

function TTab.AgregarTab(ATitulo: string): Integer;
begin
  if CantTabs < MAX_TABS then
  begin
    Inc(CantTabs);
    Items[CantTabs].Titulo := ATitulo;
    Items[CantTabs].Habilitado := True;
    AgregarTab := CantTabs;
  end
  else
    AgregarTab := 0;
end;

procedure TTab.LimpiarTabs;
begin
  CantTabs := 0;
  Activo := 1;
end;

procedure TTab.SetActivo(Idx: Integer);
begin
  if (Idx >= 1) and (Idx <= CantTabs) and Items[Idx].Habilitado then
    Activo := Idx;
end;

function TTab.GetActivo: Integer;
begin
  GetActivo := Activo;
end;

function TTab.GetTitulo(Idx: Integer): string;
begin
  if (Idx >= 1) and (Idx <= CantTabs) then
    GetTitulo := Items[Idx].Titulo
  else
    GetTitulo := '';
end;

procedure TTab.SetHabilitado(Idx: Integer; AHabilitado: Boolean);
begin
  if (Idx >= 1) and (Idx <= CantTabs) then
    Items[Idx].Habilitado := AHabilitado;
end;

procedure TTab.SetColores(AFondo, ATexto, AActFondo, AActTexto, ABorde: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorActivoFondo := AActFondo;
  ColorActivoTexto := AActTexto;
  ColorBorde := ABorde;
end;

function TTab.YContenido: Integer;
begin
  YContenido := Y + 3;
end;

procedure TTab.Dibujar;
var
  AttrAnt: Byte;
  AnchoTot, AnchoPant, CurX, I, LenTit, Resto: Integer;
  Etiq: string;
begin
  AttrAnt := TextAttr;
  AnchoPant := Lo(WindMax) + 1;
  if Ancho > 0 then
    AnchoTot := Ancho
  else
    AnchoTot := AnchoPant - X + 1;

  CurX := X;
  for I := 1 to CantTabs do
  begin
    Etiq := ' ' + Items[I].Titulo + ' ';
    LenTit := Length(Etiq);

    { Fila 1: Borde superior del tab (fondo siempre ColorFondo) }
    GotoXY(CurX, Y);
    TextBackground(ColorFondo);
    if not Items[I].Habilitado then
      TextColor(ColorDesTexto)
    else if (I = Activo) and Enfocado then
      TextColor(LightCyan)
    else if I = Activo then
      TextColor(ColorActivoTexto)
    else
      TextColor(DarkGray);
    Write(TAB_ESQSI, RepetirChar(TAB_HORIZ, LenTit), TAB_ESQSD);

    { Fila 2: Titulo del tab }
    GotoXY(CurX, Y + 1);
    TextBackground(ColorFondo);
    if not Items[I].Habilitado then
      TextColor(ColorDesTexto)
    else if (I = Activo) and Enfocado then
      TextColor(LightCyan)
    else if I = Activo then
      TextColor(ColorActivoTexto)
    else
      TextColor(DarkGray);
    Write(TAB_VERT);

    if not Items[I].Habilitado then
    begin
      TextBackground(ColorFondo);
      TextColor(ColorDesTexto);
    end
    else if Enfocado and (I = Activo) then
    begin
      TextBackground(ColorFocoFondo);
      TextColor(ColorFocoTexto);
    end
    else if I = Activo then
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

    TextBackground(ColorFondo);
    if not Items[I].Habilitado then
      TextColor(ColorDesTexto)
    else if (I = Activo) and Enfocado then
      TextColor(LightCyan)
    else if I = Activo then
      TextColor(ColorActivoTexto)
    else
      TextColor(DarkGray);
    Write(TAB_VERT);

    { Fila 3: Base del tab (abierta en ColorFondo si activo, cerrada si inactivo) }
    GotoXY(CurX, Y + 2);
    TextBackground(ColorFondo);
    if I = Activo then
    begin
      if Enfocado then
        TextColor(LightCyan)
      else
        TextColor(ColorActivoTexto);
      Write(TAB_ESQID, RepetirChar(' ', LenTit), TAB_ESQII);
    end
    else
    begin
      TextColor(ColorBorde);
      Write(TAB_ARRT, RepetirChar(TAB_HORIZ, LenTit), TAB_ARRT);
    end;

    CurX := CurX + LenTit + 2;
  end;

  { Completar linea horizontal inferior hasta AnchoTot }
  Resto := (X + AnchoTot) - CurX;
  if Resto > 0 then
  begin
    GotoXY(CurX, Y + 2);
    TextBackground(ColorFondo);
    TextColor(ColorBorde);
    Write(RepetirChar(TAB_HORIZ, Resto));
  end;

  TextAttr := AttrAnt;
end;

function TTab.Ejecutar: Integer;
var
  I, Sig: Integer;
  HayHabilitado: Boolean;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  HayHabilitado := False;
  for I := 1 to CantTabs do
    if Items[I].Habilitado then
      HayHabilitado := True;

  if (CantTabs = 0) or (not HayHabilitado) then
  begin
    Ejecutar := 0;
    Exit;
  end;

  if (Activo < 1) or (Activo > CantTabs) or (not Items[Activo].Habilitado) then
  begin
    for I := 1 to CantTabs do
      if Items[I].Habilitado then
      begin
        Activo := I;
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
            Sig := Activo - 1;
            while (Sig >= 1) and (not Items[Sig].Habilitado) do
              Dec(Sig);
            if Sig >= 1 then
              Activo := Sig;
          end;
        #77: { Derecha }
          begin
            Sig := Activo + 1;
            while (Sig <= CantTabs) and (not Items[Sig].Habilitado) do
              Inc(Sig);
            if Sig <= CantTabs then
              Activo := Sig;
          end;
        #71: { Home }
          begin
            Sig := 1;
            while (Sig <= CantTabs) and (not Items[Sig].Habilitado) do
              Inc(Sig);
            if Sig <= CantTabs then
              Activo := Sig;
          end;
        #79: { End }
          begin
            Sig := CantTabs;
            while (Sig >= 1) and (not Items[Sig].Habilitado) do
              Dec(Sig);
            if Sig >= 1 then
              Activo := Sig;
          end;
      end;
    end
    else
    begin
      case Tecla of
        #13, #32, #9: { Enter, Espacio o Tab }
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
    Ejecutar := Activo
  else
    Ejecutar := 0;
end;

end.
