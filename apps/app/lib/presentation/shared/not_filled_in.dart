/// What a box to type into says of itself to whatever fills in forms (a
/// phone's password manager, a browser) when it is no name and no
/// password: nothing. It is not handed to it at all.
///
/// Left as the framework makes it, every box is handed over. On a phone
/// the password manager is then asked about a search or a note, and given
/// what is typed there. In a browser the framework leaves a form of its
/// own in the page for each box that was typed in, with a "Submit" and a
/// copy of the box: a screen reader finds them at the top of the page.
const Iterable<String>? notFilledIn = null;
