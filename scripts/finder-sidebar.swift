// Finder sidebar favorites. Built and cached by scripts/finder-sidebar.
//   finder-sidebar list
//   finder-sidebar add <path>      no-op if the folder is already there
import CoreServices
import Foundation

let list = LSSharedFileListCreate(nil, kLSSharedFileListFavoriteItems.takeUnretainedValue(), nil)!.takeRetainedValue()

func snapshot() -> [LSSharedFileListItem] {
  LSSharedFileListCopySnapshot(list, nil)!.takeRetainedValue() as! [LSSharedFileListItem]
}

func items() -> [(String, String)] {
  snapshot().map { item in
    let name = LSSharedFileListItemCopyDisplayName(item).takeRetainedValue() as String
    let url = LSSharedFileListItemCopyResolvedURL(item, 0, nil)?.takeRetainedValue() as URL?
    return (name, url?.resolvingSymlinksInPath().path ?? "")
  }
}

let args = CommandLine.arguments
switch (args.count > 1 ? args[1] : "", args.count) {
case ("list", 2):
  for (name, path) in items() { print("\(name)\t\(path)") }
case ("add", 3):
  let url = URL(fileURLWithPath: (args[2] as NSString).expandingTildeInPath).resolvingSymlinksInPath()
  var isDir: ObjCBool = false
  guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
    FileHandle.standardError.write("not a folder: \(url.path)\n".data(using: .utf8)!)
    exit(1)
  }
  if items().contains(where: { $0.1 == url.path }) { exit(0) }
  // kLSSharedFileListItemLast is a sentinel, not an object; Swift would retain it and crash. Insert after the last real item.
  guard let last = snapshot().last else {
    FileHandle.standardError.write("the Finder sidebar list is empty; add the folder by hand\n".data(using: .utf8)!)
    exit(1)
  }
  LSSharedFileListInsertItemURL(list, last, nil, nil, url as CFURL, nil, nil)
  print("added \(url.path) to the Finder sidebar")
default:
  FileHandle.standardError.write("usage: finder-sidebar list | add <path>\n".data(using: .utf8)!)
  exit(2)
}
