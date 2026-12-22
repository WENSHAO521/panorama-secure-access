import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/launch.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/beta_program.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/hotkey.dart';
import 'package:fl_clash/views/network_diagnosis.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/dns.dart';
import 'config/mitm.dart';
import 'config/network.dart';
import 'config/tailscale.dart';
import 'developer.dart';
import 'disclaimer.dart';
import 'theme.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
  Widget _buildNavigationMenuItem(NavigationItem navigationItem) {
    return ListItem.open(
      leading: GlyphIcon(navigationItem.glyph),
      title: Text(navigationItem.label.label),
      builder: navigationItem.builder,
      forceFull: navigationItem.modes.contains(NavigationItemMode.moreFull),
    );
  }

  Widget _getOtherList(bool enableDeveloperMode) {
    return generateSection(
      title: context.appLocalizations.other,
      items: [
        const _DisclaimerItem(),
        if (enableDeveloperMode) const _DeveloperItem(),
        const _BetaProgramItem(),
        const _InfoItem(),
        if (appUninstall?.kind != null) const _UninstallItem(),
      ],
    );
  }

  Widget _getCoreList() {
    return generateSection(
      title: context.appLocalizations.coreGroup,
      items: [
        const _NetworkItem(),
        const _DnsItem(),
        if (system.isAndroid) const _AccessItem(),
        const TailscaleEntry(),
      ],
    );
  }

  Widget _getSettingList() {
    return generateSection(
      title: context.appLocalizations.settings,
      items: [
        const _LocaleItem(),
        const _ThemeItem(),
        if (system.isDesktop) const _HotkeyItem(),
        const NetworkDiagnosisItem(),
        const _BackupItem(),
        const _GeneralItem(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final developerMode = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    final navigation = ref
        .watch(moreToolsSelectorStateProvider)
        .navigationItems;
    final items = [
      if (navigation.isNotEmpty)
        generateSection(items: navigation.map(_buildNavigationMenuItem)),
      _getCoreList(),
      if (mitmFeature) const MitmSection(),
      _getSettingList(),
      _getOtherList(developerMode),
    ];
    return Scaffold(
      title: context.appLocalizations.tools,
      isLoading: ref.watch(loadingProvider(LoadingTag.mitm)),
      body: Builder(
        builder: (context) => SectionsView.builder(
          key: toolsStoreKey,
          itemCount: items.length,
          itemBuilder: (_, index) => items[index],
          bottom: 20,
        ),
      ),
    );
  }
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) return context.appLocalizations.defaultText;
    return locale.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const GlyphIcon(AppGlyphs.language),
      title: Text(context.appLocalizations.language),
      options: [null, ...AppLocalizations.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale,
    );
  }
}

class _ThemeItem extends StatelessWidget {
  const _ThemeItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.paintbrush),
      title: Text(context.appLocalizations.theme),
      widget: const ThemeView(),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.cloudSync),
      title: Text(context.appLocalizations.backupAndRestore),
      widget: const BackupAndRestore(),
    );
  }
}

class _HotkeyItem extends StatelessWidget {
  const _HotkeyItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.keyboard),
      title: Text(context.appLocalizations.hotkeyManagement),
      widget: const HotKeyView(),
    );
  }
}

class _AccessItem extends StatelessWidget {
  const _AccessItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.appsList),
      title: Text(context.appLocalizations.accessControl),
      widget: const AccessView(),
    );
  }
}

class _GeneralItem extends StatelessWidget {
  const _GeneralItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.settings),
      title: Text(context.appLocalizations.general),
      widget: const GeneralView(),
    );
  }
}

class _NetworkItem extends StatelessWidget {
  const _NetworkItem();

  @override
  Widget build(BuildContext context) {
    final title = context.appLocalizations.network;
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.key),
      title: Text(title),
      widget: BaseScaffold(title: title, body: const NetworkListView()),
    );
  }
}

class _DnsItem extends StatelessWidget {
  const _DnsItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.dns),
      title: const Text('DNS'),
      widget: const DnsView(),
    );
  }
}

class _DisclaimerItem extends StatelessWidget {
  const _DisclaimerItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.gavel),
      title: Text(context.appLocalizations.disclaimer),
      widget: const DisclaimerView(),
    );
  }
}

class _BetaProgramItem extends ConsumerWidget {
  const _BetaProgramItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final joined = ref.watch(
      appSettingProvider.select((state) => state.betaUpdates),
    );
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.sparkle),
      title: Text(appLocalizations.betaProgram),
      subtitle: Text(
        joined
            ? appLocalizations.betaJoinedTip
            : appLocalizations.betaNotJoinedTip,
      ),
      widget: const BetaProgramView(),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.info),
      title: Text(context.appLocalizations.about),
      widget: const AboutView(),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.cpu),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}

class _UninstallItem extends ConsumerWidget {
  const _UninstallItem();

  Future<void> _uninstall(WidgetRef ref) async {
    final appLocalizations = currentAppLocalizations;
    final uninstall = appUninstall!;
    final confirmed = await dialogs.showMessage(
      title: appLocalizations.uninstallApp,
      message: TextSpan(
        text: uninstall.kind == AppInstallKind.ostree
            ? '${appLocalizations.uninstallConfirm}\n\n'
                  '${appLocalizations.uninstallRebootTip}'
            : appLocalizations.uninstallConfirm,
      ),
      confirmText: appLocalizations.uninstallApp,
      destructive: true,
    );
    if (confirmed != true) {
      return;
    }
    final deleteData = await dialogs.showMessage(
      title: appLocalizations.uninstallApp,
      message: TextSpan(text: appLocalizations.uninstallDeleteDataTip),
      confirmText: appLocalizations.delete,
      cancelText: appLocalizations.keep,
      destructive: true,
    );
    if (deleteData == null) {
      return;
    }
    // A macOS login item outlives the bundle and only the app can remove it.
    final launcher = autoLaunch;
    final launchedAtLogin = await launcher?.isEnable ?? false;
    if (launchedAtLogin) {
      await launcher!.disable();
    }
    final done = await uninstall.uninstall(deleteData: deleteData);
    if (!done) {
      if (launchedAtLogin) {
        await launcher!.enable();
      }
      await dialogs.showAlert(
        message: TextSpan(text: appLocalizations.uninstallFailed),
      );
      return;
    }
    await ref.read(systemActionProvider.notifier).handleExit(false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    return ListItem(
      leading: const GlyphIcon(AppGlyphs.delete),
      title: Text(appLocalizations.uninstallApp),
      subtitle: Text(appLocalizations.uninstallAppDesc),
      onTap: () => _uninstall(ref),
    );
  }
}
