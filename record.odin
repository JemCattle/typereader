package typereader

import "core:time"
import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:unicode/utf8"

bigram :: [2]rune

bigram_stats :: struct {
	avg_interval: time.Duration,
	count: int,
}

save_stats :: proc(stats: map[bigram]bigram_stats) {
	path := "typing_stats.json"
	
	stringy_stats := make(map[string]bigram_stats)
	for k, v in stats {
		runes := [2]rune{k[0],k[1]}
		strink := utf8.runes_to_string(runes[:])
		stringy_stats[strink] = v
	}
	
	json_data, err := json.marshal(stringy_stats, {
		pretty =  true,
	})
	if err != nil {
		fmt.eprintfln("Unable to marshal JSON: %v", err)
		return
	}
	
	// fmt.println("JSON:")
	// fmt.printfln("%s", json_data)
	// fmt.printfln("Writing: %s", path)
	werr := os.write_entire_file(path, json_data)
	
	if werr != nil {
		fmt.eprintfln("Unable to write file: %v", werr)
	}
}

load_stats :: proc() -> map[bigram]bigram_stats {
	path := "typing_stats.json"
	stats : map[bigram]bigram_stats
	data, read_err := os.read_entire_file(path, context.allocator)
	if read_err != nil {
		fmt.eprintfln("Failed to load saved stats. Error type: %v", read_err)
		fmt.println("Starting with blank stats.")
		return stats
	}
	defer delete(data)
	
	stringy_stats : map[string]bigram_stats
	unmarshal_err := json.unmarshal(data, &stringy_stats)
	if unmarshal_err != nil {
		fmt.eprintln("Failed to unmarshal the file!")
		return nil
	}
	for k, v in stringy_stats {
		runes := utf8.string_to_runes(k)
		bk := bigram{runes[0],runes[1]}
		stats[bk] = v
	}
	return stats
}
