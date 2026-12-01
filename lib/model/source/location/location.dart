import 'dart:math';

import 'package:aves/geo/countries.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/location.dart';
import 'package:aves/model/filters/covered/location.dart';
import 'package:aves/model/metadata/address.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/analysis_controller.dart';
import 'package:aves/model/source/location/country.dart';
import 'package:aves/model/source/location/place.dart';
import 'package:aves/model/source/location/state.dart';
import 'package:aves/services/common/service_policy.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

mixin LocationMixin on CountryMixin, StateMixin, PlaceMixin {
  static const commitCountThreshold = 500;
  static const _stopCheckCountThreshold = 50;

  List<String> _sortedCountries = List.unmodifiable([]);
  List<String> _sortedStates = List.unmodifiable([]);
  List<String> _sortedPlaces = List.unmodifiable([]);

  List<String> get sortedCountries {
    final provider = summaries;
    if (provider != null) return provider.countries;
    return _sortedCountries;
  }

  set sortedCountries(List<String> value) => _sortedCountries = value;

  List<String> get sortedStates {
    final provider = summaries;
    if (provider != null) return provider.states;
    return _sortedStates;
  }

  set sortedStates(List<String> value) => _sortedStates = value;

  List<String> get sortedPlaces {
    final provider = summaries;
    if (provider != null) return provider.places;
    return _sortedPlaces;
  }

  set sortedPlaces(List<String> value) => _sortedPlaces = value;

  Future<void> loadAddresses({Set<int>? ids}) async {
    final saved = await (ids != null ? localMediaDb.loadAddressesById(ids) : localMediaDb.loadAddresses());
    saved.forEach((metadata) => getEntryById(metadata.id)?.addressDetails = metadata);
    invalidateEntries();
    onAddressMetadataChanged();
  }

  // returns whether some entries got processed
  Future<bool> locateEntries(AnalysisController controller, Set<AvesEntry> candidateEntries) async {
    var processed = await _locateCountries(controller, candidateEntries);
    processed |= await _locatePlaces(controller, candidateEntries);

    final unlocatedIds = candidateEntries.where((entry) => !entry.hasGps).map((entry) => entry.id).toSet();
    if (unlocatedIds.isNotEmpty) {
      await localMediaDb.removeIds(unlocatedIds, dataTypes: {EntryDataType.address});
      onAddressMetadataChanged();
    }
    return processed;
  }

  static bool locateCountriesTest(AvesEntry entry) => entry.hasGps && !entry.hasAddress;

  static bool locatePlacesTest(AvesEntry entry) => entry.hasGps && !entry.hasFineAddress;

  // quick reverse geocoding to find the countries, using an offline asset
  // returns whether some entries got processed
  Future<bool> _locateCountries(AnalysisController controller, Set<AvesEntry> candidateEntries) async {
    if (controller.isStopping) return false;

    final force = controller.force;
    candidateEntries = (force ? candidateEntries.where((entry) => entry.hasGps) : candidateEntries.where(locateCountriesTest)).toSet();
    if (candidateEntries.isEmpty) return false;

    state = SourceState.locatingCountries;
    var progressDone = 0;
    final progressTotal = candidateEntries.length;
    setProgress(done: progressDone, total: progressTotal);

    Future<void> commitPendingData(Set<AddressDetails> addresses) async {
      if (addresses.isEmpty) return;
      await localMediaDb.saveAddresses(Set.unmodifiable(addresses));
      onAddressMetadataChanged();
    }

    final countryCodeMap = await countryTopology.countryCodeMap(candidateEntries.map((entry) => entry.latLng!).toSet());
    final newAddresses = <AddressDetails>{};

    var stopCheckCount = 0;
    await Future.wait(
      candidateEntries.map((entry) async {
        await scanServicePolicy.call(() async {
          if (++stopCheckCount >= _stopCheckCountThreshold) {
            stopCheckCount = 0;
            if (controller.isStopping) return;
          }

          final position = entry.latLng;
          final countryCode = countryCodeMap.entries.firstWhereOrNull((kv) => kv.value.contains(position))?.key;
          entry.setCountry(countryCode);
          if (entry.hasAddress) {
            newAddresses.add(entry.addressDetails!);
            if (newAddresses.length >= commitCountThreshold) {
              final todo = Set.of(newAddresses);
              newAddresses.clear();
              await commitPendingData(todo);
            }
          }
          setProgress(done: ++progressDone, total: progressTotal);
        });
      }),
    );

    await commitPendingData(newAddresses);
    return true;
  }

  // full reverse geocoding, requiring geocoder and some connectivity
  // returns whether some entries got processed
  Future<bool> _locatePlaces(AnalysisController controller, Set<AvesEntry> candidateEntries) async {
    if (controller.isStopping) return false;
    if (!await availability.canLocatePlaces) return false;

    final force = controller.force;
    candidateEntries = (force ? candidateEntries.where((entry) => entry.hasGps) : candidateEntries.where(locatePlacesTest)).toSet();
    if (candidateEntries.isEmpty) return false;

    // geocoder calls take between 150ms and 250ms
    // approximation and caching can reduce geocoder usage
    // for example, for a set of 2932 entries:
    // - 2476 calls (84%) when approximating to 6 decimal places (~10cm - individual humans)
    // - 2433 calls (83%) when approximating to 5 decimal places (~1m - individual trees, houses)
    // - 2277 calls (78%) when approximating to 4 decimal places (~10m - individual street, large buildings)
    // - 1521 calls (52%) when approximating to 3 decimal places (~100m - neighborhood, street)
    // -  652 calls (22%) when approximating to 2 decimal places (~1km - town or village)
    // cf https://en.wikipedia.org/wiki/Decimal_degrees#Precision
    final latLngFactor = pow(10, 2);
    (int latitude, int longitude) approximateLatLng(AvesEntry entry) {
      // entry has coordinates
      final catalogMetadata = entry.catalogMetadata!;
      final lat = catalogMetadata.latitude!;
      final lng = catalogMetadata.longitude!;
      return ((lat * latLngFactor).round(), (lng * latLngFactor).round());
    }

    final located = visibleEntries.where((entry) => entry.hasGps).toSet().difference(candidateEntries);
    final knownLocations = <(int, int), AddressDetails?>{};
    located.forEach((entry) {
      final address = entry.addressDetails;
      if (address != null && address.isValid) {
        knownLocations.putIfAbsent(approximateLatLng(entry), () => address);
      }
    });

    state = SourceState.locatingPlaces;
    var progressDone = 0;
    final progressTotal = candidateEntries.length;
    setProgress(done: progressDone, total: progressTotal);

    Future<void> commitPendingData(Set<AddressDetails> addresses) async {
      if (addresses.isEmpty) return;
      await localMediaDb.saveAddresses(Set.unmodifiable(addresses));
      onAddressMetadataChanged();
    }

    final newAddresses = <AddressDetails>{};

    var stopCheckCount = 0;
    await Future.wait(
      candidateEntries.map((entry) async {
        await scanServicePolicy.call(() async {
          if (++stopCheckCount >= _stopCheckCountThreshold) {
            stopCheckCount = 0;
            if (controller.isStopping) return;
          }

          final latLng = approximateLatLng(entry);
          if (knownLocations.containsKey(latLng)) {
            entry.addressDetails = knownLocations[latLng]?.copyWith(id: entry.id);
          } else {
            await entry.locatePlace(background: true, force: force, geocoderLocale: settings.avesLocale);
            // it is intended to insert `null` if the geocoder failed,
            // so that we skip geocoding of following entries with the same coordinates
            knownLocations[latLng] = entry.addressDetails;
          }
          if (entry.hasFineAddress) {
            newAddresses.add(entry.addressDetails!);
            if (newAddresses.length >= commitCountThreshold) {
              final todo = Set.of(newAddresses);
              newAddresses.clear();
              await commitPendingData(todo);
            }
          }
          setProgress(done: ++progressDone, total: progressTotal);
        });
      }),
    );

    await commitPendingData(newAddresses);
    return true;
  }

  void onAddressMetadataChanged() {
    updateLocations();
    eventBus.fire(AddressMetadataChangedEvent());
  }

  void updateLocations() {
    // An entry-free (paged) source has nothing to derive in memory: the
    // provider serves these lists from the database. Skipping the derivation
    // also avoids touching the provider getters, which would otherwise load
    // the locations domain (and trigger its fine-places backfill) as a side
    // effect of every address change.
    if (summaries != null && allEntries.isEmpty) return;
    final locations = visibleEntries.map((entry) => entry.addressDetails).nonNulls.toList();

    final updatedPlaces = locations.map((address) => address.place).nonNulls.where((v) => v.isNotEmpty).toSet().toList()..sort(compareAsciiUpperCase);
    if (!listEquals(updatedPlaces, sortedPlaces)) {
      sortedPlaces = List.unmodifiable(updatedPlaces);
      invalidatePlaceFilterSummary();
      eventBus.fire(PlacesChangedEvent());
    }

    final updatedStates = _getAreaByCode(
      locations: locations,
      getCode: (v) => v.stateCode,
      getName: (v) => v.stateName,
    );
    if (!listEquals(updatedStates, sortedStates)) {
      sortedStates = List.unmodifiable(updatedStates);
      invalidateStateFilterSummary();
      eventBus.fire(StatesChangedEvent());
    }

    final updatedCountries = _getAreaByCode(
      locations: locations,
      getCode: (v) => v.countryCode,
      getName: (v) => v.countryName,
    );
    if (!listEquals(updatedCountries, sortedCountries)) {
      sortedCountries = List.unmodifiable(updatedCountries);
      invalidateCountryFilterSummary();
      eventBus.fire(CountriesChangedEvent());
    }
  }

  // Upstream call sites invalidate lazily; paged sources serve locations from
  // the provider, so an eager recompute is the equivalent refresh here.
  void invalidateLocations() => updateLocations();

  // the same country/state code could be found with different country/state names
  // e.g. if the locale changed between geocoding calls
  // so we merge countries/states by code, keeping only one name for each code
  List<String> _getAreaByCode({
    required List<AddressDetails> locations,
    required String? Function(AddressDetails address) getCode,
    required String? Function(AddressDetails address) getName,
  }) {
    final namesByCode = Map.fromEntries(
      locations.map((address) {
        final code = getCode(address);
        if (code == null || code.isEmpty) return null;
        return MapEntry(code, getName(address));
      }).nonNulls,
    );
    return namesByCode.entries.map((kv) {
      final code = kv.key;
      final name = kv.value;
      return '${name != null && name.isNotEmpty ? name : code}${LocationFilter.locationSeparator}$code';
    }).toList()..sort(compareAsciiUpperCase);
  }
}

class AddressMetadataChangedEvent;
