program Kiosk;

uses Crt, Field, Table, Button, Dialog, Alert, Screen;

const
  MAX_PRODUCTOS = 8;

  { Tarjeta impresa del dueno: unica forma de cancelar una venta en curso }
  COD_CANCELAR_DUENO = '9999';

  { Acciones devueltas por TKioskField.EditarKiosk }
  ACC_NINGUNA  = 0;
  ACC_ENTER    = 1;
  ACC_ESC      = 2;
  ACC_COBRAR   = 3; { F9 }
  ACC_CATALOGO = 4; { F2 }
  ACC_MAS      = 5; { + sobre codigo vacio: +1 al ultimo producto }
  ACC_MENOS    = 6; { - sobre codigo vacio: -1 al ultimo producto }
  ACC_CANTIDAD = 7; { Tab sobre codigo: editar cantidad exacta }

type
  TProducto = record
    Codigo: string[16];
    Nombre: string[28];
    Precio: Real;
  end;

  TItemVenta = record
    Codigo: string[16];
    Nombre: string[28];
    Cantidad: Integer;
    PrecioUnit: Real;
  end;

  { Extension liviana de TField para escaneo agil, +/-, Tab y F9 }
  TKioskField = object(TField)
    ModoCantidad: Boolean;

    constructor Init(AX, AY, AAncho: Integer; AEtiqueta: string;
      AModoCantidad: Boolean);
    function EditarKiosk: Byte;
  end;

  { Ventana modal de cobro basada en TCartel + TField + TButton }
  TModalCobro = object(TCartel)
    Total: Real;
    Recibido: Real;
    Vuelto: Real;
    FldPago: TField;
    BtnConfirmar: TButton;
    BtnCancelar: TButton;
    YBaseExtra: Integer;

    constructor Init(ATotal: Real);
    destructor Done; virtual;
    function AltoContenidoExtra: Integer; virtual;
    procedure DibujarLineaInterior(CurY: Integer; TextoLinea: string;
      AColorTexto: Byte);
    procedure DibujarVuelto;
    procedure DibujarContenidoExtra(YInicio: Integer); virtual;
    function EditarPagoEnVivo: Boolean;
    function Ejecutar: Boolean;
  end;

var
  Catalogo: array[1..MAX_PRODUCTOS] of TProducto;
  Items: array[1..MAX_FILAS_TBL] of TItemVenta;
  CantItems: Integer;
  UltimoItemIdx: Integer;

  Scr: TScreen;
  FldCodigo: TKioskField;
  FldCant: TKioskField;
  BtnCobrar: TButton;
  TblTicket: TTable;
  LineaEstado: string[74];
  ColorEstado: Byte;

{ ======================== Helpers ======================== }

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

function RellenarDer(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarDer := Copy(S, 1, Ancho)
  else
    RellenarDer := S + RepetirChar(' ', Ancho - Length(S));
end;

function RellenarIzq(S: string; Ancho: Integer): string;
begin
  if Length(S) >= Ancho then
    RellenarIzq := Copy(S, 1, Ancho)
  else
    RellenarIzq := RepetirChar(' ', Ancho - Length(S)) + S;
end;

function LimpiarEspacios(S: string): string;
var
  I, J: Integer;
begin
  I := 1;
  while (I <= Length(S)) and (S[I] = ' ') do
    Inc(I);
  J := Length(S);
  while (J >= I) and (S[J] = ' ') do
    Dec(J);
  if I > J then
    LimpiarEspacios := ''
  else
    LimpiarEspacios := Copy(S, I, J - I + 1);
end;

function IntAStr(N: Integer): string;
var
  S: string;
begin
  Str(N, S);
  IntAStr := S;
end;

function FormatearPrecio(Monto: Real): string;
var
  S: string;
begin
  if Abs(Monto) < 0.005 then
    Monto := 0.0;
  Str(Monto:0:2, S);
  FormatearPrecio := '$ ' + S;
end;

procedure MostrarAlerta(Mensaje: string; Variante: Byte; DuracionMs: Word);
var
  Alr: TAlert;
begin
  Alr.Init(Mensaje, Variante);
  Alr.Mostrar(DuracionMs);
  Alr.Done;
end;

{ ======================== TKioskField ======================== }

constructor TKioskField.Init(AX, AY, AAncho: Integer; AEtiqueta: string;
  AModoCantidad: Boolean);
begin
  inherited Init(AX, AY, AAncho, AEtiqueta);
  ModoCantidad := AModoCantidad;
  if ModoCantidad then
  begin
    SetTipo(FLD_NUMERO);
    SetMaxLen(4);
    SetValor('1');
  end
  else
    SetMaxLen(20);
end;

function TKioskField.EditarKiosk: Byte;
var
  AttrAnt: Byte;
  Visible, Mostrar: string;
  CursorPos, Desp, YIn, CantNum, Err: Integer;
  Tecla: Char;
  Terminado, PrimeraTecla: Boolean;
  Accion: Byte;
begin
  if not Habilitado then
  begin
    EditarKiosk := ACC_NINGUNA;
    Exit;
  end;

  AttrAnt := TextAttr;
  Enfocado := True;
  CursorPos := Length(Valor) + 1;
  Desp := 0;
  YIn := FilaInput;
  Terminado := False;
  PrimeraTecla := ModoCantidad;
  Accion := ACC_NINGUNA;

  repeat
    if CursorPos - 1 < Desp then
      Desp := CursorPos - 1;
    if CursorPos - 1 >= Desp + Ancho then
      Desp := CursorPos - Ancho;

    Visible := Copy(Valor, Desp + 1, Ancho);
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
    GotoXY(X + 1 + (CursorPos - 1 - Desp), YIn);

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #60: { F2 - Catalogo }
          begin
            Terminado := True;
            Accion := ACC_CATALOGO;
          end;
        #67: { F9 - Cobrar }
          begin
            Terminado := True;
            Accion := ACC_COBRAR;
          end;
        #75: { Izquierda }
          begin
            if CursorPos > 1 then Dec(CursorPos);
            PrimeraTecla := False;
          end;
        #77: { Derecha }
          begin
            if CursorPos <= Length(Valor) then Inc(CursorPos);
            PrimeraTecla := False;
          end;
        #71: { Home }
          begin
            CursorPos := 1;
            PrimeraTecla := False;
          end;
        #79: { End }
          begin
            CursorPos := Length(Valor) + 1;
            PrimeraTecla := False;
          end;
        #83: { Delete }
          begin
            if CursorPos <= Length(Valor) then
              Delete(Valor, CursorPos, 1);
            PrimeraTecla := False;
          end;
      end;
    end
    else
    begin
      case Tecla of
        #13: { Enter }
          begin
            Terminado := True;
            Accion := ACC_ENTER;
          end;
        #9: { Tab }
          begin
            Terminado := True;
            if ModoCantidad then
              Accion := ACC_ENTER
            else
              Accion := ACC_CANTIDAD;
          end;
        #27: { Esc }
          begin
            Terminado := True;
            Accion := ACC_ESC;
          end;
        #8: { Backspace }
          begin
            if CursorPos > 1 then
            begin
              Dec(CursorPos);
              Delete(Valor, CursorPos, 1);
            end;
            PrimeraTecla := False;
          end;
        '+':
          if ModoCantidad then
          begin
            Val(Valor, CantNum, Err);
            if (Err <> 0) or (CantNum < 1) then CantNum := 1;
            if CantNum < 999 then Inc(CantNum);
            Valor := IntAStr(CantNum);
            CursorPos := Length(Valor) + 1;
            PrimeraTecla := False;
          end
          else if Valor = '' then
          begin
            Terminado := True;
            Accion := ACC_MAS;
          end;
        '-':
          if ModoCantidad then
          begin
            Val(Valor, CantNum, Err);
            if (Err <> 0) or (CantNum <= 1) then
              CantNum := 1
            else
              Dec(CantNum);
            Valor := IntAStr(CantNum);
            CursorPos := Length(Valor) + 1;
            PrimeraTecla := False;
          end
          else if Valor = '' then
          begin
            Terminado := True;
            Accion := ACC_MENOS;
          end;
      else
        if ModoCantidad then
        begin
          if (Tecla >= '0') and (Tecla <= '9') then
          begin
            if PrimeraTecla then
            begin
              Valor := Tecla;
              CursorPos := 2;
              PrimeraTecla := False;
            end
            else if Length(Valor) < MaxLen then
            begin
              Insert(Tecla, Valor, CursorPos);
              Inc(CursorPos);
            end;
          end;
        end
        else
        begin
          if (Ord(Tecla) >= 32) and (Ord(Tecla) <= 126) and
             (Length(Valor) < MaxLen) then
          begin
            Insert(Tecla, Valor, CursorPos);
            Inc(CursorPos);
          end;
        end;
      end;
    end;
  until Terminado;

  Enfocado := False;
  TextAttr := AttrAnt;
  Dibujar;
  EditarKiosk := Accion;
end;

{ ======================== TModalCobro ======================== }

constructor TModalCobro.Init(ATotal: Real);
begin
  inherited Init('COBRAR VENTA', '');
  SetAncho(46);
  Total := ATotal;
  Recibido := 0.0;
  Vuelto := -Total;
  YBaseExtra := 1;

  FldPago.Init(1, 1, 20, 'Efectivo recibido ($):');
  FldPago.SetTipo(FLD_NUMERO);
  FldPago.SetMaxLen(12);
  FldPago.SetPlaceholder('0.00');
  FldPago.SetColores(Black, White, Cyan, Black);
  FldPago.ColorEtiqueta := White;

  BtnConfirmar.Init(1, 1, 'Confirmar', BTN_SUCCESS);
  BtnCancelar.Init(1, 1, 'Cancelar', BTN_SECONDARY);
end;

destructor TModalCobro.Done;
begin
  FldPago.Done;
  BtnConfirmar.Done;
  BtnCancelar.Done;
  inherited Done;
end;

function TModalCobro.AltoContenidoExtra: Integer;
begin
  AltoContenidoExtra := 9;
end;

procedure TModalCobro.DibujarLineaInterior(CurY: Integer; TextoLinea: string;
  AColorTexto: Byte);
begin
  GotoXY(X, CurY);
  TextBackground(ColorFondo);
  TextColor(ColorBorde);
  Write(CH_VERT);
  TextColor(AColorTexto);
  Write(' ', RellenarDer(TextoLinea, Ancho - 4), ' ');
  TextColor(ColorBorde);
  Write(CH_VERT);
end;

procedure TModalCobro.DibujarVuelto;
var
  AttrAnt: Byte;
  Txt: string;
  Diff: Real;
  ColVuelto: Byte;
begin
  AttrAnt := TextAttr;
  Diff := Recibido - Total;
  if Abs(Diff) < 0.005 then Diff := 0.0;

  if FldPago.GetValor = '' then
  begin
    Txt := 'Vuelto a devolver:  ' + FormatearPrecio(0.0);
    ColVuelto := LightGray;
  end
  else if Diff < 0 then
  begin
    Txt := 'Falta abonar:       ' + FormatearPrecio(-Diff);
    ColVuelto := LightRed;
  end
  else
  begin
    Txt := 'Vuelto a devolver:  ' + FormatearPrecio(Diff);
    ColVuelto := LightGreen;
  end;

  DibujarLineaInterior(YBaseExtra + 5, Txt, ColVuelto);
  TextAttr := AttrAnt;
end;

procedure TModalCobro.DibujarContenidoExtra(YInicio: Integer);
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  YBaseExtra := YInicio;

  { Fila 0: Total a pagar }
  DibujarLineaInterior(YInicio,
    'Total a pagar:      ' + FormatearPrecio(Total), Yellow);

  { Fila 1: espacio }
  DibujarLineaInterior(YInicio + 1, '', ColorTexto);

  { Filas 2 y 3: campo Efectivo recibido }
  DibujarLineaInterior(YInicio + 2, '', ColorTexto);
  DibujarLineaInterior(YInicio + 3, '', ColorTexto);
  FldPago.SetPosicion(X + 3, YInicio + 2);
  TextBackground(ColorFondo);
  FldPago.Dibujar;

  { Fila 4: espacio }
  DibujarLineaInterior(YInicio + 4, '', ColorTexto);

  { Fila 5: Vuelto / Falta }
  DibujarVuelto;

  { Fila 6: espacio }
  DibujarLineaInterior(YInicio + 6, '', ColorTexto);

  { Fila 7: Botones Confirmar y Cancelar }
  DibujarLineaInterior(YInicio + 7, '', ColorTexto);
  BtnConfirmar.SetPosicion(X + 7, YInicio + 7);
  BtnCancelar.SetPosicion(X + 26, YInicio + 7);
  BtnConfirmar.Dibujar;
  BtnCancelar.Dibujar;

  { Fila 8: espacio }
  DibujarLineaInterior(YInicio + 8, '', ColorTexto);

  TextAttr := AttrAnt;
end;

function TModalCobro.EditarPagoEnVivo: Boolean;
var
  AttrAnt: Byte;
  Visible, Mostrar: string;
  CursorPos, Desp, YIn, Err: Integer;
  Tecla: Char;
  Terminado, Confirmado: Boolean;
  MontoTmp: Real;
begin
  AttrAnt := TextAttr;
  FldPago.SetEnfocado(True);
  FldPago.SetEstado(EST_NORMAL);
  CursorPos := Length(FldPago.Valor) + 1;
  Desp := 0;
  YIn := FldPago.FilaInput;
  Terminado := False;
  Confirmado := False;

  repeat
    if CursorPos - 1 < Desp then
      Desp := CursorPos - 1;
    if CursorPos - 1 >= Desp + FldPago.Ancho then
      Desp := CursorPos - FldPago.Ancho;

    Visible := Copy(FldPago.Valor, Desp + 1, FldPago.Ancho);
    Mostrar := Visible + RepetirChar(' ', MaxInt(0, FldPago.Ancho - Length(Visible)));

    GotoXY(FldPago.X, FldPago.Y);
    TextBackground(ColorFondo);
    TextColor(FldPago.ColorEtiqueta);
    Write(FldPago.Etiqueta);

    { Actualizar vuelto en vivo }
    if FldPago.Valor = '' then
      Recibido := 0.0
    else
    begin
      Val(FldPago.Valor, MontoTmp, Err);
      if Err = 0 then Recibido := MontoTmp else Recibido := 0.0;
    end;
    Vuelto := Recibido - Total;
    DibujarVuelto;

    GotoXY(FldPago.X, YIn);
    TextBackground(FldPago.ColorFocoFondo);
    TextColor(FldPago.ColorFocoTexto);
    Write('[', Mostrar, ']');
    GotoXY(FldPago.X + 1 + (CursorPos - 1 - Desp), YIn);

    Tecla := ReadKey;
    if Tecla = #0 then
    begin
      Tecla := ReadKey;
      case Tecla of
        #75: if CursorPos > 1 then Dec(CursorPos);
        #77: if CursorPos <= Length(FldPago.Valor) then Inc(CursorPos);
        #71: CursorPos := 1;
        #79: CursorPos := Length(FldPago.Valor) + 1;
        #83: if CursorPos <= Length(FldPago.Valor) then
               Delete(FldPago.Valor, CursorPos, 1);
      end;
    end
    else
    begin
      case Tecla of
        #13, #9:
          begin
            Terminado := True;
            Confirmado := True;
          end;
        #27:
          begin
            Terminado := True;
            Confirmado := False;
          end;
        #8:
          if CursorPos > 1 then
          begin
            Dec(CursorPos);
            Delete(FldPago.Valor, CursorPos, 1);
          end;
      else
        if Length(FldPago.Valor) < FldPago.MaxLen then
        begin
          if ((Tecla >= '0') and (Tecla <= '9')) or
             ((Tecla = '.') and (Pos('.', FldPago.Valor) = 0)) then
          begin
            Insert(Tecla, FldPago.Valor, CursorPos);
            Inc(CursorPos);
          end;
        end;
      end;
    end;
  until Terminado;

  FldPago.SetEnfocado(False);
  TextBackground(ColorFondo);
  FldPago.Dibujar;
  TextAttr := AttrAnt;
  EditarPagoEnVivo := Confirmado;
end;

function TModalCobro.Ejecutar: Boolean;
var
  Tecla: Char;
  FocoBtn: Byte; { 1 = Confirmar, 2 = Cancelar }
  EnCampo, SalirModal, Cobrado: Boolean;
  Err: Integer;
  MontoTmp: Real;
begin
  Dibujar;
  EnCampo := True;
  FocoBtn := 1;
  SalirModal := False;
  Cobrado := False;

  repeat
    if EnCampo then
    begin
      BtnConfirmar.SetEnfocado(False);
      BtnCancelar.SetEnfocado(False);
      BtnConfirmar.Dibujar;
      BtnCancelar.Dibujar;

      if not EditarPagoEnVivo then
      begin
        SalirModal := True;
        Cobrado := False;
      end
      else
      begin
        Val(FldPago.GetValor, MontoTmp, Err);
        if (FldPago.GetValor = '') or (Err <> 0) or (MontoTmp + 0.005 < Total) then
        begin
          FldPago.SetEstado(EST_INVALIDO);
          TextBackground(ColorFondo);
          FldPago.Dibujar;
          MostrarAlerta('El monto recibido es menor al total.', ALR_DANGER, 1500);
          Dibujar;
        end
        else
        begin
          Recibido := MontoTmp;
          Vuelto := Recibido - Total;
          if Abs(Vuelto) < 0.005 then Vuelto := 0.0;
          FldPago.SetEstado(EST_VALIDO);
          TextBackground(ColorFondo);
          FldPago.Dibujar;
          DibujarVuelto;
          EnCampo := False;
          FocoBtn := 1;
        end;
      end;
    end
    else
    begin
      BtnConfirmar.SetEnfocado(FocoBtn = 1);
      BtnCancelar.SetEnfocado(FocoBtn = 2);
      BtnConfirmar.Dibujar;
      BtnCancelar.Dibujar;

      Tecla := ReadKey;
      if Tecla = #0 then
      begin
        Tecla := ReadKey;
        case Tecla of
          #75: FocoBtn := 1; { Izquierda }
          #77: FocoBtn := 2; { Derecha }
          #72: EnCampo := True; { Arriba -> volver a editar monto }
        end;
      end
      else
      begin
        case Tecla of
          #9: { Tab }
            if FocoBtn = 1 then
              FocoBtn := 2
            else
              EnCampo := True;
          #13, #32: { Enter o Espacio }
            begin
              Cobrado := (FocoBtn = 1);
              SalirModal := True;
            end;
          #27: { Esc }
            begin
              Cobrado := False;
              SalirModal := True;
            end;
        end;
      end;
    end;
  until SalirModal;

  Ejecutar := Cobrado;
end;

{ ======================== Logica del Kiosko ======================== }

procedure InicializarCatalogo;
begin
  Catalogo[1].Codigo := '1001';
  Catalogo[1].Nombre := 'Alfajor Jorgito';
  Catalogo[1].Precio := 900.00;

  Catalogo[2].Codigo := '1002';
  Catalogo[2].Nombre := 'Coca-Cola 500ml';
  Catalogo[2].Precio := 1500.00;

  Catalogo[3].Codigo := '1003';
  Catalogo[3].Nombre := 'Agua Mineral 500ml';
  Catalogo[3].Precio := 1000.00;

  Catalogo[4].Codigo := '1004';
  Catalogo[4].Nombre := 'Papas Lays 85g';
  Catalogo[4].Precio := 1800.00;

  Catalogo[5].Codigo := '1005';
  Catalogo[5].Nombre := 'Chicles Beldent';
  Catalogo[5].Precio := 650.00;

  Catalogo[6].Codigo := '1006';
  Catalogo[6].Nombre := 'Galletitas Oreo';
  Catalogo[6].Precio := 1400.00;

  Catalogo[7].Codigo := '1007';
  Catalogo[7].Nombre := 'Jugo Baggio 200ml';
  Catalogo[7].Precio := 750.00;

  Catalogo[8].Codigo := '1008';
  Catalogo[8].Nombre := 'Chocolate Cofler';
  Catalogo[8].Precio := 1200.00;
end;

function BuscarEnCatalogo(Codigo: string): Integer;
var
  I: Integer;
begin
  BuscarEnCatalogo := 0;
  for I := 1 to MAX_PRODUCTOS do
    if Catalogo[I].Codigo = Codigo then
    begin
      BuscarEnCatalogo := I;
      Exit;
    end;
end;

function BuscarEnTicket(Codigo: string): Integer;
var
  I: Integer;
begin
  BuscarEnTicket := 0;
  for I := 1 to CantItems do
    if Items[I].Codigo = Codigo then
    begin
      BuscarEnTicket := I;
      Exit;
    end;
end;

function CalcularTotalVenta: Real;
var
  I: Integer;
  Suma: Real;
begin
  Suma := 0.0;
  for I := 1 to CantItems do
    Suma := Suma + (Items[I].Cantidad * Items[I].PrecioUnit);
  CalcularTotalVenta := Suma;
end;

function CalcularTotalUnidades: Integer;
var
  I, Suma: Integer;
begin
  Suma := 0;
  for I := 1 to CantItems do
    Suma := Suma + Items[I].Cantidad;
  CalcularTotalUnidades := Suma;
end;

procedure ActualizarFilaTabla(Idx: Integer);
var
  Subt: Real;
begin
  if (Idx < 1) or (Idx > CantItems) then Exit;
  Subt := Items[Idx].Cantidad * Items[Idx].PrecioUnit;
  TblTicket.SetCelda(Idx, 1, Items[Idx].Codigo);
  TblTicket.SetCelda(Idx, 2, Items[Idx].Nombre);
  TblTicket.SetCelda(Idx, 3, RellenarIzq(IntAStr(Items[Idx].Cantidad), 5));
  TblTicket.SetCelda(Idx, 4, RellenarIzq(FormatearPrecio(Items[Idx].PrecioUnit), 11));
  TblTicket.SetCelda(Idx, 5, RellenarIzq(FormatearPrecio(Subt), 11));
end;

procedure DibujarLineaEstado;
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  GotoXY(3, 5);
  TextBackground(Black);
  TextColor(ColorEstado);
  Write(RellenarDer(LineaEstado, 74));
  TextAttr := AttrAnt;
end;

procedure DibujarTotales;
var
  AttrAnt: Byte;
  TxtIzq, TxtTotal: string;
begin
  AttrAnt := TextAttr;

  TxtIzq := 'Productos: ' + IntAStr(CantItems) +
            '   Unidades: ' + IntAStr(CalcularTotalUnidades);
  TxtTotal := ' TOTAL: ' + FormatearPrecio(CalcularTotalVenta) + ' ';

  GotoXY(3, 21);
  TextBackground(Black);
  TextColor(LightGray);
  Write(RellenarDer(TxtIzq, 45));

  GotoXY(79 - Length(TxtTotal), 21);
  TextBackground(Green);
  TextColor(White);
  Write(TxtTotal);

  TextAttr := AttrAnt;
end;

procedure DibujarAyuda;
var
  AttrAnt: Byte;
begin
  AttrAnt := TextAttr;
  GotoXY(3, 23);
  TextBackground(Black);
  TextColor(DarkGray);
  Write(RellenarDer(
    '[+/-] Cant.  [Tab] Editar cant.  [F2] Catalogo  [F9] Cobrar  [Esc] Salir',
    75));
  TextAttr := AttrAnt;
end;

procedure DibujarPantalla;
begin
  TextBackground(Black);
  TextColor(LightGray);
  Scr.DibujarMarco;
  FldCodigo.Dibujar;
  FldCant.Dibujar;
  BtnCobrar.Dibujar;
  DibujarLineaEstado;
  TblTicket.Dibujar;
  DibujarTotales;
  DibujarAyuda;
end;

procedure LimpiarVenta;
begin
  CantItems := 0;
  UltimoItemIdx := 0;
  TblTicket.LimpiarFilas;
  FldCodigo.SetValor('');
  FldCodigo.SetEstado(EST_NORMAL);
  FldCant.SetValor('1');
  FldCant.SetEstado(EST_NORMAL);
  FldCant.SetHabilitado(False);
  LineaEstado := 'Escanee productos (F2 catalogo | Tarjeta due' + #164 + 'o ' +
    COD_CANCELAR_DUENO + ' cancela venta).';
  ColorEstado := LightGray;
end;

procedure AgregarProductoAVenta(IdxProd, Cant: Integer);
var
  IdxTicket, FilaNueva: Integer;
begin
  IdxTicket := BuscarEnTicket(Catalogo[IdxProd].Codigo);
  if IdxTicket > 0 then
  begin
    Items[IdxTicket].Cantidad := Items[IdxTicket].Cantidad + Cant;
    ActualizarFilaTabla(IdxTicket);
    TblTicket.SetFilaSeleccionada(IdxTicket);
    UltimoItemIdx := IdxTicket;
  end
  else
  begin
    if CantItems >= MAX_FILAS_TBL then
    begin
      MostrarAlerta('Limite de productos por venta alcanzado.', ALR_WARNING, 1800);
      Exit;
    end;
    Inc(CantItems);
    Items[CantItems].Codigo := Catalogo[IdxProd].Codigo;
    Items[CantItems].Nombre := Catalogo[IdxProd].Nombre;
    Items[CantItems].Cantidad := Cant;
    Items[CantItems].PrecioUnit := Catalogo[IdxProd].Precio;
    FilaNueva := TblTicket.AgregarFila;
    ActualizarFilaTabla(FilaNueva);
    TblTicket.SetFilaSeleccionada(FilaNueva);
    UltimoItemIdx := FilaNueva;
  end;

  FldCant.SetValor(IntAStr(Items[UltimoItemIdx].Cantidad));
  FldCant.Dibujar;
  TblTicket.Dibujar;

  LineaEstado := 'Agregado: ' + IntAStr(Cant) + ' x ' +
    Catalogo[IdxProd].Nombre + ' (Cant: ' +
    IntAStr(Items[UltimoItemIdx].Cantidad) + ')';
  ColorEstado := LightGreen;
  DibujarLineaEstado;
  DibujarTotales;
end;

procedure AjustarUltimoItem(Delta: Integer);
var
  NuevaCant: Integer;
begin
  if (UltimoItemIdx < 1) or (UltimoItemIdx > CantItems) then
  begin
    MostrarAlerta('Primero escanee un producto.', ALR_INFO, 1300);
    Exit;
  end;

  NuevaCant := Items[UltimoItemIdx].Cantidad + Delta;
  if NuevaCant < 1 then
  begin
    MostrarAlerta('Cantidad minima es 1. Para anular use tarjeta del due' + #164 + 'o.',
      ALR_WARNING, 1800);
    Exit;
  end;
  if NuevaCant > 999 then Exit;

  Items[UltimoItemIdx].Cantidad := NuevaCant;
  ActualizarFilaTabla(UltimoItemIdx);
  TblTicket.SetFilaSeleccionada(UltimoItemIdx);
  TblTicket.Dibujar;

  FldCant.SetValor(IntAStr(NuevaCant));
  FldCant.Dibujar;

  LineaEstado := Items[UltimoItemIdx].Nombre +
    ' -> Cantidad: ' + IntAStr(NuevaCant);
  ColorEstado := LightCyan;
  DibujarLineaEstado;
  DibujarTotales;
end;

procedure EditarCantidadUltimo;
var
  AccCant: Byte;
  CantIng, Err: Integer;
begin
  if (UltimoItemIdx < 1) or (UltimoItemIdx > CantItems) then
  begin
    MostrarAlerta('Primero escanee un producto.', ALR_INFO, 1300);
    Exit;
  end;

  LineaEstado := 'Editando cantidad de ' + Items[UltimoItemIdx].Nombre +
    ' (Enter confirma, +/- ajusta)';
  ColorEstado := Yellow;
  DibujarLineaEstado;

  FldCant.SetHabilitado(True);
  FldCant.SetValor(IntAStr(Items[UltimoItemIdx].Cantidad));
  FldCant.SetEstado(EST_NORMAL);
  FldCant.Dibujar;

  repeat
    AccCant := FldCant.EditarKiosk;
    case AccCant of
      ACC_ESC:
        begin
          FldCant.SetValor(IntAStr(Items[UltimoItemIdx].Cantidad));
          Break;
        end;

      ACC_ENTER:
        begin
          Val(FldCant.GetValor, CantIng, Err);
          if (Err <> 0) or (CantIng < 1) then
          begin
            MostrarAlerta('La cantidad debe ser mayor a 0.', ALR_WARNING, 1400);
            FldCant.SetValor(IntAStr(Items[UltimoItemIdx].Cantidad));
            FldCant.Dibujar;
          end
          else
          begin
            Items[UltimoItemIdx].Cantidad := CantIng;
            ActualizarFilaTabla(UltimoItemIdx);
            TblTicket.SetFilaSeleccionada(UltimoItemIdx);
            TblTicket.Dibujar;
            LineaEstado := Items[UltimoItemIdx].Nombre +
              ' -> Cantidad: ' + IntAStr(CantIng);
            ColorEstado := LightCyan;
            DibujarLineaEstado;
            DibujarTotales;
            Break;
          end;
        end;
    end;
  until False;

  FldCant.SetHabilitado(False);
  FldCant.Dibujar;
end;

procedure CancelarConTarjetaDueno;
begin
  if CantItems = 0 then
  begin
    MostrarAlerta('No hay ninguna venta activa para cancelar.', ALR_INFO, 1500);
    Exit;
  end;

  LimpiarVenta;
  DibujarPantalla;
  MostrarAlerta('Venta cancelada con tarjeta del due' + #164 + 'o.', ALR_WARNING, 2000);
end;

procedure MostrarCatalogo;
var
  Cartel: TCartelBoton;
  Lista: string;
  I: Integer;
  PrecioS: string;
begin
  Lista := '';
  for I := 1 to MAX_PRODUCTOS do
  begin
    Str(Catalogo[I].Precio:0:0, PrecioS);
    if I > 1 then Lista := Lista + #10;
    Lista := Lista + Catalogo[I].Codigo + ' ' +
      RellenarDer(Catalogo[I].Nombre, 16) + '$' + RellenarIzq(PrecioS, 4);
  end;
  Lista := Lista + #10 + COD_CANCELAR_DUENO + ' TARJETA DUE' + #165 + 'O (Anular)';

  Cartel.Init('CATALOGO DE PRODUCTOS', Lista);
  Cartel.SetAncho(33);
  Cartel.SetTextoBoton('Cerrar');
  Cartel.Ejecutar;
  Cartel.Done;
end;

procedure EjecutarCobro;
var
  Modal: TModalCobro;
  Total: Real;
  VueltoFinal: Real;
begin
  if CantItems = 0 then
  begin
    MostrarAlerta('No hay productos para cobrar.', ALR_WARNING, 1600);
    Exit;
  end;

  Total := CalcularTotalVenta;
  Modal.Init(Total);
  if Modal.Ejecutar then
  begin
    VueltoFinal := Modal.Vuelto;
    Modal.Done;
    LimpiarVenta;
    DibujarPantalla;
    MostrarAlerta('Venta cobrada! Vuelto: ' + FormatearPrecio(VueltoFinal),
      ALR_SUCCESS, 2500);
  end
  else
  begin
    Modal.Done;
    DibujarPantalla;
  end;
end;

{ ======================== Programa Principal ======================== }

var
  Salir: Boolean;
  AccCod: Byte;
  CodBuscado: string;
  IdxProd: Integer;

begin
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;

  InicializarCatalogo;

  Scr.Init(1, 1, 80, 24, 'KIOSKO - PUNTO DE VENTA');

  FldCodigo.Init(3, 3, 22, 'Codigo de barras:', False);
  FldCodigo.SetPlaceholder('Escanear...');

  FldCant.Init(30, 3, 8, 'Ult. cant (+/-):', True);
  FldCant.SetHabilitado(False);

  BtnCobrar.Init(63, 4, 'F9 Cobrar', BTN_SUCCESS);

  TblTicket.Init(3, 6, 10);
  TblTicket.SetAncho(76);
  TblTicket.AgregarColumna('Codigo', 12);
  TblTicket.AgregarColumna('Producto', 28);
  TblTicket.AgregarColumna('Cant', 6);
  TblTicket.AgregarColumna('P.Unit', 12);
  TblTicket.AgregarColumna('Subtotal', 12);

  LimpiarVenta;
  DibujarPantalla;

  Salir := False;
  repeat
    FldCodigo.SetEstado(EST_NORMAL);
    AccCod := FldCodigo.EditarKiosk;

    case AccCod of
      ACC_CATALOGO:
        MostrarCatalogo;

      ACC_COBRAR:
        EjecutarCobro;

      ACC_MAS:
        AjustarUltimoItem(1);

      ACC_MENOS:
        AjustarUltimoItem(-1);

      ACC_CANTIDAD:
        EditarCantidadUltimo;

      ACC_ESC:
        if CantItems = 0 then
          Salir := True
        else
          MostrarAlerta(
            'Venta en curso: cobre (F9) o escanee tarjeta del due' + #164 + 'o.',
            ALR_WARNING, 2200);

      ACC_ENTER:
        begin
          CodBuscado := LimpiarEspacios(FldCodigo.GetValor);
          FldCodigo.SetValor('');
          FldCodigo.Dibujar;

          if CodBuscado = '' then
          begin
            LineaEstado := 'Escanee un producto o presione F2 para ver catalogo.';
            ColorEstado := Yellow;
            DibujarLineaEstado;
          end
          else if CodBuscado = COD_CANCELAR_DUENO then
            CancelarConTarjetaDueno
          else
          begin
            IdxProd := BuscarEnCatalogo(CodBuscado);
            if IdxProd = 0 then
            begin
              MostrarAlerta('Producto no encontrado: ' + CodBuscado,
                ALR_DANGER, 1500);
            end
            else
              AgregarProductoAVenta(IdxProd, 1);
          end;
        end;
    end;
  until Salir;

  TblTicket.Done;
  BtnCobrar.Done;
  FldCant.Done;
  FldCodigo.Done;
  Scr.Done;

  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;
end.
