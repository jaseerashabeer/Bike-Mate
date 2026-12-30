import 'package:flutter/material.dart';

/// Shared across the app so any screen can become RouteAware and know when
/// it's been returned to (e.g. after renting/selling a vehicle on a screen
/// pushed on top of it), instead of only loading data once in initState.
final RouteObserver<PageRoute> appRouteObserver = RouteObserver<PageRoute>();
