# Errors

## The problem

A failure has to survive the trip from the place that discovers it to the caller who has to act on
it, without the layers in between either swallowing it or leaking their own detail into it. Two
things usually go wrong. Either every failure is turned into an HTTP status at the point it is
raised, and the domain quietly learns about the web; or every new error type has to be registered
in a table somewhere, and the day someone forgets, a perfectly good 404 is served as a 500.

## The decision

**Errors are exceptions, not return values.** Python has no union type that survives a call chain
without ceremony, and the standard library, the driver and the framework all raise. A parallel
result-based channel would have to be adapted at every boundary, and the exception path would still
exist underneath.

**An error says what kind of failure it is, not what status it wants.** The vocabulary is
`google.rpc.Code` — the same sixteen names gRPC and Google APIs use. It is taken as given rather
than invented, so a new kind never has to be argued about, and it is independent of any transport.

**One table turns a kind into a status.** It is the only place that knows about HTTP, and it is
checked at import time to cover every kind, so a kind cannot be added without deciding how it is
reported.

**The response is [RFC 9457 Problem Details](https://www.rfc-editor.org/rfc/rfc9457)** — the
standard that replaced RFC 7807. The body carries `type`, `title`, `status`, `detail` and
`instance` from the specification, plus `code`, `context` and `errors` as extension members, which
the specification explicitly allows. Nothing had to be invented for the envelope, and a client that
knows the standard already knows how to read it.

## What that gives

A new error type declares its kind, its domain and its name, and is handled — no registration
anywhere. Its status follows from its kind. Its identity, `domain.name`, is what a client matches
on, and it is stable in a way that a status code is not: three different failures can all be a 409.

## Where the pieces live

Three layers, and each depends on less than the one outside it. The errors themselves and the
problem document need nothing but the standard library. Around them sits the part that decides what
the answer to a failure looks like and what goes to the log, which knows a logger but no web
framework. Outermost is the adapter, the only place that knows which framework is in use; a second
framework costs a sibling of that one file and nothing else.

The text a caller sees is in English, like everything else the API returns.

## The last handler

Anything not modelled becomes a 500 whose detail says nothing. What actually happened goes to the
log with its traceback. This is deliberate: a caller cannot act on an internal failure, and may not
be trusted with what it would reveal.

There is one failure this cannot catch. If something raises after the response has started — inside
a streaming response — the status line is already sent, and the connection simply ends. That is a
property of the protocol, not of this design.

## What is not decided yet

`type` is currently a URN: it identifies a problem type without promising a page at the other end.
The alternative is an address that resolves to documentation of the error codes, which the service
could serve itself. Whichever is chosen has to be chosen before the first release: a client matches
on `type`, and changing it later breaks that.
