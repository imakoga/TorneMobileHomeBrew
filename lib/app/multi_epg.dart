import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/core.dart';
import 'bs_epg_providers.dart';
import 'cs_epg_providers.dart';
import 'providers.dart';
import 'state.dart';

class MultiEpgSnapshot {
  const MultiEpgSnapshot({
    required this.guide,
    required this.sources,
    required this.loading,
    required this.errors,
    required this.loadedCount,
  });

  final EpgGuide guide;
  final Map<EpgServiceGuide, List<RegisteredNasne>> sources;
  final List<RegisteredNasne> loading;
  final Map<RegisteredNasne, Object> errors;
  final int loadedCount;
}

bool _sameEvent(EpgEvent a, EpgEvent b) {
  if (a.eventId != b.eventId ||
      a.start != b.start ||
      a.duration != b.duration ||
      a.title != b.title ||
      a.shortText != b.shortText ||
      a.description != b.description ||
      a.cast != b.cast ||
      a.extendedText != b.extendedText ||
      a.genreLevel1 != b.genreLevel1 ||
      a.genreLevel2 != b.genreLevel2 ||
      a.extendedItems.length != b.extendedItems.length) {
    return false;
  }
  for (var i = 0; i < a.extendedItems.length; i++) {
    if (a.extendedItems[i].label != b.extendedItems[i].label ||
        a.extendedItems[i].value != b.extendedItems[i].value) {
      return false;
    }
  }
  return true;
}

bool _sameService(EpgServiceGuide a, EpgServiceGuide b) {
  final x = a.channel;
  final y = b.channel;
  if (x.broadcastingType != y.broadcastingType ||
      x.networkId != y.networkId ||
      x.transportStreamId != y.transportStreamId ||
      x.serviceId != y.serviceId ||
      x.serviceType != y.serviceType ||
      x.channelNumber != y.channelNumber ||
      x.branchNumber != y.branchNumber ||
      x.serviceName != y.serviceName ||
      x.serviceProviderName != y.serviceProviderName ||
      x.freqChannelNo != y.freqChannelNo ||
      x.tp != y.tp ||
      x.remoteControlKeyId != y.remoteControlKeyId ||
      x.contract != y.contract ||
      a.events.length != b.events.length) {
    return false;
  }
  for (var i = 0; i < a.events.length; i++) {
    if (!_sameEvent(a.events[i], b.events[i])) return false;
  }
  return true;
}

final multiEpgProvider = Provider.family<MultiEpgSnapshot, int>((ref, band) {
  final registrations = ref.watch(registrationsProvider).value ?? const [];
  final selected = ref.watch(selectedRegistrationProvider);
  final ordered = [
    ?selected,
    for (final reg in registrations)
      if (reg.host != selected?.host) reg,
  ];
  final services = <EpgServiceGuide>[];
  final sources = HashMap<EpgServiceGuide, List<RegisteredNasne>>.identity();
  final loading = <RegisteredNasne>[];
  final errors = <RegisteredNasne, Object>{};
  var loadedCount = 0;
  for (final reg in ordered) {
    final result = switch (band) {
      bsBroadcastingType => ref.watch(bsEpgGuideProvider(reg)),
      csBroadcastingType => ref.watch(csEpgGuideProvider(reg)),
      _ => ref.watch(epgGuideProvider(reg)),
    };
    if (result.isLoading) loading.add(reg);
    if (result.hasError) errors[reg] = result.error!;
    final guide = result.value;
    if (guide == null) continue;
    loadedCount++;
    for (final incoming in guide.services) {
      EpgServiceGuide? matching;
      for (final existing in services) {
        if (_sameService(existing, incoming)) {
          matching = existing;
          break;
        }
      }
      if (matching == null) {
        matching = EpgServiceGuide(
          channel: incoming.channel,
          events: incoming.events,
        );
        services.add(matching);
        sources[matching] = [];
      }
      sources[matching]!.add(reg);
    }
  }
  ref.watch(diagLogProvider)(
    DiagCategory.multiNasne,
    'guide: band=$band devices=${ordered.length} '
    'loading=${loading.length} errors=${errors.length} services=${services.length}',
  );
  return MultiEpgSnapshot(
    guide: EpgGuide(
      broadcastingType: band,
      services: List.unmodifiable(services),
    ),
    sources: Map.unmodifiable({
      for (final entry in sources.entries)
        entry.key: List<RegisteredNasne>.unmodifiable(entry.value),
    }),
    loading: List.unmodifiable(loading),
    errors: Map.unmodifiable(errors),
    loadedCount: loadedCount,
  );
});
