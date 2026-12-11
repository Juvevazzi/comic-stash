# Comic Stash

Add your comics in seconds and keep your whole collection in one place. Comic Stash tracks every issue you own, shows the gaps in your runs, and tells you exactly what you're missing, so you always know which books to hunt down next.

**Try it online:** [comic-stash.vercel.app](https://comic-stash.vercel.app/), with nothing to install.

## What you can do

- **Build your stash.** Find a series, tick off the issues you own, and add them all in one go.
- **See your gaps.** The Gaps page lists every missing issue in each of your runs.
- **Keep a hunt list.** Mark the issues you're actively looking for.
- **Import from Metron.** Search the [Metron](https://metron.cloud) comic database and pull in a whole series with all its issues.
- **Take your data with you.** Download your collection as a CSV file from your profile.

## Run it on your own computer

### 1. Install the prerequisites

| Software       | Version             | Notes                                                                         |
| -------------- | ------------------- | ----------------------------------------------------------------------------- |
| **Ruby**       | 4.0.10              | Easiest with a version manager such as [mise](https://mise.jdx.dev) or rbenv. |
| **PostgreSQL** | 9.5 or newer        | Must be running before you start the app.                                     |
| **Node.js**    | 24 (any recent LTS) | Used to build the stylesheets.                                                |
| **Yarn**       | 1.22 (Classic)      | `npm install -g yarn`                                                         |
| **Git**        | any                 | To download the code.                                                         |

If you use mise, it reads the Ruby version from the project for you: run `mise install` inside the project folder.

### 2. Download the code

```bash
git clone https://github.com/Juvevazzi/comic-stash.git
cd comic-stash
```

### 3. Install dependencies and set up the database

```bash
yarn install
bin/setup --skip-server
```

`bin/setup` installs the Ruby gems and creates the `comic_stash_development` database.

By default the app connects to PostgreSQL as your computer's user name, with no password. If your PostgreSQL needs a user name and password, set them first:

```bash
export DATABASE_URL="postgres://USER:PASSWORD@localhost:5432/comic_stash_development"
```

### 4. Load the demo collection (optional)

```bash
bin/rails db:seed
```

This creates a demo account with four series already in its stash:

- **Email:** `demo@comicstash.test`
- **Password:** `comics123`

### 5. Start the app

```bash
bin/dev
```

Open **http://localhost:3000** in your browser. Log in with the demo account, or choose **Sign up** to create your own.

To stop the app, press `Ctrl + C` in the terminal.

## Optional: turn on Metron import

Searching and importing series from Metron needs your own free Metron API token. The rest of the app works without one.

1. Create an account at [metron.cloud](https://metron.cloud) and generate an API token from your profile page.
2. Add the token to your local development credentials:

   ```bash
   EDITOR="nano" bin/rails credentials:edit --environment development
   ```

3. In the editor that opens, add these lines, then save and close:

   ```yaml
   metron:
     api_token: YOUR_TOKEN_HERE
   ```

This creates `config/credentials/development.key`. Keep that file private and don't commit it.

You can also import from the terminal:

```bash
bin/rails "metron:search[Saga]"     # find a series and its Metron id
bin/rails "metron:import[1234]"     # import that series by id
```

## Password reset emails

When running locally, the app doesn't send real emails. Password reset emails are saved as files in `tmp/mails/`. Open the newest one to find the reset link.

## Troubleshooting

| Problem                                    | Fix                                                                                                 |
| ------------------------------------------ | --------------------------------------------------------------------------------------------------- |
| `connection to server ... failed` on setup | PostgreSQL isn't running. Start it, or check the `DATABASE_URL` from step 3.                        |
| `role "..." does not exist`                | Create a PostgreSQL user matching your login (`createuser -s $USER`), or set `DATABASE_URL`.        |
| The page has no styling                    | Run `yarn install`, then restart `bin/dev`.                                                         |
| Port 3000 is already in use                | Start on another port: `PORT=3001 bin/dev`.                                                         |
| Import page errors about a Metron token    | Add your Metron API token as described in [Turn on Metron import](#optional-turn-on-metron-import). |
| Start again with a clean database          | `bin/setup --reset --skip-server` (this deletes all local data).                                    |

## Contributing

Working on the code? See [CONTRIBUTING.md](CONTRIBUTING.md) for the branch workflow, CI checks and release process.

## Licence

Released under the [MIT Licence](LICENSE).
