# Ports

A port is an abstract class named `I<Name>` that lets core and gameplay reach the outside world. Asynchronous methods end in `_async`, finish exactly once and take their cancel flag last. Expected failures return an `OpStatus.Value`.

This note holds the folder until the first ports arrive in Phase 3.
