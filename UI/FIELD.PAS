unit Field;

interface

uses Crt;

const
  { Tipos de campo }
  FLD_TEXTO    = 1;
  FLD_NUMERO   = 2;
  FLD_PASSWORD = 3;
  FLD_FECHA    = 4;

  { Estados estilo Bootstrap (validacion) }
  EST_NORMAL   = 0;
  EST_VALIDO   = 1;
  EST_INVALIDO = 2;

type
  PField = ^TField;
  TField = object
    X, Y: Integer;
    Ancho: Integer;
    MaxLen: Byte;
    Etiqueta: string[40];
    Placeholder: string[60];
    Valor: string;
    Tipo: Byte;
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

    constructor Init(AX, AY, AAncho: Integer; AEtiqueta: string);
    destructor Done; virtual;
    procedure SetPosicion(AX, AY: Integer);
    procedure SetValor(AValor: string);
    function GetValor: string;
    procedure SetPlaceholder(ATexto: string);
    procedure SetTipo(ATipo: Byte);
    procedure SetMaxLen(AMax: Byte);
    procedure SetEstado(AEstado: Byte);
    procedure SetHabilitado(AHabilitado: Boolean);
    procedure SetEnfocado(AEnfocado: Boolean);
    procedure SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
    function FilaInput: Integer;
    function Validar: Boolean; virtual;
    procedure Dibujar; virtual;
    function Editar: Boolean; virtual;
  end;

function EsFechaValida(S: string): Boolean;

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

function EsCaracterValido(Ch: Char; Tipo: Byte; PosCursor: Integer;
  ValorActual: string): Boolean;
begin
  if (Ord(Ch) < 32) or (Ord(Ch) > 126) then
  begin
    EsCaracterValido := False;
    Exit;
  end;

  case Tipo of
    FLD_NUMERO:
      begin
        if (Ch >= '0') and (Ch <= '9') then
          EsCaracterValido := True
        else if (Ch = '-') and (PosCursor = 1) and (Pos('-', ValorActual) = 0) then
          EsCaracterValido := True
        else if (Ch = '.') and (Pos('.', ValorActual) = 0) then
          EsCaracterValido := True
        else
          EsCaracterValido := False;
      end;
    FLD_FECHA:
      EsCaracterValido := ((Ch >= '0') and (Ch <= '9')) or (Ch = '/');
  else
    EsCaracterValido := True;
  end;
end;

function EsBisiesto(Anio: Integer): Boolean;
begin
  EsBisiesto := ((Anio mod 4 = 0) and (Anio mod 100 <> 0)) or
                (Anio mod 400 = 0);
end;

function DiasDelMes(Mes, Anio: Integer): Integer;
begin
  case Mes of
    1, 3, 5, 7, 8, 10, 12: DiasDelMes := 31;
    4, 6, 9, 11:           DiasDelMes := 30;
    2:
      if EsBisiesto(Anio) then DiasDelMes := 29 else DiasDelMes := 28;
  else
    DiasDelMes := 0;
  end;
end;

function EsFechaValida(S: string): Boolean;
var
  P1, P2, I, CantBarras: Integer;
  SDia, SMes, SAnio: string;
  Dia, Mes, Anio, Err1, Err2, Err3: Integer;
begin
  EsFechaValida := False;
  CantBarras := 0;
  P1 := 0;
  P2 := 0;
  for I := 1 to Length(S) do
    if S[I] = '/' then
    begin
      Inc(CantBarras);
      if CantBarras = 1 then P1 := I
      else if CantBarras = 2 then P2 := I;
    end;

  if CantBarras <> 2 then Exit;

  SDia := Copy(S, 1, P1 - 1);
  SMes := Copy(S, P1 + 1, P2 - P1 - 1);
  SAnio := Copy(S, P2 + 1, Length(S) - P2);

  if (SDia = '') or (SMes = '') or (Length(SAnio) <> 4) then Exit;

  Val(SDia, Dia, Err1);
  Val(SMes, Mes, Err2);
  Val(SAnio, Anio, Err3);

  if (Err1 <> 0) or (Err2 <> 0) or (Err3 <> 0) then Exit;
  if (Anio < 1900) or (Anio > 2100) then Exit;
  if (Mes < 1) or (Mes > 12) then Exit;
  if (Dia < 1) or (Dia > DiasDelMes(Mes, Anio)) then Exit;

  EsFechaValida := True;
end;

{ ======================== TField ======================== }

constructor TField.Init(AX, AY, AAncho: Integer; AEtiqueta: string);
begin
  X := AX;
  Y := AY;
  Ancho := MaxInt(4, AAncho);
  MaxLen := 60;
  Etiqueta := AEtiqueta;
  Placeholder := '';
  Valor := '';
  Tipo := FLD_TEXTO;
  Estado := EST_NORMAL;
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
end;

destructor TField.Done;
begin
end;

procedure TField.SetPosicion(AX, AY: Integer);
begin
  X := AX;
  Y := AY;
end;

procedure TField.SetValor(AValor: string);
begin
  if Length(AValor) > MaxLen then
    Valor := Copy(AValor, 1, MaxLen)
  else
    Valor := AValor;
end;

function TField.GetValor: string;
begin
  GetValor := Valor;
end;

procedure TField.SetPlaceholder(ATexto: string);
begin
  Placeholder := ATexto;
end;

procedure TField.SetTipo(ATipo: Byte);
begin
  if (ATipo >= FLD_TEXTO) and (ATipo <= FLD_FECHA) then
  begin
    Tipo := ATipo;
    if Tipo = FLD_FECHA then
      SetMaxLen(10);
  end;
end;

procedure TField.SetMaxLen(AMax: Byte);
begin
  if AMax > 0 then
    MaxLen := AMax;
  if Length(Valor) > MaxLen then
    Valor := Copy(Valor, 1, MaxLen);
end;

procedure TField.SetEstado(AEstado: Byte);
begin
  if (AEstado >= EST_NORMAL) and (AEstado <= EST_INVALIDO) then
    Estado := AEstado;
end;

procedure TField.SetHabilitado(AHabilitado: Boolean);
begin
  Habilitado := AHabilitado;
  if not Habilitado then
    Enfocado := False;
end;

procedure TField.SetEnfocado(AEnfocado: Boolean);
begin
  if Habilitado then
    Enfocado := AEnfocado
  else
    Enfocado := False;
end;

procedure TField.SetColores(AFondo, ATexto, AFocoFondo, AFocoTexto: Byte);
begin
  ColorFondo := AFondo;
  ColorTexto := ATexto;
  ColorFocoFondo := AFocoFondo;
  ColorFocoTexto := AFocoTexto;
end;

function TField.FilaInput: Integer;
begin
  if Etiqueta <> '' then
    FilaInput := Y + 1
  else
    FilaInput := Y;
end;

function TField.Validar: Boolean;
var
  Ok: Boolean;
  Num: Real;
  Err: Integer;
begin
  case Tipo of
    FLD_FECHA:
      Ok := EsFechaValida(Valor);
    FLD_NUMERO:
      begin
        Val(Valor, Num, Err);
        Ok := (Valor <> '') and (Err = 0);
      end;
  else
    Ok := (Valor <> '');
  end;

  if Ok then
    Estado := EST_VALIDO
  else
    Estado := EST_INVALIDO;

  Dibujar;
  Validar := Ok;
end;

procedure TField.Dibujar;
var
  AttrAnt: Byte;
  YIn: Integer;
  Visible, Mostrar: string;
  UsarPlaceholder: Boolean;
begin
  AttrAnt := TextAttr;

  if Etiqueta <> '' then
  begin
    GotoXY(X, Y);
    if not Habilitado then
      TextColor(ColorDesTexto)
    else if Estado = EST_VALIDO then
      TextColor(LightGreen)
    else if Estado = EST_INVALIDO then
      TextColor(LightRed)
    else
      TextColor(ColorEtiqueta);
    Write(Etiqueta);
  end;

  YIn := FilaInput;
  UsarPlaceholder := (Valor = '') and (Placeholder <> '') and (not Enfocado);

  if UsarPlaceholder then
    Visible := Copy(Placeholder, 1, Ancho)
  else
  begin
    if Tipo = FLD_PASSWORD then
      Visible := RepetirChar('*', Length(Valor))
    else
      Visible := Valor;

    if Length(Visible) > Ancho then
      Visible := Copy(Visible, Length(Visible) - Ancho + 1, Ancho);
  end;

  Mostrar := Visible + RepetirChar(' ', MaxInt(0, Ancho - Length(Visible)));

  GotoXY(X, YIn);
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
  else if Estado = EST_VALIDO then
  begin
    TextBackground(Green);
    TextColor(White);
  end
  else if Estado = EST_INVALIDO then
  begin
    TextBackground(Red);
    TextColor(White);
  end
  else
  begin
    TextBackground(ColorFondo);
    if UsarPlaceholder then
      TextColor(ColorPlaceholder)
    else
      TextColor(ColorTexto);
  end;

  Write('[', Mostrar, ']');
  TextAttr := AttrAnt;
end;

function TField.Editar: Boolean;
var
  AttrAnt: Byte;
  ValorAnt, Visible, Mostrar: string;
  CursorPos, Desp, YIn: Integer;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
begin
  if not Habilitado then
  begin
    Editar := False;
    Exit;
  end;

  AttrAnt := TextAttr;
  ValorAnt := Valor;
  Enfocado := True;
  CursorPos := Length(Valor) + 1;
  Desp := 0;
  YIn := FilaInput;
  Terminado := False;
  Confirmado := False;

  repeat
    { Ajustar desplazamiento horizontal para que el cursor siempre sea visible }
    if CursorPos - 1 < Desp then
      Desp := CursorPos - 1;
    if CursorPos - 1 >= Desp + Ancho then
      Desp := CursorPos - Ancho;

    if Tipo = FLD_PASSWORD then
      Visible := RepetirChar('*', Length(Valor))
    else
      Visible := Valor;

    Visible := Copy(Visible, Desp + 1, Ancho);
    Mostrar := Visible + RepetirChar(' ', MaxInt(0, Ancho - Length(Visible)));

    if Etiqueta <> '' then
    begin
      GotoXY(X, Y);
      TextAttr := AttrAnt;
      TextColor(ColorEtiqueta);
      Write(Etiqueta);
    end;

    GotoXY(X, YIn);
    TextBackground(ColorFocoFondo);
    TextColor(ColorFocoTexto);
    Write('[', Mostrar, ']');

    { Posicionar cursor de texto dentro del campo }
    GotoXY(X + 1 + (CursorPos - 1 - Desp), YIn);

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #75: { Izquierda }
          if CursorPos > 1 then Dec(CursorPos);
        #77: { Derecha }
          if CursorPos <= Length(Valor) then Inc(CursorPos);
        #71: { Home }
          CursorPos := 1;
        #79: { End }
          CursorPos := Length(Valor) + 1;
        #83: { Delete }
          if CursorPos <= Length(Valor) then
            Delete(Valor, CursorPos, 1);
      end;
    end
    else
    begin
      case Tecla of
        #13, #9: { Enter o Tab }
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27: { Esc }
          begin
            Valor := ValorAnt;
            Terminado := True;
            Confirmado := False;
          end;
        #8: { Backspace }
          if CursorPos > 1 then
          begin
            Dec(CursorPos);
            Delete(Valor, CursorPos, 1);
          end;
      else
        if (Length(Valor) < MaxLen) and
           EsCaracterValido(Tecla, Tipo, CursorPos, Valor) then
        begin
          Insert(Tecla, Valor, CursorPos);
          Inc(CursorPos);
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
