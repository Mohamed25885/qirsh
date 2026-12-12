# Entries keep their original currency and the Day's Rate

Every Entry stores the amount and currency it happened in, plus the exchange rate on its Paid Date (the Day's Rate). The rate is filled in automatically and the user can override it with the rate they actually got. Converted totals use that stored rate, never today's, so past spending doesn't change as currencies move. This matters for a user whose Default Currency (EGP) loses value fast. The exception is the optional Display Currency equivalent next to totals, which uses the latest rate because it answers "what is this worth now".
