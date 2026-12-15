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
		fmt.eprintfln("Failed to load text save data. Error type: %v", read_err)
		fmt.println("Starting with blank save data.")
		return text, save
	}
	defer delete(data)
	return text, save
}

save_text :: proc(save: text_save) {
	path := save.path
	save_path : string
	for i := len(path) - 1; ; i -= 1 {
		if path[i] == '.' {
			save_path = fmt.tprintf("%v%v", path[:i], ".json")
		}
	}
	json_save, err := json.marshal(save)
	if err != nil {
		fmt.eprintfln("Unable to marshal JSON: %v", err)
		return
	}
	
	// fmt.println("JSON:")
	// fmt.printfln("%s", json_data)
	// fmt.printfln("Writing: %s", path)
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


typing :: proc(r: ^map[bigram]bigram_stats, txt: string, save: text_save) {
	rcs.enable_raw_mode()
	defer rcs.disable_raw_mode()
	stream := os.to_stream(os.stdin)
	prev_char : rune
	timer : time.Stopwatch
	running := true
	loc := save.loc
	utxt : str8.String
	str8.init(&utxt, txt)
	
	for ; loc < save.len; {
		curr_line, next_loc := clip_line(str8.slice(&utxt, loc, loc + LINE_LEN),loc)
		us : str8.String
		str8.init(&us, curr_line)
		line_loc := 0
		cursor_buf : [ansi.CURSOR_SEQUENCE_BUF_MAX]u8
		write_line(curr_line)
		fmt.print(ansi.move_cursor_previous_line(cursor_buf[:], 1))
		for line_loc := 0 ; line_loc < str8.len(curr_line); {
			
		}
	}
	
	/*
	for running {
		char, _, err := io.read_rune(stream)
		if err != nil {
			fmt.eprintfln("Read error: %v", err)
			break
		}
		if prev_char == '\e' && char == '\e' {
			running = false
			time.stopwatch_reset(&timer)
			fmt.print("\r\nExiting")
			break
		}
		loc_char := str8.at(&us, line_loc)
		check = true if valid_char(loc_char) && check else false
		if check {
			switch char {
			case loc_char: 
				fmt.print(char)
				line_loc += 1
				c_loc += 1
			case ' ' ..='~':
				fmt.print(ansi.color(char, ansi.BG_RED))
				check = false
				c_loc += 1
			case:
				check = false
			}
		} else if c_loc > line_loc {
			switch char {
			case '\b', 0x7f:
				fmt.print("\b")
				fmt.print(ansi.color(str8.at(&us, c_loc), ansi.BG_DEFAULT + ":" + ansi.FG_BRIGHT_BLACK))
				fmt.print(ansi.move_cursor_backward(cursor_buf[:], 1))
				c_loc -= 1
				check = true if c_loc == line_loc else false
			case ' ' ..='~':
				fmt.print(ansi.color(char, ansi.BG_RED+ ":" + ansi.FG_BLACK))
				c_loc += 1
				check = false
			}
			check = true if c_loc == line_loc else false
		}
		if line_loc == str8.len(&us) {
			loc = next_loc
			curr_line, next_loc = clip_line(str8.slice(&utxt, loc, loc + LINE_LEN),loc)
			fmt.print("\r")
			write_line(curr_line)
			fmt.print(ansi.move_cursor_previous_line(cursor_buf[:], 1))
			line_loc, c_loc = 0, 0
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
	} */
}
