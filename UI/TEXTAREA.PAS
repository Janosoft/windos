unit TextArea;

interface

uses Crt;

const
  MAX_LINEAS_TA = 30;
  MAX_COL_TA    = 120;

  { Estados estilo Bootstrap }
  TA_EST_NORMAL   = 0;
  TA_EST_VALIDO   = 1;
  TA_EST_INVALIDO = 2;

  { Bordes simples (iguales en CP437 y CP850) }
  TA_VERT   = #179;
  TA_ESQ_SD = #191;
  TA_ESQ_II = #192;
  TA_HORIZ  = #196;
  TA_ESQ_ID = #217;
  TA_ESQ_SI = #218;

type
  PTextArea = ^TTextArea;
  TTextArea = object
    X, Y: Integer;
    Ancho, Alto: Integer;
    Etiqueta: string[40];
    Placeholder: string[60];
    Lineas: array[1..MAX_LINEAS_TA] of string[MAX_COL_TA];
    CantLineas: Integer;
    Estado: Byte;
    Habilitado: Boolean;
    Enfocado: Boolean;
    ColorFondo: Byte;
    ColorTexto: Byte;
    ColorFocoFondo: Byte;
    ColorFocoTexto: Byte;
    ColorPlaceholder: Byte;
    ColorDesFondo: Byte;
    ColorDesTexto: Byte;
    ColorEtiqueta: Byte;

    constructor Init(AX, AY, AAncho, AAlto: Integer; AEtiqueta: string);
    destructor Done; virtual;
    procedure Limpiar;
    procedure SetTexto(ATexto: string);
    function GetTexto: string;
    function GetLinea(Idx: Integer): string;
    function GetCantLineas: Integer;
    procedure SetPlaceholder(ATexto: string);
    procedure SetEstado(AEstado: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function FilaCaja: Integer;
    function Validar: Boolean; virtual;
    procedure Dibujar; virtual;
    function Editar: Boolean; virtual;
  end;

implementation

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

function RellenarDer(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarDer := Copy(S, 1, Ancho)
  else
    RellenarDer := S + RepetirChar(' ', Ancho - Length(S));
end;

{ ======================== TTextArea ======================== }

constructor TTextArea.Init(AX, AY, AAncho, AAlto: Integer; AEtiqueta: string);
begin
  X := AX;
  Y := AY;
  Ancho := MaxInt(8, AAncho);
  Alto := MaxInt(2, AAlto);
  Etiqueta := AEtiqueta;
  Placeholder := '';
  Estado := TA_EST_NORMAL;
  Habilitado := True;
  Enfocado := False;

  ColorFondo := Blue;
  ColorTexto := White;
  ColorFocoFondo := Cyan;
  ColorFocoTexto := Black;
  ColorPlaceholder := LightGray;
  ColorDesFondo := LightGray;
  ColorDesTexto := DarkGray;
  ColorEtiqueta := LightGray;

  Limpiar;
end;

destructor TTextArea.Done;
begin
end;

procedure TTextArea.Limpiar;
var
  I: Integer;
begin
  for I := 1 to MAX_LINEAS_TA do
    Lineas[I] := '';
  CantLineas := 1;
end;

procedure TTextArea.SetTexto(ATexto: string);
var
  I: Integer;
  Ch: Char;
begin
  Limpiar;
  for I := 1 to Length(ATexto) do
  begin
    Ch := ATexto[I];
    if Ch = #13 then
    begin
      if CantLineas < MAX_LINEAS_TA then
        Inc(CantLineas);
    end
    else if Ch <> #10 then
    begin
      if Length(Lineas[CantLineas]) < MAX_COL_TA then
        Lineas[CantLineas] := Lineas[CantLineas] + Ch;
    end;
  end;
end;

function TTextArea.GetTexto: string;
var
  Res: string;
  I: Integer;
begin
  Res := '';
  for I := 1 to CantLineas do
  begin
    if I > 1 then
      Res := Res + #13#10;
    Res := Res + Lineas[I];
  end;
  GetTexto := Res;
end;

function TTextArea.GetLinea(Idx: Integer): string;
begin
  if (Idx >= 1) and (Idx <= CantLineas) then
    GetLinea := Lineas[Idx]
  else
    GetLinea := '';
end;

function TTextArea.GetCantLineas: Integer;
begin
  GetCantLineas := CantLineas;
end;

procedure TTextArea.SetPlaceholder(ATexto: string);
begin
  Placeholder := ATexto;
end;

procedure TTextArea.SetEstado(AEstado: Byte);
begin
  if (AEstado >= TA_EST_NORMAL) and (AEstado <= TA_EST_INVALIDO) then
    Estado := AEstado;
end;

procedure TTextArea.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TTextArea.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TTextArea.FilaCaja: Integer;
begin
  if Etiqueta <> '' then
    FilaCaja := Y + 1
  else
    FilaCaja := Y;
end;

function TTextArea.Validar: Boolean;
var
  I: Integer;
  TieneTexto: Boolean;
begin
  TieneTexto := False;
  for I := 1 to CantLineas do
    if Lineas[I] <> '' then
      TieneTexto := True;

  if TieneTexto then
    Estado := TA_EST_VALIDO
  else
    Estado := TA_EST_INVALIDO;

  Dibujar;
  Validar := TieneTexto;
end;

procedure TTextArea.Dibujar;
var
  AttrAnt: Byte;
  YCaja, I: Integer;
  TextoFila: string;
  UsarPlaceholder: Boolean;
  BgColor, FgColor: Byte;
begin
  AttrAnt := TextAttr;

  if Etiqueta <> '' then
  begin
    GotoXY(X, Y);
    if not Habilitado then
      TextColor(ColorDesTexto)
    else if Estado = TA_EST_VALIDO then
      TextColor(LightGreen)
    else if Estado = TA_EST_INVALIDO then
      TextColor(LightRed)
    else
      TextColor(ColorEtiqueta);
    Write(Etiqueta);
  end;

  if not Habilitado then
  begin
    BgColor := ColorDesFondo;
    FgColor := ColorDesTexto;
  end
  else if Enfocado then
  begin
    BgColor := ColorFocoFondo;
    FgColor := ColorFocoTexto;
  end
  else if Estado = TA_EST_VALIDO then
  begin
    BgColor := Green;
    FgColor := White;
  end
  else if Estado = TA_EST_INVALIDO then
  begin
    BgColor := Red;
    FgColor := White;
  end
  else
  begin
    BgColor := ColorFondo;
    FgColor := ColorTexto;
  end;

  UsarPlaceholder := (CantLineas = 1) and (Lineas[1] = '') and
    (Placeholder <> '') and (not Enfocado);

  YCaja := FilaCaja;
  TextBackground(BgColor);
  TextColor(FgColor);

  { Borde superior }
  GotoXY(X, YCaja);
  Write(TA_ESQ_SI, RepetirChar(TA_HORIZ, Ancho), TA_ESQ_SD);

  { Filas de contenido }
  for I := 1 to Alto do
  begin
    GotoXY(X, YCaja + I);
    TextBackground(BgColor);
    TextColor(FgColor);
    Write(TA_VERT);

    if UsarPlaceholder and (I = 1) then
    begin
      if Habilitado and (Estado = TA_EST_NORMAL) then
        TextColor(ColorPlaceholder);
      TextoFila := RellenarDer(Placeholder, Ancho);
    end
    else if I <= CantLineas then
      TextoFila := RellenarDer(Lineas[I], Ancho)
    else
      TextoFila := RepetirChar(' ', Ancho);

    Write(TextoFila);
    TextColor(FgColor);
    Write(TA_VERT);
  end;

  { Borde inferior }
  GotoXY(X, YCaja + Alto + 1);
  Write(TA_ESQ_II, RepetirChar(TA_HORIZ, Ancho), TA_ESQ_ID);

  TextAttr := AttrAnt;
end;

function TTextArea.Editar: Boolean;
var
  AttrAnt: Byte;
  BackupLineas: array[1..MAX_LINEAS_TA] of string[MAX_COL_TA];
  BackupCant, I: Integer;
  CurLinea, CurCol, TopLinea, LeftCol, YCaja: Integer;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
  Resto: string;
begin
  if not Habilitado then
  begin
    Editar := False;
    Exit;
  end;

  AttrAnt := TextAttr;
  for I := 1 to MAX_LINEAS_TA do
    BackupLineas[I] := Lineas[I];
  BackupCant := CantLineas;

  Enfocado := True;
  CurLinea := 1;
  CurCol := Length(Lineas[1]) + 1;
  TopLinea := 1;
  LeftCol := 1;
  YCaja := FilaCaja;
  Terminado := False;
  Confirmado := False;

  repeat
    if CurLinea < TopLinea then
      TopLinea := CurLinea;
    if CurLinea >= TopLinea + Alto then
      TopLinea := CurLinea - Alto + 1;

    if CurCol < LeftCol then
      LeftCol := CurCol;
    if CurCol >= LeftCol + Ancho then
      LeftCol := CurCol - Ancho + 1;

    TextBackground(ColorFocoFondo);
    TextColor(ColorFocoTexto);

    { Borde superior }
    GotoXY(X, YCaja);
    Write(TA_ESQ_SI, RepetirChar(TA_HORIZ, Ancho), TA_ESQ_SD);

    { Filas visibles }
    for I := 0 to Alto - 1 do
    begin
      GotoXY(X, YCaja + 1 + I);
      Write(TA_VERT);
      if TopLinea + I <= CantLineas then
        Write(RellenarDer(Copy(Lineas[TopLinea + I], LeftCol, Ancho), Ancho))
      else
        Write(RepetirChar(' ', Ancho));
      Write(TA_VERT);
    end;

    { Borde inferior }
    GotoXY(X, YCaja + Alto + 1);
    Write(TA_ESQ_II, RepetirChar(TA_HORIZ, Ancho), TA_ESQ_ID);

    { Posicionar cursor }
    GotoXY(X + 1 + (CurCol - LeftCol), YCaja + 1 + (CurLinea - TopLinea));

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #72: { Arriba }
          if CurLinea > 1 then
          begin
            Dec(CurLinea);
            CurCol := MinInt(CurCol, Length(Lineas[CurLinea]) + 1);
          end;
        #80: { Abajo }
          if CurLinea < CantLineas then
          begin
            Inc(CurLinea);
            CurCol := MinInt(CurCol, Length(Lineas[CurLinea]) + 1);
          end;
        #75: { Izquierda }
          if CurCol > 1 then
            Dec(CurCol)
          else if CurLinea > 1 then
          begin
            Dec(CurLinea);
            CurCol := Length(Lineas[CurLinea]) + 1;
          end;
        #77: { Derecha }
          if CurCol <= Length(Lineas[CurLinea]) then
            Inc(CurCol)
          else if CurLinea < CantLineas then
          begin
            Inc(CurLinea);
            CurCol := 1;
          end;
        #71: { Home }
          CurCol := 1;
        #79: { End }
          CurCol := Length(Lineas[CurLinea]) + 1;
        #83: { Delete }
          if CurCol <= Length(Lineas[CurLinea]) then
            Delete(Lineas[CurLinea], CurCol, 1)
          else if (CurLinea < CantLineas) and
                  (Length(Lineas[CurLinea]) + Length(Lineas[CurLinea + 1]) <= MAX_COL_TA) then
          begin
            Lineas[CurLinea] := Lineas[CurLinea] + Lineas[CurLinea + 1];
            for I := CurLinea + 1 to CantLineas - 1 do
              Lineas[I] := Lineas[I + 1];
            Lineas[CantLineas] := '';
            Dec(CantLineas);
          end;
        #60: { F2 - Confirmar }
          begin
            Terminado := True;
            Confirmado := True;
          end;
      end;
    end
    else
    begin
      case Tecla of
        #9, #10: { Tab o Ctrl+Enter - Confirmar }
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc - Cancelar }
          begin
            for I := 1 to MAX_LINEAS_TA do
              Lineas[I] := BackupLineas[I];
            CantLineas := BackupCant;
            Terminado := True;
            Confirmado := False;
          end;
        #13: { Enter - Nueva linea }
          if CantLineas < MAX_LINEAS_TA then
          begin
            Resto := Copy(Lineas[CurLinea], CurCol,
              Length(Lineas[CurLinea]) - CurCol + 1);
            Lineas[CurLinea] := Copy(Lineas[CurLinea], 1, CurCol - 1);
            Inc(CantLineas);
            for I := CantLineas downto CurLinea + 2 do
              Lineas[I] := Lineas[I - 1];
            Lineas[CurLinea + 1] := Resto;
            Inc(CurLinea);
            CurCol := 1;
          end;
        #8: { Backspace }
          if CurCol > 1 then
          begin
            Dec(CurCol);
            Delete(Lineas[CurLinea], CurCol, 1);
          end
          else if (CurLinea > 1) and
                  (Length(Lineas[CurLinea - 1]) + Length(Lineas[CurLinea]) <= MAX_COL_TA) then
          begin
            CurCol := Length(Lineas[CurLinea - 1]) + 1;
            Lineas[CurLinea - 1] := Lineas[CurLinea - 1] + Lineas[CurLinea];
            for I := CurLinea to CantLineas - 1 do
              Lineas[I] := Lineas[I + 1];
            Lineas[CantLineas] := '';
            Dec(CantLineas);
            Dec(CurLinea);
          end;
      else
        if (Ord(Tecla) >= 32) and (Ord(Tecla) <= 126) and
           (Length(Lineas[CurLinea]) < MAX_COL_TA) then
        begin
          Insert(Tecla, Lineas[CurLinea], CurCol);
          Inc(CurCol);
        end;
      end;
    end;
  until Terminado;

  Enfocado := False;
  TextAttr := AttrAnt;
  Dibujar;
  Editar := Confirmado;
end;

end.
