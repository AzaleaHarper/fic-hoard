// Made by packages/core/test/fixtures/make-lists.ts from lists.json: do not edit.

const listsFixture = '''
{
  "about": "Which lists Fic Hoard goes through by itself, and where each goes on: the rule of packages/core/src (readersList, onwardOf), which the app (apps/app/lib/domain/reader/story_site.dart) keeps too. Both test suites are checked against these rows. Written by hand in make-lists.ts: change them there.",
  "rows": [
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/users/wren/readings?page=2",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/readings?page=2"
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?page=2",
      "next": "https://archiveofourown.org/users/wren/readings?page=3",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/readings?page=3"
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?show=to-read",
      "next": "https://archiveofourown.org/users/wren/readings?page=2&show=to-read",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/readings?page=2&show=to-read"
    },
    {
      "at": "https://archiveofourown.org/users/wren/bookmarks",
      "next": "https://archiveofourown.org/users/wren/bookmarks?page=2",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/bookmarks?page=2"
    },
    {
      "at": "https://archiveofourown.org/users/wren/bookmarks/",
      "next": "https://archiveofourown.org/users/wren/bookmarks/?page=2",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/bookmarks/?page=2"
    },
    {
      "at": "https://archiveofourown.org/users/wren/pseuds/Wren%20the%20Small/bookmarks?page=4",
      "next": "https://archiveofourown.org/users/wren/pseuds/Wren%20the%20Small/bookmarks?page=5",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/pseuds/Wren%20the%20Small/bookmarks?page=5"
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?page=2",
      "next": "https://archiveofourown.org/users/wren/readings?page=3#main",
      "list": true,
      "onward": "https://archiveofourown.org/users/wren/readings?page=3"
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?page=9",
      "next": null,
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/bookmarks",
      "next": null,
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?page=2",
      "next": "https://archiveofourown.org/users/wren/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings?page=2",
      "next": "https://archiveofourown.org/users/wren/readings?page=2#main",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/users/wren/bookmarks?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/users/robin/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/bookmarks",
      "next": "https://archiveofourown.org/users/wren/pseuds/wren/bookmarks?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/tags/Fluff/works?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/works/1234567",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://elsewhere.example/users/wren/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "http://archiveofourown.org/users/wren/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org:8443/users/wren/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "https://wren@archiveofourown.org/users/wren/readings?page=2",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings",
      "next": "not an address",
      "list": true,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/tags/Fluff/works",
      "next": "https://archiveofourown.org/tags/Fluff/works?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/tags/Fluff/bookmarks",
      "next": "https://archiveofourown.org/tags/Fluff/bookmarks?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/works/search?work_search%5Bquery%5D=tea",
      "next": "https://archiveofourown.org/works/search?page=2&work_search%5Bquery%5D=tea",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/works",
      "next": "https://archiveofourown.org/works?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/bookmarks",
      "next": "https://archiveofourown.org/bookmarks?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/works",
      "next": "https://archiveofourown.org/users/wren/works?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/pseuds/wren/works",
      "next": "https://archiveofourown.org/users/wren/pseuds/wren/works?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/series",
      "next": "https://archiveofourown.org/users/wren/series?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/subscriptions",
      "next": "https://archiveofourown.org/users/wren/subscriptions?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/readings/55",
      "next": "https://archiveofourown.org/users/wren/readings/55?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/wren/bookmarks/new",
      "next": null,
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/users/readings",
      "next": "https://archiveofourown.org/users/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/collections/Tea/bookmarks",
      "next": "https://archiveofourown.org/collections/Tea/bookmarks?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/series/55",
      "next": "https://archiveofourown.org/series/55?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org/works/1234567",
      "next": null,
      "list": false,
      "onward": null
    },
    {
      "at": "http://archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org:8443/users/wren/readings",
      "next": "https://archiveofourown.org:8443/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://wren@archiveofourown.org/users/wren/readings",
      "next": "https://archiveofourown.org/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://archiveofourown.org.elsewhere.example/users/wren/readings",
      "next": "https://archiveofourown.org.elsewhere.example/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://elsewhere.example/users/wren/readings",
      "next": "https://elsewhere.example/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://www.fanfiction.net/u/123/wren",
      "next": "https://www.fanfiction.net/u/123/wren?p=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://www.fanfiction.net/users/wren/readings",
      "next": "https://www.fanfiction.net/users/wren/readings?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://forums.spacebattles.com/watched/threads",
      "next": "https://forums.spacebattles.com/watched/threads?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "https://forums.sufficientvelocity.com/users/wren/bookmarks",
      "next": "https://forums.sufficientvelocity.com/users/wren/bookmarks?page=2",
      "list": false,
      "onward": null
    },
    {
      "at": "not an address",
      "next": null,
      "list": false,
      "onward": null
    }
  ]
}
''';
