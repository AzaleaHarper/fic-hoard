/// A file the reader chose: its name, and what is in it as text.
typedef PickedFile = ({String name, String text});

/// Lets the reader choose a file of theirs. Null: they chose none. Throws
/// [FileTooLarge] for one too large to look through on the device.
typedef PickFile = Future<PickedFile?> Function();

/// The largest file looked through, in bytes.
const pickFileMost = 30000000;

/// The file chosen is over [pickFileMost].
class FileTooLarge implements Exception {
  const new();
}

/// Saves [text] as a file called [name] where the reader will find it.
/// False: they chose not to. Throws [FileNotSaved] when the place they
/// chose could not be written to.
typedef SaveFile = Future<bool> Function({
  required String name,
  required String text,
});

/// The file could not be written where the reader chose.
class FileNotSaved implements Exception {
  const new();
}
