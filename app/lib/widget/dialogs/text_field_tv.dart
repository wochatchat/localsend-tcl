import 'package:flutter/material.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/util/tv_input_diagnostic_log.dart';
import 'package:localsend_app/util/tv_input_helper.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

/// A normal [TextFormField] on mobile and desktop.
/// On Android TV it is a remote-friendly button with an optional phone handoff.
class TextFieldTv extends StatefulWidget {
  final String name;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onDelete;

  const TextFieldTv({
    required this.name,
    required this.controller,
    this.onChanged,
    this.onDelete,
  });

  @override
  State<TextFieldTv> createState() => _TextFieldTvState();
}

class _TextFieldTvState extends State<TextFieldTv> with Refena {
  Future<void> _requestFromPhone() async {
    final phones = ref
        .read(nearbyDevicesProvider)
        .allDevices
        .values
        .where((device) => device.deviceType == DeviceType.mobile && device.ip != null)
        .toList();
    await writeTvInputDiagnosticLog('tv_phone_candidates', fields: {'count': phones.length, 'hasSelectedDevice': phones.length == 1});
    if (!mounted || phones.isEmpty) {
      await writeTvInputDiagnosticLog('tv_request_rejected', fields: {'reason': 'no_phone_candidate'});
      return;
    }

    final phone = phones.length == 1
        ? phones.first
        : await showDialog<Device>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(t.sendTab.tvKeyboard.title),
              children: [
                for (final device in phones)
                  SimpleDialogOption(
                    onPressed: () => context.pop(device),
                    child: Text(device.alias, overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          );
    if (phone == null || !mounted) {
      await writeTvInputDiagnosticLog('tv_request_rejected', fields: {'reason': 'phone_selection_cancelled'});
      return;
    }

    await writeTvInputDiagnosticLog('tv_phone_selected', fields: {'phoneIp': phone.ip, 'phoneAlias': phone.alias});
    await requestPhoneKeyboard(
      ref: ref,
      phone: phone,
      fieldName: widget.name,
      initialText: widget.controller.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTv = ref.watch(tvProvider);

    if (isTv) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context).inputDecorationTheme.fillColor,
              shape: RoundedRectangleBorder(borderRadius: Theme.of(context).inputDecorationTheme.borderRadius),
              foregroundColor: Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: () async {
              await showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: Text(widget.name),
                    content: TextFormField(
                      controller: widget.controller,
                      textAlign: TextAlign.center,
                      onChanged: widget.onChanged,
                      autofocus: true,
                      onFieldSubmitted: (_) => context.pop(),
                    ),
                    actions: [
                      TextButton(onPressed: _requestFromPhone, child: Text(t.sendTab.tvKeyboard.title)),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        ),
                        onPressed: () => context.pop(),
                        child: Text(t.general.confirm),
                      ),
                    ],
                  );
                },
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(widget.controller.text, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ],
      );
    }

    return TextFormField(
      controller: widget.controller,
      textAlign: TextAlign.center,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        suffixIcon: widget.onDelete != null
            ? IconButton(
                icon: Icon(Icons.clear),
                onPressed: () => widget.onDelete?.call(),
              )
            : null,
      ),
    );
  }
}
