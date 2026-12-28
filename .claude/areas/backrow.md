# Backrow

Backrow for iPhone, iPad and Mac: films, series, games and music, for everyone, with the data on the
device and in the person's own iCloud. Its core is `products/subscriptions/core`: the store, the
sign-in to Trakt and the open data. The folder keeps its old name until the code is renamed.

It owns the product: [the plan](https://github.com/olejorgenbakken/ojb/issues/145), the order of the
work, and what is in the first version. The advisers advise, and it decides within what the repo owner
has said. Taste, cost and release go to the repo owner through `coordination`.

Until they are gone it also has the old media app and website in `products/subscriptions`, and the
database behind them in `supabase/`. It only reads from the database. A change is a migration that the
repo owner reads before it runs. It has no Xcode, so no app is built or seen here.

Session: `session_01Y4CEwYbCfzZxd1XbMr1LEW`
