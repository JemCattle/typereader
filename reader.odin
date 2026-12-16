package typereader

import "core:os"
import "core:fmt"
// import "core:unicode/utf8"
import "core:terminal/ansi"
import "core:encoding/json"
import "core:io"
import "core:time"
import rcs "raw_console"
import str8 "core:unicode/utf8/utf8string"

LINE_LEN := 80

text_save :: struct {
	path: string,
	loc: int,
	len: int,
}

load_text :: proc(path: string) -> (string, text_save) {
	data, read_err := os.read_entire_file(path, context.allocator)
	if read_err != nil {
		fmt.eprintfln("Failed to load text. Error type: %v", read_err)
		return "", text_save{"",0,0}
	}
	text := string(data)
	utext : str8.String
	str8.init(&utext, text)
	save := text_save{path, 0, str8.len(&utext)}
	save_path : string
	for i := len(path) - 1; i > 0 ; i -= 1 {
		if path[i] == '.' {
			save_path = fmt.tprintf("%v%v", path[:i], ".json")
		}
	}
	save_data, save_err := os.read_entire_file(save_path, context.allocator)
	if save_err != nil {
		fmt.eprintfln("Failed to load text save data. Error type: %v", save_err)
		fmt.println("Starting with blank save data.")
		return text, save
	}
	unmarshaled_save : text_save
	unmarshal_err := json.unmarshal(save_data, &unmarshaled_save)
	if unmarshal_err != nil {
			fmt.eprintfln("Failed to unmarshal text save data. Error type: %v", unmarshal_err)
			fmt.println("Starting with blank save data.")
			return text, save
	}
	if save.len == unmarshaled_save.len {
		return text, unmarshaled_save 
	} else {
		return text, save
	}
}


save_text :: proc(save: text_save) {
	path : str8.String
	str8.init(&path, save.path)
	save_path : string
	for i := str8.len(&path) - 1; i >= 0 ; i -= 1 {
		if str8.at(&path, i) == '.' {
			save_path = fmt.tprintf("%v%v", str8.slice(&path, 0, i), ".json")
		}
	}
	json_save, err := json.marshal(save)
	if err != nil {
		fmt.eprintfln("Unable to marshal JSON: %v", err)
		return
	}
	// fmt.println("JSON:")
	// fmt.printfln("%v", json_save)
	fmt.printfln("Writing: %s", str8.to_string(&path))
	werr := os.write_entire_file(save_path, json_save)
	if werr != nil {
		fmt.eprintfln("Unable to write file: %v", werr)
	}
}

analyze_text :: proc(txt: string) {
	rune_counts : map[rune]int
	invalid_runes : [dynamic]rune
	for char in txt {
		rune_counts[char] += 1
		if !valid_char(char) {
			add := true
			for inval in invalid_runes {
				if inval == char {
					add = false
				}
			}
			if add {
			append(&invalid_runes, char)
			}
		}
	}
	fmt.println("Char:	Count")
	for r in 'A' ..='Z' {
		fmt.printfln("%v:	%v", r, rune_counts[r])
	}
	for r in 'a' ..='z' {
		fmt.printfln("%v:	%v", r, rune_counts[r])
	}
	fmt.printfln("Invalid characters included: %v", invalid_runes[:])
}

valid_char :: proc(char: rune) -> bool {
	switch char {
		case ' ' ..='~':
			return true
	}
	return false
}

clip_line :: proc(line: string, loc: int) -> (string, int) {
	us : str8.String
	str8.init(&us, line)
	
	for i := 0 ; i < LINE_LEN; i += 1 {
		if str8.at(&us, i) == '\n' {
			return str8.slice(&us, 0, i), loc + i +1
		}
	}
	if str8.len(&us) < LINE_LEN {
		return line, loc + str8.len(&us) + 1
	}
	for i := LINE_LEN - 1; i > 0; i -= 1 {
		if str8.at(&us, i) == ' ' {
			return str8.slice(&us, 0, i), loc + i + 1
		}
	}
	clipped_line := str8.slice(&us, 0, LINE_LEN - 1)
	return fmt.tprintf("%s%s", clipped_line, "-"), loc + LINE_LEN
}

write_line :: proc(line: string) {
	fmt.print(ansi.color(fmt.tprintf("%v",line), ansi.FG_BRIGHT_BLACK))
	us : str8.String
	str8.init(&us, line)
	if str8.at(&us, str8.len(&us) - 1) == '\n' {
		return
	} else {
		fmt.print("\n")
	}
}


typing :: proc(r: ^map[bigram]bigram_stats, txt: string, save: ^text_save) {
	rcs.enable_raw_mode()
	defer rcs.disable_raw_mode()
	
	stream := os.to_stream(os.stdin)
	prev_char : rune
	timer : time.Stopwatch
	running := true
	loc := save^.loc
	utxt : str8.String
	str8.init(&utxt, txt)
	cursor_buf : [ansi.CURSOR_SEQUENCE_BUF_MAX]u8
	
	fmt.print(ansi.clear_screen())
	fmt.print(ansi.move_cursor(cursor_buf[:], 1, 1))
outer: for ; loc < save^.len; {
		curr_line, next_loc := clip_line(str8.slice(&utxt, loc, loc + LINE_LEN),loc)
		cl : str8.String
		str8.init(&cl, curr_line)
		line_loc := 0
		write_line(curr_line)
		fmt.print(ansi.move_cursor_previous_line(cursor_buf[:], 1))
		sync := 0
		for line_loc := 0 ; line_loc < str8.len(&cl); {
			char, _, err := io.read_rune(stream)
			if err != nil {
				fmt.eprintfln("Read error: %v", err)
				break outer
			}
			if prev_char == 0x1B && char == 0x1B {
				running = false
				time.stopwatch_reset(&timer)
				fmt.println("\n\rExiting")
				break outer
			}
			curr_rune := str8.at(&cl, line_loc)
			if sync == 0 {
				switch {
				case !valid_char(curr_rune), char == curr_rune:
					fmt.print(curr_rune)
					line_loc += 1
				case valid_char(char):
					fmt.print(ansi.color(char, ansi.BG_RED + ";" + ansi.FG_BLACK))
					sync += 1
				}
			} else {
				switch {
				case char == '\b', char == 0x7f:
					fmt.print(ansi.BS)
					fmt.print(ansi.color(str8.at(&cl, line_loc + sync - 1), ansi.BG_DEFAULT + ";" + ansi.FG_BRIGHT_BLACK))
					fmt.print(ansi.move_cursor_backward(cursor_buf[:], 1))
					sync -= 1
				case valid_char(char):
					fmt.print(ansi.color(char, ansi.BG_RED + ";" + ansi.FG_BLACK))
					sync += 1
				}
			}
			if prev_char != 0 {
				interval := time.stopwatch_duration(timer)
				key := bigram{prev_char, char}
				record, ok := r[key]
				temp : bigram_stats
				if !ok {
					temp.avg_interval, temp.count = interval, 1
					r[key] = temp
				} else {
					temp.avg_interval = (record.avg_interval * time.Duration(record.count) + interval) / time.Duration(record.count + 1)
					temp.count = record.count + 1
				}
				r[key] = temp
				time.stopwatch_reset(&timer)
			}
			prev_char =  char
			time.stopwatch_start(&timer)
		}
		loc = next_loc
		fmt.print("\n\r")
	}
	save^.loc = loc
	save_text(save^)
}
