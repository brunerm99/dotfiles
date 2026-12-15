pragma Singleton

import QtQuick
import Quickshell

// Matching what has been typed against names, for the launcher and the symbol
// picker.
Singleton {
    id: root

    // What may stand before the start of a word.
    readonly property string breaks: " -_./:,()[]&+"

    // Lower case and without accents, so that typing need not be exact.
    function fold(text) {
        return text.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    }

    // The words of a query.
    function words(query) {
        return fold(query).split(/\s+/).filter(word => word !== "");
    }

    function starts(text, at) {
        return at === 0 || breaks.includes(text[at - 1]);
    }

    // Where a word is found whole in a text: 1000 for being all of it, less
    // for being its start, less again for starting a later word, least for
    // lying inside one. 0 if it is not there.
    function inside(word, text) {
        const first = text.indexOf(word);
        if (first < 0)
            return 0;
        if (first === 0)
            return word.length === text.length ? 1000 : 900 - Math.min(90, text.length - word.length);
        let at = first;
        while (at >= 0 && !starts(text, at))
            at = text.indexOf(word, at + 1);
        return at >= 0 ? 700 - Math.min(90, at) : 500 - Math.min(90, first);
    }

    // The letters of a word found in order through a text, the better for
    // starting words and for following one another: always less than finding
    // the word whole. Each letter is taken at the first place it turns up, or
    // when `keen` at the next start of a word that has it.
    function scattered(word, text, keen) {
        let from = 0;
        let last = -2;
        let total = 0;
        for (const letter of word) {
            let at = text.indexOf(letter, from);
            if (at < 0)
                return 0;
            if (keen) {
                let ahead = at;
                while (ahead >= 0 && !starts(text, ahead))
                    ahead = text.indexOf(letter, ahead + 1);
                if (ahead >= 0)
                    at = ahead;
            }
            total += at === last + 1 ? 10 : starts(text, at) ? 8 : 2;
            last = at;
            from = at + 1;
        }
        return Math.max(1, Math.round(100 + 30 * total / word.length - Math.min(40, (text.length - word.length) / 2)));
    }

    // How well one word of a query matches a text.
    function score(word, text) {
        return inside(word, text) || (word.length > 1 ? Math.max(scattered(word, text, false), scattered(word, text, true)) : 0);
    }

    // How well a query matches something described by several texts. Each is
    // {text, weight, loose}: folded already, counting for so much, and open to
    // scattered letters or only to whole words. Every word of the query has to
    // be found in one of them.
    function match(words, fields) {
        let total = 0;
        for (const word of words) {
            let best = 0;
            for (const field of fields)
                best = Math.max(best, field.weight * (field.loose ? score(word, field.text) : inside(word, field.text)));
            if (best === 0)
                return 0;
            total += best;
        }
        return total / words.length;
    }

    // Puts what a query found in order, best first and then by title, and
    // drops what matched far worse than the best did. Each is {row, score}.
    function best(found) {
        found.sort((a, b) => b.score - a.score || a.row.title.localeCompare(b.row.title));
        const least = found.length > 0 ? found[0].score * 0.4 : 0;
        return found.filter(each => each.score >= least).map(each => each.row);
    }
}
