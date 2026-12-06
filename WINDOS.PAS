program WinDOS;

uses Crt, Dialog, Button, Field, Select, TextArea, CheckBox, Radio, Alert,
  BtnGroup, Tab, Progress, Table, Form;

var
  TabBar: TTab;
  FrmDatos: TForm;
  FldNombre, FldEdad, FldFecha: TField;
  SelRol: TSelect;
  TaNotas: TTextArea;
  ChkTerminos: TCheckBox;
  RadTurno: TRadio;
  BtnGuardar: TButton;
  TblUsuarios: TTable;
  Paginador: TButtonGroup;
  PrgCarga: TProgress;
  AlrEstado: TAlert;
  BtnIdx, FilaSel, IdxPag, I: Integer;
  Salir: Boolean;

procedure LimpiarAreaTab;
var
  Y: Integer;
begin
  TextBackground(Black);
  TextColor(LightGray);
  for Y := TabBar.YContenido to 24 do
  begin
    GotoXY(1, Y);
    ClrEol;
  end;
end;

procedure MostrarTabFormulario;
begin
  LimpiarAreaTab;
  FrmDatos.DibujarTodos;

  repeat
    BtnIdx := FrmDatos.Ejecutar;
    if BtnIdx > 0 then
    begin
      if FrmDatos.ValidarTodos then
      begin
        AlrEstado.Init('Guardado con exito!', ALR_SUCCESS);
        AlrEstado.Mostrar(2000);
        AlrEstado.Done;
        Break;
      end
      else
      begin
        AlrEstado.Init('Error: revisa los campos en rojo.', ALR_DANGER);
        AlrEstado.Mostrar(2000);
        AlrEstado.Done;
        FrmDatos.SetIndiceActual(1);
      end;
    end;
  until BtnIdx = 0;
end;

procedure MostrarTabListado;
begin
  LimpiarAreaTab;
  TblUsuarios.Dibujar;
  Paginador.Dibujar;

  FilaSel := TblUsuarios.Ejecutar;
  if FilaSel > 0 then
  begin
    AlrEstado.Init('Elegiste: ' + TblUsuarios.GetCelda(FilaSel, 2), ALR_INFO);
    AlrEstado.Mostrar(1800);
    AlrEstado.Done;
  end;

  IdxPag := Paginador.Ejecutar;
  if IdxPag > 0 then
  begin
    AlrEstado.Init('Pagina: ' + Paginador.GetTexto(IdxPag), ALR_PRIMARY);
    AlrEstado.Mostrar(1500);
    AlrEstado.Done;
  end;
end;

procedure MostrarTabProgreso;
begin
  LimpiarAreaTab;
  PrgCarga.SetValor(0);
  PrgCarga.Dibujar;

  for I := 1 to 10 do
  begin
    Delay(150);
    PrgCarga.Incrementar(10);
    PrgCarga.Dibujar;
  end;

  AlrEstado.Init('Proceso completado al 100%!', ALR_SUCCESS);
  AlrEstado.Mostrar(2000);
  AlrEstado.Done;
end;

begin
  TextBackground(Black);
  TextColor(LightGray);
  ClrScr;

  TabBar.Init(2, 1);
  TabBar.SetAncho(76);
  TabBar.AgregarTab('Formulario');
  TabBar.AgregarTab('Listado');
  TabBar.AgregarTab('Progreso');

  { Inicializar controles del formulario }
  FldNombre.Init(3, 5, 22, 'Nombre:');
  FldNombre.SetPlaceholder('Tu nombre...');

  FldEdad.Init(3, 8, 10, 'Edad:');
  FldEdad.SetTipo(FLD_NUMERO);
  FldEdad.SetPlaceholder('Ej: 25');

  FldFecha.Init(3, 11, 12, 'Fecha:');
  FldFecha.SetTipo(FLD_FECHA);
  FldFecha.SetPlaceholder('DD/MM/AAAA');

  SelRol.Init(3, 14, 20, 'Rol:');
  SelRol.AgregarOpcion('Administrador');
  SelRol.AgregarOpcion('Operador');
  SelRol.AgregarOpcion('Invitado');

  TaNotas.Init(32, 5, 36, 4, 'Notas (Tab/F2 para salir):');
  TaNotas.SetPlaceholder('Escribi varias lineas...');

  ChkTerminos.Init(32, 12, 'Acepto los terminos');

  RadTurno.Init(32, 14, 'Turno:');
  RadTurno.AgregarOpcion('Manana');
  RadTurno.AgregarOpcion('Tarde');
  RadTurno.AgregarOpcion('Noche');

  BtnGuardar.Init(3, 18, 'Guardar', BTN_SUCCESS);

  FrmDatos.Init;
  FrmDatos.AgregarField(FldNombre);
  FrmDatos.AgregarField(FldEdad);
  FrmDatos.AgregarField(FldFecha);
  FrmDatos.AgregarSelect(SelRol);
  FrmDatos.AgregarTextArea(TaNotas);
  FrmDatos.AgregarCheckBox(ChkTerminos);
  FrmDatos.AgregarRadio(RadTurno);
  FrmDatos.AgregarButton(BtnGuardar);

  { Inicializar tabla + paginador }
  TblUsuarios.Init(2, 5, 13);
  TblUsuarios.SetAncho(76);
  TblUsuarios.AgregarColumna('ID', 4);
  TblUsuarios.AgregarColumna('Nombre', 20);
  TblUsuarios.AgregarColumna('Rol', 16);
  TblUsuarios.AgregarColumna('Estado', 10);

  TblUsuarios.AgregarFila;
  TblUsuarios.SetCelda(1, 1, '01');
  TblUsuarios.SetCelda(1, 2, 'Alejandro');
  TblUsuarios.SetCelda(1, 3, 'Administrador');
  TblUsuarios.SetCelda(1, 4, 'Activo');

  TblUsuarios.AgregarFila;
  TblUsuarios.SetCelda(2, 1, '02');
  TblUsuarios.SetCelda(2, 2, 'Lucia');
  TblUsuarios.SetCelda(2, 3, 'Operador');
  TblUsuarios.SetCelda(2, 4, 'Activo');

  TblUsuarios.AgregarFila;
  TblUsuarios.SetCelda(3, 1, '03');
  TblUsuarios.SetCelda(3, 2, 'Mateo');
  TblUsuarios.SetCelda(3, 3, 'Invitado');
  TblUsuarios.SetCelda(3, 4, 'Pausa');

  Paginador.Init(2, 23, BG_PRIMARY);
  Paginador.AgregarBoton('<');
  Paginador.AgregarBoton('1');
  Paginador.AgregarBoton('2');
  Paginador.AgregarBoton('3');
  Paginador.AgregarBoton('>');
  Paginador.SetHabilitado(1, False);
  Paginador.SetSoloActivo(2);

  { Inicializar barra de progreso }
  PrgCarga.Init(3, 6, 40, 100, PRG_SUCCESS);
  PrgCarga.SetEtiqueta('Procesando datos...');

  Salir := False;
  repeat
    TabBar.Dibujar;
    case TabBar.Ejecutar of
      0: Salir := True;
      1: MostrarTabFormulario;
      2: MostrarTabListado;
      3: MostrarTabProgreso;
    end;
  until Salir;

  FrmDatos.Done;
  FldNombre.Done;
  FldEdad.Done;
  FldFecha.Done;
  SelRol.Done;
  TaNotas.Done;
  ChkTerminos.Done;
  RadTurno.Done;
  BtnGuardar.Done;
  TblUsuarios.Done;
  Paginador.Done;
  PrgCarga.Done;
  TabBar.Done;
end.
