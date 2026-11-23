# Login and registration artwork

Only the login and registration screens use the new illustrated layout. Their
Firebase authentication, role verification, validation, recovery links, and
registration submission behavior are preserved.

The source assets are `assets/auth/login_treehouse.png` and
`assets/auth/register_garden.png`. Both were created with the built-in image
generation tool and copied into this repository. The supplied SmartNest logo
is reused from `assets/branding/smartnest_app_icon.png`.

## Layout and motion

Desktop uses an illustrated story panel beside an independently scrollable
form card. Phones show the illustration above the form in one scroll view.
Motion includes a gentle illustration zoom, floating accent elements, a
650 ms form entrance, animated role selection, and animated password progress.
Continuous and entrance motion respect the system's reduced-motion setting.

The password panel retains all four live requirements: eight characters,
one letter, one number, and matching confirmation. Four progress segments
and checkmarks provide feedback without relying on color alone.

## Original generation prompts

### Login

Use case: illustration-story. Asset type: background illustration for the LOGIN page of a warm preschool-family mobile and web app. Create an exquisite cute storybook illustration with softly sculpted 3D clay / watercolor textures, sophisticated pastel sky blue, butter yellow, cream, sage and a few coral accents. Scene: a welcoming little blue-roofed treehouse in a lush tiny garden, two joyful preschool children sitting on a round woven nest cushion reading a picture book together, a small friendly blue robot peeking nearby, oversized daisies, rounded shrubs, tiny fluttering butterflies and fluffy clouds. Keep faces charming, clear and expressive. Wide landscape composition suitable for a responsive login background: the entire illustrated vignette and all characters are concentrated in the LEFT 48 percent and lower left, with lots of luminous pale sky and cream negative space across the right half where an actual UI form will be placed later. The art should be beautiful enough to feel like a premium children's picture book, soft daylight and gentle ambient shadows, not a corporate vector illustration. Full bleed background with soft depth, no hard border. No words, no letters, no typography, no watermarks, no UI mockup, no form fields, no frame.

### Registration

Use case: illustration-story. Asset type: a SECOND, DIFFERENT background illustration for the REGISTER / create account page of a warm preschool-family mobile and web app. Beautiful premium children's picture-book art, softly sculpted 3D clay and delicate watercolor textures. Scene: a joyful little garden picnic beside a tiny coral-roofed preschool, a preschool boy and girl carefully planting a small sapling together in a sunny woven basket planter, a friendly little blue robot holding a watering can, friendly small bunny, colorful bunting, oversized daisies, round leafy trees and soft puffy clouds. The idea is growing and belonging together. Palette: pale cream, sage and mint, butter yellow with gentle coral peach and touches of sky blue. Soft morning daylight, refined warm shadows, delightful rounded forms, expressive smiling faces. Wide landscape framing with the entire illustrated vignette and characters on the LEFT 48 percent and lower left; leave a large quiet luminous pale mint-and-cream sky region across the RIGHT half for an actual registration form overlaid later. The scene MUST be distinct from a treehouse reading scene: no treehouse, no books; garden planting and preschool picnic instead. Full bleed illustration background, no words or lettering, no logo, no watermark, no UI mockup, no borders, no form fields.

## Preview export

`test/auth_page_design_test.dart` checks narrow and wide layouts, distinct
backgrounds, reduced motion, and all password requirements. Optional preview
PNGs can be exported into `.dart_tool/auth_previews` by running it with
`--dart-define=EXPORT_AUTH_PREVIEWS=true`. Set `AUTH_PREVIEW_FONT` to a local
Roboto font file for readable preview text; ordinary test runs need no local
font file. Preview fonts are test-only and do not change application fonts.

Validation: 31 existing login, registration, and authentication-navigation
tests passed, along with five responsive-layout, reduced-motion, and live
password-checklist tests. The three modified/new application files pass
focused Dart analysis. Phone and desktop previews were rendered and inspected.
