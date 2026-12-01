-- {"id":159672041,"ver":"1.0.0","libVer":"1.0.0","author":"Codex","repo":"","dep":[]}

local baseURL = "https://standardebooks.org"
local author = "Fyodor Dostoevsky"
local whiteNightsURL = "https://raw.githubusercontent.com/GITenberg/White-Nights-and-Other-StoriesThe-Novels-of-Fyodor-Dostoevsky-Volume-X_36034/b33aa37255c67ad36140f51b163c474667a45315/36034-h/36034-h.htm"

local whiteNightsSections = {
    { "first-night", "First Night" },
    { "second-night", "Second Night" },
    { "nastenkas-history", "Nastenka's History" },
    { "third-night", "Third Night" },
    { "fourth-night", "Fourth Night" },
    { "morning", "Morning" },
}
local whiteNightsHeadings = {}
for _, section in ipairs(whiteNightsSections) do
    whiteNightsHeadings[section[2]:lower()] = true
end

local books = {
    {
        title = "Crime and Punishment", slug = "crime-and-punishment",
        summary = "A former student in St. Petersburg tries to live with the consequences of a murder he believed he could justify.",
    },
    {
        title = "White Nights", url = "https://www.gutenberg.org/ebooks/36034",
        summary = "A lonely dreamer befriends a young woman over four summer nights in St. Petersburg. From Project Gutenberg’s White Nights and Other Stories.",
    },
    {
        title = "The Brothers Karamazov", slug = "the-brothers-karamazov",
        summary = "Three brothers wrestle with faith, family, and responsibility after the murder of their father.",
    },
    {
        title = "The Idiot", slug = "the-idiot",
        edition = "eva-m-martin", translator = "Eva M. Martin",
        summary = "Prince Myshkin returns to Russia and finds his honesty and compassion tested by high society.",
    },
    {
        title = "Notes from Underground", slug = "notes-from-underground",
        aliases = "notes from the underground",
        summary = "A retired civil servant makes a bitter argument against received wisdom and then recounts episodes from his life.",
    },
    {
        title = "Demons", slug = "demons", aliases = "the possessed the devils",
        summary = "A group of revolutionaries unsettles a provincial Russian town and draws its residents into a conspiracy.",
    },
    {
        title = "The Gambler", slug = "the-gambler",
        edition = "c-j-hogarth", translator = "C. J. Hogarth",
        summary = "A young tutor at a German resort becomes consumed by roulette and his feelings for the general’s stepdaughter.",
    },
    {
        title = "The House of the Dead", slug = "the-house-of-the-dead",
        aliases = "notes from a dead house notes from the house of the dead",
        summary = "A fictional prisoner recounts daily life and the people he meets in a Siberian penal camp.",
    },
    {
        title = "Poor Folk", slug = "poor-folk", aliases = "poor people",
        edition = "c-j-hogarth", translator = "C. J. Hogarth",
        summary = "A clerk and a young woman in St. Petersburg exchange letters about their lives and struggles with poverty.",
    },
}

local function shrinkURL(url)
    if url:sub(1, #baseURL + 1) == baseURL .. "/" then
        return url:sub(#baseURL + 1)
    end
    return url
end

local function expandURL(url)
    if url:sub(1, 1) == "/" then
        return baseURL .. url
    end
    return url
end

local booksByURL = {}
for _, book in ipairs(books) do
    book.translator = book.translator or "Constance Garnett"
    if book.slug then
        book.url = baseURL .. "/ebooks/fyodor-dostoevsky/" .. book.slug .. "/" ..
            (book.edition or "constance-garnett")
        book.cover = book.url .. "/downloads/cover.jpg"
    else
        book.cover = "https://upload.wikimedia.org/wikipedia/commons/3/3c/Dostoevsky_1872.jpg"
    end
    booksByURL[book.url] = book
end

local function catalog(query)
    local results = {}
    local words = {}
    for word in query:lower():gmatch("%w+") do
        words[#words + 1] = word
    end
    for _, book in ipairs(books) do
        local searchable = (book.title .. " " .. (book.aliases or "") .. " " .. author ..
            " Fyodor Dostoyevsky " .. book.translator):lower()
        local matches = true
        for _, word in ipairs(words) do
            if not searchable:find(word, 1, true) then
                matches = false
                break
            end
        end
        if matches then
            results[#results + 1] = Novel {
                title = book.title, link = shrinkURL(book.url), imageURL = book.cover,
            }
        end
    end
    return results
end

local skippedPages = {
    titlepage = true, imprint = true, halftitlepage = true, colophon = true, uncopyright = true,
}

local function standardChapters(book)
    local document = GETDocument(book.url .. "/text")
    local chapters = {}
    local seen = {}
    map(document:select("#toc li > a[href]"), function(anchor)
        local path = anchor:attr("href")
        local slug = path:match("^text/([%w-]+)$")
        if not slug or skippedPages[slug] or seen[slug] or
                slug:match("^part%-%d+$") or slug:match("^book%-%d+$") then
            return
        end

        seen[slug] = true
        local title = anchor:text()
        local chapterNumber = slug:match("^chapter%-(.+)$")
        if chapterNumber and title:match("^[IVXLCDM]+$") then
            title = "Chapter " .. chapterNumber
        end
        chapters[#chapters + 1] = NovelChapter {
            title = title, link = shrinkURL(book.url .. "/" .. path), order = #chapters + 1,
        }
    end)
    if #chapters == 0 then
        error("Could not find the table of contents for " .. book.title)
    end
    return chapters
end

local function whiteNightsChapters()
    local chapters = {}
    for index, section in ipairs(whiteNightsSections) do
        chapters[index] = NovelChapter {
            title = section[2], link = whiteNightsURL .. "#" .. section[1], order = index,
        }
    end
    return chapters
end

local function parseNovel(url, loadChapters)
    local book = booksByURL[expandURL(url)]
    if not book then
        error("This book is outside the Dostoevsky catalog.")
    end
    local info = NovelInfo {
        title = book.title, imageURL = book.cover, authors = { author },
        genres = { "Classic literature" },
        description = book.summary .. "\n\nEnglish translation by " .. book.translator .. ".",
        status = NovelStatus.COMPLETED,
    }
    if loadChapters then
        local chapters = book.slug and standardChapters(book) or whiteNightsChapters()
        info:setChapters(AsList(chapters))
    end
    return info
end

local function whiteNightsPassage(sectionSlug)
    local heading
    for _, section in ipairs(whiteNightsSections) do
        if section[1] == sectionSlug then
            heading = section[2]
            break
        end
    end
    if not heading then
        error("Unknown White Nights chapter.")
    end

    local document = GETDocument(whiteNightsURL)
    local paragraphs = {}
    local inSection = false
    local finished = false
    map(document:select("body > p"), function(paragraph)
        if finished then return end
        if paragraph:hasClass("center") then
            local title = paragraph:text():lower()
            if inSection and (whiteNightsHeadings[title] or
                    title:match("^notes from underground")) then
                finished = true
                return
            end
            if title == heading:lower() then
                inSection = true
                paragraphs[1] = "<h2>" .. heading .. "</h2>"
                return
            end
        end
        if inSection and paragraph:hasText() then
            paragraphs[#paragraphs + 1] = "<p>" .. paragraph:html() .. "</p>"
        end
    end)
    if #paragraphs < 2 or not finished then
        error("Could not load the White Nights chapter: " .. heading)
    end
    return "<html><body>" .. table.concat(paragraphs, "\n") .. "</body></html>"
end

local function getPassage(url)
    if url:sub(1, #whiteNightsURL + 1) == whiteNightsURL .. "#" then
        return whiteNightsPassage(url:sub(#whiteNightsURL + 2))
    end

    local fullURL = expandURL(url)
    local bookURL = fullURL:match("^(.+)/text/[%w-]+$")
    if not bookURL or not booksByURL[bookURL] then
        error("This chapter is outside the Dostoevsky catalog.")
    end
    local document = GETDocument(fullURL)
    local content = document:selectFirst("main")
    if not content or not content:hasText() then
        error("Could not load the chapter from Standard Ebooks.")
    end

    map(content:select("a[href]:not([href^='#'])"), function(anchor)
        anchor:attr("href", anchor:absUrl("href"))
    end)
    map(content:select("img[src]"), function(image)
        image:attr("src", image:absUrl("src"))
    end)
    return pageOfElem(content)
end

return {
    id = 159672041,
    name = "Dostoevsky Classics",
    baseURL = baseURL,
    imageURL = baseURL .. "/images/favicons/favicon-64x64.png",
    hasSearch = true,
    isSearchIncrementing = false,
    chapterType = ChapterType.HTML,
    listings = {
        Listing("Books by Fyodor Dostoevsky", false, function() return catalog("") end),
    },
    search = function(data) return catalog(data[QUERY] or "") end,
    parseNovel = parseNovel,
    getPassage = getPassage,
    shrinkURL = shrinkURL,
    expandURL = expandURL,
}
