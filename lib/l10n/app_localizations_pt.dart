// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Tartaruga do Tempo';

  @override
  String get home => 'Início';

  @override
  String get goals => 'Metas';

  @override
  String get schedule => 'Agenda';

  @override
  String get stats => 'Estatísticas';

  @override
  String get settings => 'Configurações';

  @override
  String get dailyScreenTime => 'Tempo de Tela Diário';

  @override
  String get createCustomGoal => 'Criar uma Meta Personalizada';

  @override
  String get goalName => 'Nome da Meta';

  @override
  String get setTimeLimit => 'Definir Limite de Tempo';

  @override
  String get selectApps => 'Selecionar Aplicativos';

  @override
  String get suggestions =>
      'Sugestões: Redes Sociais, Jogos, Entretenimento, Compras, Notícias e Leitura, Encontros';

  @override
  String get cancel => 'Cancelar';

  @override
  String get addGoal => 'Adicionar Meta';

  @override
  String selected(int count) {
    return '$count selecionado';
  }

  @override
  String get notifications =>
      'Notificações - para alertas de sessão (opcional)';

  @override
  String get enableNotifications => 'Ativar Notificações';

  @override
  String get notificationsSubtitle =>
      'Receba lembretes e mensagens motivacionais';

  @override
  String get appearance => 'Aparência';

  @override
  String get language => 'Idioma';

  @override
  String get goalNotifications => 'Notificações de Metas';

  @override
  String get approachingLimitNotification => 'Notificação de Limite Próximo';

  @override
  String get approachingLimitSubtitle =>
      'Notificar quando você estiver prestes a atingir uma meta';

  @override
  String get threshold => 'Limiar';

  @override
  String get workMode => 'Modo Trabalho';

  @override
  String get enableWorkMode => 'Ativar Modo Trabalho';

  @override
  String get workModeSubtitle =>
      'Rastrear automaticamente as horas de trabalho';

  @override
  String get workHours => 'Horas de Trabalho';

  @override
  String get account => 'Conta';

  @override
  String get profile => 'Perfil';

  @override
  String get privacy => 'Privacidade';

  @override
  String get helpSupport => 'Ajuda e Suporte';

  @override
  String get about => 'Sobre';

  @override
  String get logout => 'Sair';

  @override
  String streak(int days) {
    return 'Sequência: $days dias';
  }

  @override
  String get dailyScreenTimeAverage => 'Média Diária de Tempo de Tela';

  @override
  String get frequentlyUsedApps => 'Aplicativos Mais Usados';

  @override
  String get weeklyOverview => 'Visão Geral Semanal';

  @override
  String get milestones => 'Marcos';

  @override
  String get noMilestonesYet => 'Ainda não há marcos. Continue assim!';

  @override
  String get loading => 'Carregando...';

  @override
  String get error => 'Erro';

  @override
  String get noDataAvailable => 'Nenhum dado disponível';

  @override
  String upFromLastWeek(String percent) {
    return 'Aumentou $percent% em relação à semana passada';
  }

  @override
  String downFromLastWeek(String percent) {
    return 'Diminuiu $percent% em relação à semana passada';
  }

  @override
  String get instantFocus => 'Foco Instantâneo';

  @override
  String get instantFocusSubtitle =>
      'Defina um temporizador rápido e bloqueie aplicativos distrativos.';

  @override
  String get activeSchedule => 'Agenda Ativa';

  @override
  String get noSchedulesYet => 'Ainda não há agendas.';

  @override
  String get timeRemaining => 'Tempo Restante';

  @override
  String get errorLoadingUsage => 'Erro ao carregar uso: ';

  @override
  String get noUsageDataAvailable => 'Nenhum dado de uso disponível.';

  @override
  String get enableScreenTimeTracking => 'Ativar Rastreamento de Tempo de Tela';

  @override
  String get todaysUsage => 'Uso de Hoje';

  @override
  String get socialMedia => 'Redes Sociais';

  @override
  String get entertainment => 'Entretenimento';

  @override
  String get productivity => 'Produtividade';

  @override
  String get gaming => 'Jogos';

  @override
  String get other => 'Outros';

  @override
  String get social => 'Social';

  @override
  String get games => 'Jogos';

  @override
  String get browsing => 'Navegação';

  @override
  String get communication => 'Comunicação';

  @override
  String get noActiveSchedule => 'Nenhuma agenda ativa';

  @override
  String get manage => 'Gerenciar';

  @override
  String get viewSchedule => 'Ver Agenda';

  @override
  String get stopBlocking => 'Parar Bloqueio';

  @override
  String get focusModeActive => 'Modo Foco Ativo';

  @override
  String get yourPrivacyIsProtected => 'Sua Privacidade Está Protegida';

  @override
  String get privacyDescription =>
      'Todos os seus dados ficam no seu dispositivo. Nada é enviado para a internet, serviços em nuvem, ou compartilhado com terceiros.';

  @override
  String get whatWeStoreLocally => 'O que armazenamos localmente:';

  @override
  String get appUsageForScreenTime =>
      'Uso de aplicativos para cálculos de tempo de tela';

  @override
  String get yourSchedulesAndGoals => 'Seus horários e metas';

  @override
  String get appPreferencesAndSettings =>
      'Preferências e configurações do aplicativo';

  @override
  String get permissionsWeUse => 'Permissões que usamos:';

  @override
  String get accessibilityService =>
      'Serviço de Acessibilidade - para bloquear aplicativos durante o foco';

  @override
  String get usageStats =>
      'Estatísticas de Uso - para rastrear seu tempo de tela';

  @override
  String get youHaveCompleteControl =>
      'Você tem controle total - delete todos os dados a qualquer momento ou desinstale para remover tudo permanentemente.';
}
