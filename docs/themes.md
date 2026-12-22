# Making your own theme

A theme gives the whole desktop its colours: the top bar, the Dock, windows, apps, the folders in Files, the landscape in the background, the lock screen and the login screen. Lychee Desktop has five built-in themes; you can add your own from a **theme file**.

A theme file is a small text file with a name and colours, nothing else. It cannot hold programs or pictures, and Settings checks every value before it adds a theme, so a theme from someone else is safe to try.

## In Settings

1. Open **Settings → Appearance**, choose the theme that looks most like what you want, and click **Change the colours…**.
2. Start with the **theme colour**: the sliders change its colour, strength and lightness, or type a colour code. All other colours move along, so the landscape keeps its depth and text stays readable.
3. Click another dot to change that colour as well. A colour you changed yourself no longer moves along. **Day** and **Night** show the landscape for light and dark mode.
4. Type a name and click **Save as my theme**. It shows next to the built-in themes and is used at once.

![The colour editor in Settings](screenshots/settings-theme-editor.png)

To change it later, choose **Change the colours…** again and keep the name. The cross on the picture of your theme removes it.

## As a file

To share a theme, choose it and click **Save…** at **Save the theme to a file**. You get a file like `Mango.lychee-theme`. **Add a theme** adds such a file; one with a name you already have updates that theme.

You can also write or change the file in a text editor. The rest of this page is about that.

## A complete example

```json
{
  "lychee-theme": 1,
  "name": "Mango",
  "accent": "#B45309",
  "dark": "#7C3A06",
  "soft": "#FDEFD5",
  "sky1": "#FFF4DC",
  "sky2": "#FFE0B0",
  "sky3": "#F9C48A",
  "sun": "#FFFBEF",
  "hill1": "#F0B062",
  "hill2": "#C97B2B",
  "hill3": "#6E4A1C",
  "night": {
    "sky1": "#17130F",
    "sky2": "#2E2214",
    "sky3": "#56401F",
    "sun": "#FBF3E0",
    "hill1": "#6B4A1E",
    "hill2": "#483113",
    "hill3": "#261A0A"
  }
}
```

Every line is needed. Mind the quotes and the commas: a comma after every line, but not after the last one before a `}`.

- `lychee-theme` is always `1`: the version of this kind of file.
- `name` has at most 30 letters, digits, spaces and hyphens, and is not the name of a built-in theme (Lychee, Blueberry, Kiwi, Orange, Plum).
- A colour is `#` with six digits or letters (0-9, A-F): two for red, two for green, two for blue. A colour picker on the web shows this code for any colour.

## What each colour is for

| Colour | Where you see it | Tip |
|---|---|---|
| `accent` | Buttons, switches, what is chosen, the folders in Files | White text goes on it: not too light |
| `dark` | Coloured text and icons, a button under the mouse | The same colour as `accent`, darker |
| `soft` | Quiet blocks and the row under the mouse, behind text in `dark` | The same colour, almost white |
| `sky1`, `sky2`, `sky3` | The sky: the top, the middle and the horizon | Light, close to each other |
| `sun` | The sun and its glow | Almost white |
| `hill1`, `hill2`, `hill3` | The hills: far away, in the middle and close by | From light to dark: far hills fade into the mist |
| `night` | The same seven landscape colours in dark mode, where `sun` is the moon | The sky almost black at the top, the hills darker than by day |

## Light and dark

You only choose `accent`, `dark` and `soft` once, for light mode. In dark mode Lychee works out the other two from `accent`: a deep tint for the background and a light tint for the text on it. Only the landscape has colours of its own for the night. The other colours (text, windows, cards, lines) are the same in every theme, so text stays readable; high contrast (Settings → Accessibility) works with your theme too.

Look at your theme both ways: **Light or dark** is on the same page of Settings.

## Can you read it?

These pairs need enough contrast. Settings warns you when one of them has too little, but still adds the theme:

| Text | On | At least |
|---|---|---|
| White | `accent` | 3 : 1 (4.5 : 1 is better) |
| White | `dark` | 4.5 : 1 |
| `dark` | `soft` | 4.5 : 1 |

A contrast checker on the web, such as the one of WebAIM, gives the number for two colours. In the example they are 5.0, 8.5 and 7.5. Too low? Make `accent` or `dark` darker, or `soft` lighter.

## When a file is refused

| Settings says | What to do |
|---|---|
| This is not a theme file | A quote, comma or bracket is missing or too many, or the line `"lychee-theme": 1` is gone |
| This theme is not complete | Add the colour it names (`night › sun` is `sun` in the part `night`) |
| The colour … is not right | Write it as `#` and six digits or letters |
| … is the name of a built-in theme | Change `name` |

How it works inside: [technical design, §3.6](technical-design.md#36-themes).
