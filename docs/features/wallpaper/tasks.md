# Wallpaper family — open work

No open correctness work. The items below are follow-ups found while writing the
register, in priority order.

| Item | Why | Rule |
| --- | --- | --- |
| Host test for the refill isolate's `initialized` handshake | the dispatch and the callback handle are covered; the ordering of handler registration versus the handshake still needs the native worker | `REF-1`, `REF-2` |
| Host test for the grouped auto-advance visibility gate | the deferral is only exercised on a device, and it is the rule that keeps video playback from baking | `AUT-9` |
| A Dart test for the interval fan-out to both walls | the controller rules cover the catalog; the reset seam is covered in the grouped controller test only | `AUT-5` |

Not planned: a real security boundary for the locks. They are casual protection
inside Aves (`0003`), and the vault remains the privacy feature.

Not planned: the Muzei wallpaper honouring the same visibility deferral as the
grouped one. Muzei is maintained for compatibility only, and the grouped
wallpaper is the main line (`0007`).
