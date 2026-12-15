package typereader

import "core:os"


main :: proc() {
	rtxt : string
	rsave : text_save
	if len(os.args) > 1 {
		rtxt, rsave = load_text(os.args[1])
		// analyze_text(rtxt)
	} else {
		rtxt, rsave = load_text("texts/moby_dick.txt")
	}
	recorder : map[bigram]bigram_stats
	recorder = load_stats()
	typing(&recorder, rtxt, rsave)
	save_stats(recorder)
}

