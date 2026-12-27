# What is quickest in an app, told to the model only while that app is in front. A handful of words here
# saves it from finding things out by clicking.

WEB = (
    "a new page or a search: open! with the whole address, such as open!\"https://www.google.com/search?q=…\" (it gets a tab of its own); in this tab key!cmd,l, type! the address, key!return. "
    "Search a site at its own address when you know it: youtube.com/results?search_query=…, amazon.in/s?k=…, flipkart.com/search?q=…, en.wikipedia.org/w/index.php?search=…, github.com/search?q=…, google.com/maps/search/…, google.com/maps/dir/FROM/TO. "
    "What the page in front offers (its search field, its sorting, its page numbers) is used there, not by making up an address. "
    "To know what a page says: read!, never scrolling through it. A thing that is not in the list: find!. "
    "A tab: click! its number to go there, close! its number to close it, never key!cmd,w."
)

TIPS = {
    "calculator": 'type the whole sum at once, type!"128*46=", and read the result; no button needs a click. What stands there already may be left over from before: never press = on it, type your own sum.',
    "textedit": 'menu!"File > New" makes a document, and what you type! goes into it at once. Without a window, or with an open panel, do that first. To add to an open document: click!#N on its text field, key!cmd,down, then type! with \\n first for a new line. key!cmd,l asks for the number of a line and selects that line.',
    "notes": 'menu!"File > New Note" makes a note and puts the caret in it; type the title, a new line, and the text in one type!. jump!"bottom" on the list of notes shows the oldest one.',
    "finder": 'a file gets a new name with rename!#N,"new name", never by clicking its name. double!#N opens it, key!cmd,shift,g goes to a path. A new folder: open the folder it belongs in, then folder!"name". To move: into!#file,#folder. A copy: click!#N, key!cmd,d. A zip: click!#N, then menu!"File > Compress". What the user calls something may leave out its ending.',
    "preview": 'menu!"Tools > Rotate Right" turns a picture. To export: menu!"File > Export…", then choose!#N,"JPEG" on the menu button for the format (it starts with the old one), then save!"name","folder". To save changes: key!cmd,s.',
    "system settings": "type a word into the search field on the left and choose from the results; scrolling through the list takes far longer. The switches of a list are all named with their state, also those out of view, so when many have to change, press only those that are off (or on) and not greyed out. Settings keeps each change at once.",
    "reminders": "use remind!, change! and agenda!, not the window.",
    "calendar": "use event!, change! and agenda!, not the window.",
    "safari": WEB,
    "google chrome": WEB,
    "terminal": "type a command with type! and run it with key!return.",
}


def tip(app: str) -> str:
    """For the app in front; empty when there is nothing to say."""
    words = TIPS.get(app.strip().lower(), "")
    return f"In {app}: {words}" if words else ""
