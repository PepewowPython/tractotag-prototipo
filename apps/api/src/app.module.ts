import { Controller, Get, Module, ServiceUnavailableException } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import { AuthController } from './auth/auth.controller';
import { PaginaBorrarController } from './auth/pagina-borrar.controller';
import { AuthService } from './auth/auth.service';
import { JwtGuard } from './auth/jwt.guard';
import { Publico } from './auth/sesion';
import { ErroresFilter } from './comun/errores.filter';
import { CONFIG, Config, leerConfig } from './config';
import { CorreoService } from './correo/correo.service';
import { DbService } from './db/db.service';
import { ConectorService } from './conector/conector.service';
import { McpController } from './conector/mcp.controller';
import { PermisoController } from './conector/permiso.controller';
import { CuentaController } from './cuenta/cuenta.controller';
import { EmpresaController } from './empresa/empresa.controller';
import { SyncController } from './sync/sync.controller';
import { TareasController } from './mantenimiento/tareas.controller';
import { VehiculosController } from './vehiculos/vehiculos.controller';
import { PiezasController } from './piezas/piezas.controller';
import { CatalogoController } from './catalogo/catalogo.controller';
import { PaginasLegalesController } from './legal/paginas.controller';
import { UsuariosController } from './usuarios/usuarios.controller';
import { AlmacenService } from './archivos/almacen.service';
import { ArchivosController } from './archivos/archivos.controller';
import { FotosController } from './archivos/fotos.controller';
import { HistorialController } from './historial/historial.controller';
import { BitacoraController } from './historial/bitacora.controller';
import { ReportesController } from './reportes/reportes.controller';
import { ReportesService } from './reportes/reportes.service';
import { DispositivosController } from './dispositivos/dispositivos.controller';
import { ExternoController, TrabajosExternosController } from './externos/externos.controller';

const config: Config = leerConfig();

@Controller('health')
class HealthController {
  constructor(private readonly db: DbService) {}

  @Publico()
  @Get()
  async estado() {
    try {
      await this.db.sinSesion('SELECT 1');
    } catch {
      throw new ServiceUnavailableException('Sin conexión a la base de datos');
    }
    return { estado: 'ok', servicio: 'tractotag-api', version: process.env.npm_package_version ?? '0.3.0' };
  }
}

@Module({
  imports: [JwtModule.register({ secret: config.jwtSecret, signOptions: { algorithm: 'HS256' }, verifyOptions: { algorithms: ['HS256'] } })],
  controllers: [HealthController, AuthController, PaginaBorrarController, PaginasLegalesController, SyncController, TareasController, VehiculosController, PiezasController, CatalogoController,
    UsuariosController, ArchivosController, FotosController, HistorialController, BitacoraController, ReportesController, DispositivosController, EmpresaController, CuentaController, PermisoController, McpController,
    TrabajosExternosController, ExternoController],
  providers: [
    { provide: CONFIG, useValue: config },
    DbService,
    CorreoService,
    AuthService,
    ConectorService,
    AlmacenService,
    ReportesService,
    { provide: APP_GUARD, useClass: JwtGuard },
    { provide: APP_FILTER, useClass: ErroresFilter },
  ],
})
export class AppModule {}
