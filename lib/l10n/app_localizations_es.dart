// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Tortuga del Tiempo';

  @override
  String get home => 'Inicio';

  @override
  String get goals => 'Metas';

  @override
  String get schedule => 'Horario';

  @override
  String get stats => 'Estadísticas';

  @override
  String get settings => 'Configuración';

  @override
  String get dailyScreenTime => 'Tiempo de Pantalla Diario';

  @override
  String get createCustomGoal => 'Crear una Meta Personalizada';

  @override
  String get goalName => 'Nombre de la Meta';

  @override
  String get setTimeLimit => 'Establecer Límite de Tiempo';

  @override
  String get selectApps => 'Seleccionar Aplicaciones';

  @override
  String get suggestions =>
      'Sugerencias: Redes Sociales, Juegos, Entretenimiento, Compras, Noticias y Lectura, Citas';

  @override
  String get cancel => 'Cancelar';

  @override
  String get addGoal => 'Agregar Meta';

  @override
  String selected(int count) {
    return '$count seleccionado';
  }

  @override
  String get notifications =>
      'Notificaciones - para alertas de sesión (opcional)';

  @override
  String get enableNotifications => 'Habilitar Notificaciones';

  @override
  String get notificationsSubtitle =>
      'Recibe recordatorios y mensajes motivacionales';

  @override
  String get appearance => 'Apariencia';

  @override
  String get language => 'Idioma';

  @override
  String get goalNotifications => 'Notificaciones de Metas';

  @override
  String get approachingLimitNotification => 'Notificación de Límite Cercano';

  @override
  String get approachingLimitSubtitle =>
      'Notificar cuando estés por alcanzar una meta';

  @override
  String get threshold => 'Umbral';

  @override
  String get workMode => 'Modo Trabajo';

  @override
  String get enableWorkMode => 'Habilitar Modo Trabajo';

  @override
  String get workModeSubtitle =>
      'Rastrear automáticamente las horas de trabajo';

  @override
  String get workHours => 'Horas de Trabajo';

  @override
  String get account => 'Cuenta';

  @override
  String get profile => 'Perfil';

  @override
  String get privacy => 'Privacidad';

  @override
  String get helpSupport => 'Ayuda y Soporte';

  @override
  String get about => 'Acerca de';

  @override
  String get logout => 'Cerrar Sesión';

  @override
  String streak(int days) {
    return 'Racha: $days días';
  }

  @override
  String get dailyScreenTimeAverage => 'Promedio Diario';

  @override
  String get frequentlyUsedApps => 'Aplicaciones Más Usadas';

  @override
  String get weeklyOverview => 'Resumen Semanal';

  @override
  String get milestones => 'Logros';

  @override
  String get noMilestonesYet => 'Aún no hay logros. ¡Sigue adelante!';

  @override
  String get loading => 'Cargando...';

  @override
  String get error => 'Error';

  @override
  String get noDataAvailable => 'No hay datos disponibles';

  @override
  String upFromLastWeek(String percent) {
    return 'Subió $percent% desde la semana pasada';
  }

  @override
  String downFromLastWeek(String percent) {
    return 'Bajó $percent% desde la semana pasada';
  }

  @override
  String get instantFocus => 'Enfoque Instantáneo';

  @override
  String get instantFocusSubtitle =>
      'Establece un temporizador rápido y bloquea aplicaciones distractoras.';

  @override
  String get activeSchedule => 'Horario Activo';

  @override
  String get noSchedulesYet => 'Aún no hay horarios.';

  @override
  String get timeRemaining => 'Tiempo Restante';

  @override
  String get errorLoadingUsage => 'Error al cargar uso: ';

  @override
  String get noUsageDataAvailable => 'No hay datos de uso disponibles.';

  @override
  String get enableScreenTimeTracking =>
      'Habilitar Seguimiento de Tiempo de Pantalla';

  @override
  String get todaysUsage => 'Uso de Hoy';

  @override
  String get socialMedia => 'Redes Sociales';

  @override
  String get entertainment => 'Entretenimiento';

  @override
  String get productivity => 'Productividad';

  @override
  String get gaming => 'Juegos';

  @override
  String get other => 'Otros';

  @override
  String get social => 'Social';

  @override
  String get games => 'Juegos';

  @override
  String get browsing => 'Navegación';

  @override
  String get communication => 'Comunicación';

  @override
  String get noActiveSchedule => 'No hay horario activo';

  @override
  String get manage => 'Gestionar';

  @override
  String get viewSchedule => 'Ver Horario';

  @override
  String get stopBlocking => 'Dejar de Bloquear';

  @override
  String get focusModeActive => 'Modo Enfoque Activo';

  @override
  String get yourPrivacyIsProtected => 'Tu Privacidad Está Protegida';

  @override
  String get privacyDescription =>
      'Todos tus datos permanecen en tu dispositivo. Nada se sube a internet, servicios en la nube, o se comparte con terceros.';

  @override
  String get whatWeStoreLocally => 'Lo que almacenamos localmente:';

  @override
  String get appUsageForScreenTime =>
      'Uso de aplicaciones para cálculos de tiempo de pantalla';

  @override
  String get yourSchedulesAndGoals => 'Tus horarios y metas';

  @override
  String get appPreferencesAndSettings =>
      'Preferencias y configuraciones de la aplicación';

  @override
  String get permissionsWeUse => 'Permisos que usamos:';

  @override
  String get accessibilityService =>
      'Servicio de Accesibilidad - para bloquear aplicaciones durante el enfoque';

  @override
  String get usageStats =>
      'Estadísticas de Uso - para rastrear tu tiempo de pantalla';

  @override
  String get youHaveCompleteControl =>
      'Tienes control completo - elimina todos los datos en cualquier momento o desinstala para eliminar todo permanentemente.';
}
